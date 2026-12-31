import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/field_links.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/action_mind/action_mind_models.dart';
import 'package:quote_app/behavior_tracking/behavior_tracking_dao.dart';
import 'package:quote_app/woop_action_engine/woop_action_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late JourneyStore store;
  late Document g, a, doc;
  late int rev;

  Future<void> save() async {
    rev = await store.save(rev, doc);
  }

  Future<Document> call(String op, [Document data = const {}]) async =>
      (await fieldLinks({
        'goal': g['id'],
        'action': g['act']['id'],
        'name': g['act']['name'],
        'rev': g['rev'],
        'op': op,
        'objectId': 'unitA',
        ...data
      }, database: db))!;
  Future<Document> publish() async => call('publish', {
        'token': (await call('inspect'))['token'],
        'confirm': true,
        'plan': true,
        'card': true
      });
  void observe({bool did = true}) {
    g['events'].add(<String, dynamic>{
      'id': 'e',
      'act': a['id'],
      'what': a['name'],
      'rev': 1,
      'objectId': 'unitA',
      'observed': '只写了三条',
      'at': 1700000123456,
      'result': true,
      'kind': did ? '做了一部分' : '还没开始',
      'did': did,
      'fieldAction': {...a}
    });
  }

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    store = JourneyStore(() async => db);
    rev = (await store.read()).$1;
    a = {
      'id': 'a',
      'name': '交付报告',
      'date': '2030-03-01',
      'time': '09:00',
      'first': '写第一条',
      'proof': '他人可复现',
      'ifThen': {'when': '担心写不好', 'response': '先写一条', 'text': '如果担心写不好，我就先写一条'}
    };
    g = {
      'id': 'g',
      'rev': 1,
      'status': 'active',
      'title': '测试报告',
      'standard': '可复验',
      'act': a,
      'fulfil': {'objectId': 'unitA'},
      'events': [],
      'steps': [
        {'name': '阶段一'}
      ]
    };
    doc = {
      'schema': 1,
      'id': 'g',
      'goals': [g],
      'feedback': []
    };
    await save();
  });
  tearDown(() async => db.close());

  test(
      'native plans require approval, bind atomically and reject a stale or duplicate proposal',
      () async {
    final read = await call('inspect');
    final payload = {'token': read['token'], 'card': true, 'plan': true};
    expect((await call('publish', payload))['conflict'], isNotNull);
    final first = await call('publish', {...payload, 'confirm': true});
    expect(first['card'], 1);
    expect(first['plan'], 1);
    expect((await call('publish', {...payload, 'confirm': true}))['conflict'],
        isNotNull);
    expect(
        WoopActionCard.fromDb((await db.query('woop_action_cards')).single)
            .planThen,
        '先写一条');
    final plan =
        ActionMindPlan.fromJson((await db.query('action_mind_plans')).single);
    expect(plan.minimumAction, '先写一条');
    expect(plan.status, 'active');
    a['name'] = '另一个任务';
    await save();
    expect((await call('inspect'))['different'], containsAll(['plan', 'card']));
    expect(
        (await call('publish', {
          ...payload,
          'confirm': true,
          'token': first['token']
        }))['conflict'],
        isNotNull);
    expect((await db.query('woop_action_cards')), hasLength(1));
  });

  test(
      'native reviews return only to the bound action, with no mood or personal diagnosis',
      () async {
    final linked = await publish();
    await db.insert('action_mind_reviews', {
      'plan_id': linked['plan'],
      'created_at_ms': 123,
      'gap': '有遗漏',
      'emotion_feedback': '私人感受',
      'next_if_then': '改用数据模板'
    });
    await db.insert('woop_action_reviews',
        {'card_id': 999, 'created_at_ms': 123, 'actual_event': '别的行动'});
    await db.insert('woop_action_plan_logs',
        {'card_id': linked['card'], 'created_at_ms': 456, 'result': 'done'});
    final read = await call('inspect');
    expect(read['feedback'], hasLength(2));
    expect(read['feedback'].toString(), contains('改用数据模板'));
    expect(read['feedback'].toString(), isNot(contains('私人感受')));
    expect(read['feedback'].toString(), isNot(contains('别的行动')));
    await db.delete('woop_action_cards');
    final removed = await call('inspect');
    expect(removed['removed'], contains('card'));
    expect(removed['card'], isNull);
    expect(removed['feedback'], hasLength(1));
    expect((await store.read()).$2!['goals'][0]['status'], 'active');
  });

  test(
      'user-selected receipt survives a move to waiting, does not invent completion or duplicate a fact',
      () async {
    await publish();
    observe();
    g['status'] = 'wait';
    g['act'] = {'id': 'follow', 'name': '检查回复'};
    await save();
    expect((await call('inspect'))['card'], isNull);
    final event = await call('inspect', {'event': 'e'});
    final payload = {
      'event': 'e',
      'token': event['token'],
      'confirm': true,
      'observation': true,
      'log': true,
      'execution': 'done',
      'review': true
    };
    final receipt = await call('return', payload);
    expect(receipt['log'], 1);
    expect(receipt['review'], 1);
    expect(receipt['observation'], 1);
    expect((await call('return', payload))['conflict'], isNotNull);
    final tracking = BehaviorTrackingDao(database: () async => db);
    final b = (await tracking.recent()).single;
    expect(b.title, '交付报告');
    expect(b.outcome, '只写了三条');
    expect((await db.query('action_mind_plans')).single['status'], 'active');
    expect((await db.query('woop_action_plan_logs')).single['result'], 'done');
    expect((await call('inspect'))['feedback'], isEmpty);
    expect((await store.read()).$2!['goals'][0]['status'], 'wait');
  });

  test('malformed multi-write rolls back every selected destination', () async {
    await publish();
    observe();
    await save();
    final e = await call('inspect', {'event': 'e'});
    final r = await call('return', {
      'event': 'e',
      'token': e['token'],
      'confirm': true,
      'observation': true,
      'log': true,
      'execution': 'unknown'
    });
    expect(r['conflict'], isNotNull);
    expect(await db.query(BehaviorTrackingDao.tableName), isEmpty);
    expect(
        await db.query('goal_action_field_links', where: "event='e'"), isEmpty);
  });

  test('non-action, paused, demo and another opportunity cannot write',
      () async {
    observe(did: false);
    await save();
    final e = await call('inspect', {'event': 'e'});
    expect(
        (await call('return', {
          'event': 'e',
          'token': e['token'],
          'confirm': true,
          'observation': true
        }))['conflict'],
        isNotNull);
    expect(
        (await call('inspect', {'objectId': 'unitB'}))['conflict'], isNotNull);
    g['status'] = 'paused';
    await save();
    expect((await call('inspect'))['conflict'], isNotNull);
    g['status'] = 'active';
    g['demo'] = true;
    await save();
    expect((await call('inspect'))['conflict'], isNotNull);
  });

  test('native modifications do not silently receive an old attempt', () async {
    final link = await publish();
    observe();
    await save();
    final prior = await call('inspect', {'event': 'e'});
    await db.update('woop_action_cards', {'plan_if': '另一种情况'},
        where: 'id=?', whereArgs: [link['card']]);
    final r = await call('return', {
      'event': 'e',
      'confirm': true,
      'token': prior['token'],
      'execution': 'done',
      'log': true
    });
    expect(r['conflict'], isNotNull);
    final read = await call('inspect', {'event': 'e'});
    expect(read['different'], contains('card'));
    expect(read['card'], isNull);
    expect(read['plan'], link['plan']);
    expect(await db.query('woop_action_plan_logs'), isEmpty);
  });

  test('completed plan and precondition blocking have separate semantics',
      () async {
    final original = await publish();
    observe();
    (g['events'] as List).single['kind'] = '做完了';
    await save();
    final data = await call('inspect', {'event': 'e'});
    final r = await call('return', {
      'event': 'e',
      'confirm': true,
      'token': data['token'],
      'review': true
    });
    expect(r['completed'], true);
    expect(r['plan'], original['plan']);
    expect((await store.read()).$2!['goals'][0]['status'], 'active');
    g['slot'] = {'act': 'a', 'block': 'cancel'};
    await save();
    expect((await call('inspect'))['publish'], false);
  });
}
