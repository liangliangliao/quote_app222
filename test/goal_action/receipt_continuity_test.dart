import 'package:quote_app/failure_module/fp_dao.dart';
import 'package:quote_app/failure_module/tal/tal_ledger.dart';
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

  TalLessonLedger ledger() =>
      TalLessonLedger(dao: FpDao(openDatabase: () async => db));

  Future<({Document q, WorkOrder order, WorkTask task})> open(String operation,
      [int? source]) async {
    final q = query(int.parse(operation.split('.').first),
        source: source, op: operation);
    final o = await exchange.prepare(q);
    return (q: q, order: o, task: (await resolveWork(o))!);
  }

  WorkField field(WorkTask t, String key) =>
      t.fields.singleWhere((f) => f.key == key);

  Future<Document> submit(String operation, Map<String, String> values,
      [int? source]) async {
    final v = await open(operation, source);
    await exchange.check(v.q, v.order);
    final result = await v.task.submit({
      for (final f in v.task.fields) f.key: f.initial,
      ...values,
    });
    return exchange.record(v.q, v.order, v.task.title, result!);
  }

  Future<void> attempt(String id, String observed) async {
    goal['events'].insert(0, <String, dynamic>{
      'id': id,
      'result': true,
      'observed': observed,
      'act': action['id'],
      'actionName': action['name'],
      'rev': goal['rev'],
      'objectId': 'o1',
      'stage': '确认报考'
    });
    await save();
  }

  Future<Document> startTrial({bool register = true}) async {
    await attempt('one', '未列报考时间');
    final review =
        await submit('42.2', {'choice': 'adjust', 'lesson': '咨询考试院'});
    final t = (await open('35.1', review['id'])).task;
    return submit(
        '35.1',
        {
          'task': field(t, 'task').options.keys.first,
          'when': '周一上午',
          'change': '电话询问考试院',
          'check': '得到明确的日期',
          'recordTrial': register ? 'yes' : 'no',
        },
        review['id']);
  }

  Future<Document> carry(Document trial) async {
    final evt = <String, dynamic>{
      'transfer': trial,
      'rev': 1,
      'act': 'act1',
      'objectId': 'o1',
      'actionName': action['name'],
      'stage': '确认报考'
    };
    goal['events'].insert(0, evt);
    action['id'] = 'act2';
    action['name'] = '联系考试院';
    action['previous'] = 'act1';
    action['trialSource'] = trial['id'];
    action['first'] = trial['data']['response'];
    action['proof'] = trial['data']['check'];
    await save();
    return evt;
  }

  test('同一行动的复盘按真实尝试区分，空观察和迟到表单不继承旧事实', () async {
    await attempt('one', '未列报考时间');
    final first =
        await submit('42.2', {'choice': 'adjust', 'lesson': '核对第二次公告'});
    final reopen = await open('42.2');
    expect(reopen.task.fields, isEmpty);
    expect((await reopen.task.submit({}))!.recordId, first['recordId']);
    await attempt('two', '公告已改版');
    await expectLater(exchange.check(reopen.q, reopen.order), throwsStateError);
    final next = await open('42.2');
    expect(field(next.task, 'actual').initial, '公告已改版');
    final second = await submit('42.2', {'choice': 'continueGoal'});
    expect(second['recordId'], isNot(first['recordId']));
    expect((await ledger().get(first['recordId']))!.observed, '未列报考时间');
    expect((await ledger().get(second['recordId']))!.observed, '公告已改版');
    expect(await db.query('fp_learning_card'), hasLength(2));
    await attempt('three', '');
    expect(field((await open('42.2')).task, 'actual').initial, isEmpty);
  });

  test('行为、预期、实际结果、改法独立带入复盘与改变练习，保留人工修改', () async {
    final observed = await submit('22.1', {'did': '核对公告', 'observed': '没有期限'});
    final evidence = await open('46.7', observed['id']);
    expect(field(evidence.task, 'actual').initial, '没有期限');
    final reviewed = await submit(
        '46.7',
        {
          'prediction': '找到日期',
          'status': 'refuted',
          'safe': 'yes',
          'change': '询问考试院'
        },
        observed['id']);
    expect(reviewed['source'], observed['id']);
    final prep = await open('42.2', reviewed['id']);
    expect(field(prep.task, 'actual').initial, '没有期限');
    expect(field(prep.task, 'plan').initial, '核对公告');
    expect(field(prep.task, 'lesson').initial, '询问考试院');
    final review = await submit(
        '42.2', {'lesson': '咨询报名处', 'choice': 'adjust'}, reviewed['id']);
    expect(review['source'], reviewed['id']);
    final form = (await open('35.1', review['id'])).task;
    expect(field(form, 'prior').initial, '核对公告');
    expect(field(form, 'change').initial, '咨询报名处');
    expect(field(form, 'check').initial, '找到日期');
    expect(field(form, 'recordTrial').initial, 'no');
    expect(form.description, contains('没有期限'));
    final draft = await submit(
        '35.1',
        {'task': field(form, 'task').options.keys.first, 'change': '改问招生办'},
        review['id']);
    expect(draft['next'], '改问招生办');
    expect(draft['data'].containsKey('trialId'), false);
    expect((await ledger().get(review['recordId']))!.trials, isEmpty);
    expect(
        field((await open('48.6', draft['id'])).task, 'task').initial, '改问招生办');
    final check = (await open('46.7', draft['id'])).task;
    expect(field(check, 'actual').initial, isEmpty);
    expect(field(check, 'prediction').initial, '找到日期');
    final retry = await submit('46.7',
        {'actual': '招生办也未知', 'status': 'refuted', 'safe': 'yes'}, draft['id']);
    final second = await submit('42.2', {'choice': 'adjust'}, retry['id']);
    expect(second['recordId'], isNot(review['recordId']));
    final original = await open('42.2', reviewed['id']);
    expect(original.task.fields, isEmpty);
    expect((await original.task.submit({}))!.recordId, review['recordId']);
  });

  test('写回须本人确认，直接后继只核对指定试验，重复提交不重复追加', () async {
    final trial = await startTrial();
    final id = trial['data']['reviewId'];
    final saved = (await ledger().get(id))!.currentTrial!;
    expect(saved.action, '电话询问考试院');
    expect(saved.check, '得到明确的日期');
    expect(saved.trigger, '周一上午');
    expect(saved.id, trial['data']['trialId']);
    await carry(trial);
    await attempt('two', '这里有另一条记录');
    final check = await open('46.7', trial['id']);
    expect(field(check.task, 'prediction').initial, saved.check);
    expect(field(check.task, 'actual').initial, isEmpty);
    expect(field(check.task, 'recordFeedback').initial, 'no');
    const answer = {
      'actual': '考试院说本周五报名',
      'feedback': 'helped',
      'status': 'supported',
      'safe': 'yes'
    };
    final read = await submit('46.7', answer, trial['id']);
    expect(read['data']['feedbackSaved'], false);
    expect(read['data']['decision'], 'ACT');
    expect((await ledger().get(id))!.currentTrial!.evidence, isEmpty);
    await expectLater(
        submit(
            '46.7',
            {...answer, 'recordFeedback': 'yes', 'status': 'NOT_DONE'},
            trial['id']),
        throwsStateError);
    final pending = await submit(
        '46.7',
        {
          ...answer,
          'actual': '等待回电',
          'recordFeedback': 'yes',
          'feedback': 'pending',
          'status': 'OBSERVING'
        },
        trial['id']);
    expect(pending['data']['decision'], 'OBSERVE');
    expect(pending['next'], isEmpty);
    final report = {...answer, 'recordFeedback': 'yes'};
    final done = await submit('46.7', report, trial['id']);
    expect(done['data']['feedbackSaved'], true);
    expect(done['source'], trial['id']);
    expect(done['data']['reviewId'], id);
    expect(done['data']['trialId'], saved.id);
    expect((await submit('46.7', report, trial['id']))['id'], done['id']);
    final outcomes = (await ledger().get(id))!.currentTrial!.evidence;
    expect(outcomes, hasLength(2));
    expect(outcomes.last['observed_outcome'], answer['actual']);
    expect(outcomes.last['outcome'], 'helped');
    expect(await db.query('fp_learning_card'), hasLength(1));
  });

  test('只带入同一试验的新观察，换做法、换试验、外部导入不能沿用', () async {
    final trial = await startTrial();
    await carry(trial);
    await attempt('new', '已经取得本期安排');
    final event = goal['events'].first;
    event['trialSource'] = trial['id'];
    event['did'] = true;
    await save();
    Future<String> draft() async =>
        field((await open('46.7', trial['id'])).task, 'actual').initial;
    expect(await draft(), '已经取得本期安排');
    for (final field in <String, dynamic>{
      'trialSource': -1,
      'did': false,
      'source': 'outside',
      'v2Import': 'outside'
    }.entries) {
      final old = event[field.key];
      event[field.key] = field.value;
      await save();
      expect(await draft(), isEmpty);
      event[field.key] = old;
    }
    for (final field in <String, dynamic>{
      'trialSource': -1,
      'first': '改用另一种方式',
      'proof': '新标准'
    }.entries) {
      final old = action[field.key];
      action[field.key] = field.value;
      await save();
      await expectLater(open('46.7', trial['id']), throwsStateError);
      action[field.key] = old;
    }
  });

  test('禁止转送同级、旧阶段、被撤回或未真正落库的试验', () async {
    final trial = await startTrial();
    final evt = await carry(trial);
    final v = await open('46.7', trial['id']);
    await expectLater(open('48.6', trial['id']), throwsStateError);
    for (final entry in <String, dynamic>{
      'stage': '下一阶段',
      'withdrawn': true,
      'objectId': 'o2',
      'rev': 2,
      'act': 'sibling',
      'actionName': '名称已改'
    }.entries) {
      final current = evt[entry.key];
      evt[entry.key] = entry.value;
      await save();
      await expectLater(open('46.7', trial['id']), throwsStateError);
      await expectLater(exchange.check(v.q, v.order), throwsStateError);
      evt[entry.key] = current;
    }
    evt['transfer'] = {...trial, 'recordId': 'different'};
    await save();
    await expectLater(open('46.7', trial['id']), throwsStateError);
    await expectLater(exchange.check(v.q, v.order), throwsStateError);
    evt['transfer'] = trial;
    action['previous'] = 'third';
    await save();
    await expectLater(open('46.7', trial['id']), throwsStateError);
  });

  test('只在知行生成的草案不可伪装成原复盘试验跨行动提交', () async {
    final trial = await startTrial(register: false);
    final evt = await carry(trial);
    evt['transfer'] = {
      ...trial,
      'data': {'trialId': 'fake', 'reviewId': 'fake'}
    };
    await save();
    await expectLater(open('46.7', trial['id']), throwsStateError);
  });

  test('原卡经修改或选择暂停时不能从旧回执写入试验', () async {
    await attempt('one', '没有报考时间');
    final review =
        await submit('42.2', {'choice': 'adjust', 'lesson': '咨询考试院'});
    final form = (await open('35.1', review['id'])).task;
    final values = {
      'task': field(form, 'task').options.keys.first,
      'recordTrial': 'yes',
      'when': '周一',
      'change': '电话核实',
      'check': '取得日期'
    };
    await ledger().reviseLesson(review['recordId'], '已转为现场核实');
    await expectLater(submit('35.1', values, review['id']), throwsStateError);
    expect((await ledger().get(review['recordId']))!.trials, isEmpty);
    await attempt('two', '需要休息');
    final pause = await submit('42.2', {'choice': 'pause'});
    expect(
        (await open('35.1', pause['id']))
            .task
            .fields
            .any((f) => f.key == 'recordTrial'),
        false);
    await expectLater(submit('35.1', values, pause['id']), throwsStateError);
  });

  test('信念工坊选择的实验动作与待检验的判断分别交给信念导师', () async {
    final t = (await open('33.2')).task;
    final exp = await submit('33.2', {
      'belief': '我能逐步完成报名',
      'template': field(t, 'template').options.keys.first,
      'check': '完成一项资料'
    });
    final follow = (await open('47.2', exp['id'])).task;
    expect(field(follow, 'thought').initial, '我能逐步完成报名');
    expect(field(follow, 'action').initial, exp['next']);
    expect(field(follow, 'min').initial, isEmpty);
  });
}
