import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/data/dao.dart';
import 'package:quote_app/data/db.dart';
import 'package:quote_app/data/kv_dao.dart';
import 'package:quote_app/evidence_growth/evidence_growth_dao.dart';
import 'package:quote_app/evidence_growth/evidence_growth_router.dart';
import 'package:quote_app/quote_knowledge/schema.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory docs;
  late String path;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    databaseFactory = databaseFactoryFfiNoIsolate;
    docs = await Directory.systemTemp.createTemp('quote_upgrade_');
    path = '${docs.path}/quotes.db';
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => docs.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('native.scheduler'),
      (_) async => true,
    );
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('native.scheduler'),
      null,
    );
    await docs.delete(recursive: true);
  });

  // The v38 core layout shared by the released branches. Synthetic user data
  // deliberately contains distinct values so default substitution cannot pass.
  Future<void> legacyDatabase(
    int version, {
    bool brokenKnowledge = false,
  }) async {
    final db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE configs(id INTEGER PRIMARY KEY, api_key TEXT, model TEXT, endpoint TEXT)',
          );
          await db.execute(
            'CREATE TABLE notify_config(key TEXT PRIMARY KEY, value TEXT)',
          );
          await db.execute(
            'CREATE TABLE tasks(id INTEGER PRIMARY KEY, task_uid TEXT UNIQUE, name TEXT, type TEXT, status TEXT)',
          );
          await db.execute(
            'CREATE TABLE quotes(id INTEGER PRIMARY KEY, quote_uid TEXT UNIQUE, task_uid TEXT, content TEXT)',
          );
          await db.execute(
            'CREATE TABLE emotions(id INTEGER PRIMARY KEY, emotion_uid TEXT UNIQUE)',
          );
          await db.execute(
            'CREATE TABLE logs(id INTEGER PRIMARY KEY, log_uid TEXT UNIQUE, task_uid TEXT, detail TEXT)',
          );
          await db.execute(
            'CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT)',
          );
          await db.insert('configs', {
            'id': 8,
            'api_key': 'fixture-key',
            'model': 'fixture-model',
            'endpoint': 'https://example.invalid',
          });
          await db.insert('notify_config', {
            'key': 'module_enabled',
            'value': '0',
          });
          await db.insert('tasks', {
            'id': 3,
            'task_uid': 'task-1',
            'name': 'old task',
          });
          await db.insert('quotes', {
            'id': 7,
            'quote_uid': 'quote-1',
            'task_uid': 'task-1',
            'content': 'old quote',
          });
          if (brokenKnowledge) {
            // Deliberate fault injection: an incompatible optional table makes the
            // old unconditional knowledge-schema migration throw on CREATE INDEX.
            await db.execute(
              'CREATE TABLE qk_categories(id TEXT PRIMARY KEY, name TEXT)',
            );
            await db.insert('qk_categories', {
              'id': 'keep',
              'name': 'old category',
            });
          }
        },
      ),
    );
    final growth = EvidenceGrowthDao(database: () async => db);
    final trial = await growth.createTrial(
      const EvidenceGrowthRouter().route('我知道要投简历，但还没开始。'),
      riskConfirmed: true,
      prediction: '保留原有成长记录',
      probability: .65,
      reviewAt: DateTime.now().add(const Duration(minutes: 10)),
    );
    await db.insert('notify_config', {
      'key': 'fixture_trial_id',
      'value': trial.id,
    });
    await db.close();
  }

  test(
    'optional knowledge schema failure must not stop any host DAO',
    () async {
      await legacyDatabase(38, brokenKnowledge: true);
      final clients = await Future.wait([
        AppDatabase.instance(),
        AppDatabase.instance(),
        AppDatabase.instance(),
      ]).timeout(const Duration(seconds: 20));
      final db = clients.first;
      expect(clients.every((client) => identical(client, db)), isTrue);
      expect((await ConfigDao().getOne())['api_key'], 'fixture-key');
      expect((await ConfigDao().getOne())['model'], 'fixture-model');
      expect(await KeyValueDao().getString('module_enabled'), '0');
      expect((await db.query('tasks')).single['name'], 'old task');
      expect((await db.query('quotes')).single['content'], 'old quote');
      final growth = EvidenceGrowthDao(database: AppDatabase.instance);
      await growth.ensureTables();
      final trialId = (await KeyValueDao().getString('fixture_trial_id'))!;
      expect((await growth.byId(trialId))!.prediction, '保留原有成长记录');
      expect((await db.query('qk_categories')).single['name'], 'old category');
      await db.close();
    },
  );

  test('concurrent knowledge migration adds new columns exactly once', () async {
    final db = await databaseFactory.openDatabase(path);
    try {
      await db.execute(
        'CREATE TABLE quotes(id INTEGER PRIMARY KEY, quote_uid TEXT, content TEXT, theme TEXT, explanation TEXT)',
      );
      // Exact pre-budget qk_jobs layout from PR #205.
      await db.execute(
        '''CREATE TABLE qk_jobs (
        quote_key TEXT PRIMARY KEY, status TEXT NOT NULL, origin TEXT NOT NULL,
        input_hash TEXT NOT NULL DEFAULT '', token TEXT NOT NULL DEFAULT '', attempts INTEGER NOT NULL DEFAULT 0,
        next_ms INTEGER NOT NULL DEFAULT 0, lease_ms INTEGER NOT NULL DEFAULT 0,
        last_error TEXT NOT NULL DEFAULT '', method TEXT NOT NULL DEFAULT '', review_reason TEXT NOT NULL DEFAULT '')''',
      );
      await db.insert('qk_jobs', {
        'quote_key': 'old-quote',
        'status': 'done',
        'origin': 'legacy',
      });
      await Future.wait([
        QuoteKnowledgeSchema.ensure(db),
        QuoteKnowledgeSchema.ensure(db),
        QuoteKnowledgeSchema.ensure(db),
      ]).timeout(const Duration(seconds: 20));
      final cols = (await db.rawQuery(
        'PRAGMA table_info(qk_jobs)',
      )).map((row) => row['name']);
      expect(cols, containsAll(['strategy', 'request_id', 'ai_attempts']));
      expect((await db.query('qk_jobs')).single['status'], 'done');
    } finally {
      await db.close();
    }
  });

  test('growth DAO retries a failed first initialization', () async {
    final db = await databaseFactory.openDatabase(path);
    try {
      var fail = true;
      final dao = EvidenceGrowthDao(
        database: () async {
          if (fail) throw StateError('simulated transient database failure');
          return db;
        },
      );
      await expectLater(dao.ensureTables(), throwsStateError);
      fail = false;
      await dao.ensureTables();
      expect(await dao.activeTrials(limit: 3), isEmpty);
    } finally {
      await db.close();
    }
  });

  test(
    'old branch v33 upgrades without overwriting settings and quotes',
    () async {
      await legacyDatabase(33);
      final db = await AppDatabase.instance().timeout(
        const Duration(seconds: 20),
      );
      expect((await ConfigDao().getOne())['id'], 8);
      expect(await KeyValueDao().getString('module_enabled'), '0');
      expect((await db.query('quotes')).single['quote_uid'], 'quote-1');
      expect((await db.query('tasks')).single['task_uid'], 'task-1');
      expect(await db.rawQuery('PRAGMA quick_check'), [
        {'quick_check': 'ok'},
      ]);
      await db.close();
    },
  );
}
