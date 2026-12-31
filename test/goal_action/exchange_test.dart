import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/goal_action/ports/contract.dart';
import 'package:quote_app/goal_action/ports/exchange.dart';
import 'package:quote_app/goal_action/ports/registry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  late Exchange exchange;
  late JourneyStore store;
  late Document doc, goal, action;
  late int revision;
  Document query(int m, {int? source, String? op}) => {
        'module': m,
        'goal': goal['id'],
        'action': action['id'],
        'rev': goal['rev'],
        'name': action['name'],
        'objectId': goal['fulfil']['objectId'],
        if (source != null) 'source': source,
        if (op != null) 'operation': op
      };
  Future<void> save() async {
    revision = await store.save(revision, doc);
  }

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    exchange = Exchange(db);
    store = JourneyStore(() async => db);
    revision = (await store.read()).$1;
    action = {
      'id': 'act1',
      'name': '核对本期报考资格',
      'need': '所在省份与报考层次',
      'first': '查询本期简章',
      'proof': '简章和网址',
      'date': '2030-03-01',
      'time': '08:30'
    };
    goal = {
      'id': 'g1',
      'title': '取得会计毕业证',
      'standard': '拿到毕业证',
      'act': action,
      'status': 'active',
      'rev': 1,
      'fulfil': {'objectId': 'o1', 'label': '本期'},
      'steps': [
        {'name': '确认报考'}
      ],
      'at': 0,
      'events': <Document>[]
    };
    doc = {
      'schema': 1,
      'id': 'g1',
      'goals': [goal],
      'feedback': []
    };
    await save();
  });
  tearDown(() async {
    await db.close();
  });

  test('63 native destinations resolve, without submitting or starting a task',
      () async {
    await db
        .execute('CREATE TABLE notify_config(key TEXT PRIMARY KEY,value TEXT)');
    action['checked'] = true;
    action['ifThen'] = {
      'when': '报名系统已开放',
      'response': '填写资料',
      'text': '如果报名系统已开放，就填写资料'
    };
    await save();
    for (int i = 1; i <= 63; i++) {
      final order = await exchange.prepare(query(i));
      expect(order.action, action['name']);
      expect(order.stage, '确认报考');
      expect(order.object, '本期');
      expect(order.need, action['need']);
      expect(order.linkId, isNotEmpty);
      final task = await resolveWork(order);
      expect(task, isNotNull, reason: 'module $i');
      expect(task!.title, isNotEmpty, reason: 'module $i');
      expect(
          task.fields.map((f) => f.key).toSet(), hasLength(task.fields.length),
          reason: 'module $i');
    }
    expect(await exchange.inbox(query(1)), isEmpty);
  });

  test(
      'tree to hypothesis uses a durable receipt, with deduplication and independent confirmation',
      () async {
    final q = query(37);
    final order = await exchange.prepare(q);
    expect(order.operation, '37.tree');
    final task = (await resolveWork(order))!;
    final result = (await task.submit({
      'need': '本省能报考会计本科',
      'next': '查公告中的报考条件',
      'where': '考试院官网',
      'proof': '保留官网公告链接'
    }))!;
    final receipt = await exchange.record(q, order, task.title, result);
    expect((await exchange.record(q, order, task.title, result))['id'],
        receipt['id']);
    expect(await Exchange(db).inbox(query(37)), hasLength(1));
    final next = query(49, source: receipt['id']);
    final h = await exchange.prepare(next);
    expect(h.operation, '49.2');
    expect(h.sourceId, result.recordId);
    expect(h.sourceData['need'], '本省能报考会计本科');
    expect(h.need, h.sourceData['need']);
    expect(h.first, result.next);
    expect(h.fact, isEmpty);
    final trial = (await resolveWork(h))!;
    expect(trial.fields.firstWhere((f) => f.key == 'need').initial, h.need);
    final step = (await trial.submit({
      'need': h.need,
      'next': h.first,
      'proof': '招生简章列出会计本科',
      'counter': '当期未开放则查下一期'
    }))!;
    final returned = await exchange.record(next, h, trial.title, step);
    expect(returned['source'], receipt['id']);
    expect(
        (await exchange.inbox({...q, 'since': receipt['id']}))
            .single['recordId'],
        step.recordId);
    expect((await exchange.prepare(query(49, op: '49.7'))).previous?.recordId,
        step.recordId);
    expect((await exchange.prepare(query(49, op: '49.11'))).previous, isNull);
    expect((await store.read()).$2, doc);
  });

  test(
      'reject wrong object, revision, name, deleted goal, demo and delayed submit',
      () async {
    final q = query(37);
    final order = await exchange.prepare(q);
    for (final arg in [
      {'goal': 'other'},
      {'action': 'x'},
      {'name': 'new'},
      {'rev': 2},
      {'objectId': 'x'},
      {'source': 77}
    ]) {
      await expectLater(exchange.prepare({...q, ...arg}), throwsStateError);
    }
    await expectLater(
        exchange.prepare({...q, 'operation': '49.2'}), throwsArgumentError);
    action['first'] = '调整方案';
    await save();
    await expectLater(exchange.check(q, order), throwsStateError);
    final old =
        await exchange.record(q, order, '已保存', const WorkResult(text: '已处理'));
    goal['fulfil']['objectId'] = 'o2';
    await save();
    expect(await exchange.inbox(query(37)), isEmpty);
    await expectLater(
        exchange.prepare(query(49, source: old['id'])), throwsStateError);
    goal['demo'] = true;
    await save();
    await expectLater(exchange.prepare(query(37)), throwsStateError);
    goal['id'] = doc['id'] = 'new';
    await save();
    expect(await db.query(Exchange.table), isEmpty);
    await expectLater(
        exchange.record(q, order, '已保存', const WorkResult(text: '迟到的回传')),
        throwsStateError);
  });

  test(
      'native observations, optional knowledge, planning and voice drafts are distinct',
      () async {
    final observation = await exchange.prepare(query(22));
    final log = (await resolveWork(observation))!;
    final r = (await log.submit({'did': '核对简章', 'observed': '未列明期限'}))!;
    final saved = await exchange.record(query(22), observation, log.title, r);
    final reuse = await exchange.prepare(query(42, source: saved['id']));
    expect(reuse.fact, contains('未列明期限'));
    expect(reuse.sourceModule, 22);
    for (final id in [19, 20, 21]) {
      final t = (await resolveWork(await exchange.prepare(query(id))))!;
      final picked = t.fields.first.options;
      expect(picked, isNotEmpty);
      final selected = await t
          .submit({'idea': picked.keys.first, 'step': '查通知', 'signal': '报名日期'});
      expect(selected!.text, contains(picked.values.first));
      expect(selected.next, '查通知');
    }
    final voice = (await resolveWork(await exchange.prepare(query(38))))!;
    final v = await voice.submit({'voice': 'text', 'line': '查看考试安排'});
    expect(v!.data['line'], '查看考试安排');
    expect(await db.query('tts_audio_file'), isEmpty);
    action['checked'] = true;
    await save();
    final draft = (await resolveWork(await exchange.prepare(query(8))))!;
    final plan = await draft.submit({'when': '打开网站', 'step': '看本期简章'});
    expect(plan?.kind, 'cue');
    expect(plan?.data['when'], '打开网站');
    action['ifThen'] = {
      'when': '打开网站',
      'response': '看本期简章',
      'text': '如果打开网站就看本期简章'
    };
    await save();
    for (final id in [8, 9]) {
      final create = (await resolveWork(await exchange.prepare(query(id))))!;
      expect(create.writes, isTrue);
      final native = await create.submit({});
      expect(native!.recordId, isNotEmpty);
      final read = (await resolveWork(await exchange.prepare(query(id))))!;
      expect(read.writes, isFalse);
      expect((await read.submit({}))!.recordId, native.recordId);
    }
  });
}
