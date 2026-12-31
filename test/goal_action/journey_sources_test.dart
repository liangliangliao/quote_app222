import 'package:quote_app/behavior_tracking/behavior_tracking_dao.dart';
import 'package:quote_app/goal_action/field_links.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/evidence_growth/evidence_growth_journey_models.dart';
import 'package:quote_app/external_data/todo_goal_dao.dart';
import 'package:quote_app/goal_action/journey_sources.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/xiangji_future_strategist/xiangji_database.dart';
import 'package:quote_app/xiangji_future_strategist/xiangji_models.dart';
import 'package:quote_app/xiangji_goal_mentor/xiangji_dao.dart';
import 'package:quote_app/xiangji_goal_mentor/xiangji_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  late JourneySources src;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    src = JourneySources(database: () async => db);
  });
  tearDown(() => db.close());

  Document feedback(Document row) => {
        ...row,
        'origin': row['key'],
        'result': 'completed',
        'note': '报告已交到同事手上',
        'eventId': 'test-event',
        'confirmed': true,
      };

  test(
      'one mentor step -> WOOP, ActionMind, observation and confirmed feedback after reload',
      () async {
    final dao = XiangjiGoalMentorDao(database: db);
    final original = await dao.createAndActivateGoal(_draft());
    final row = (await src.list('mentor')).single;
    final store = JourneyStore(() async => db);
    await store.read();
    final action = <String, dynamic>{
      'id': 'a42',
      'name': row['action'],
      'first': row['first'],
      'proof': row['proof'],
      'date': '2030-11-01',
      'time': '07:10',
      'ifThen': {
        'when': '担心不完美',
        'response': '先发一个案例',
        'text': '如果担心不完美，就先发一个案例'
      }
    };
    final goal = <String, dynamic>{
      'id': 'g42',
      'rev': 1,
      'title': row['title'],
      'standard': row['standard'],
      'origin': row['key'],
      'status': 'active',
      'act': action,
      'events': [],
      'steps': [
        {'name': '交付'}
      ]
    };
    final workspace = <String, dynamic>{
      'schema': 1,
      'id': 'g42',
      'goals': [goal],
      'feedback': []
    };
    final version = await store.save(0, workspace);
    Future<Document> run(String op, [Document parameters = const {}]) async =>
        (await fieldLinks({
          'goal': 'g42',
          'action': 'a42',
          'name': row['action'],
          'rev': 1,
          'objectId': '',
          'op': op,
          ...parameters
        }, database: db))!;
    final copies = await run('publish', {
      'token': (await run('inspect'))['token'],
      'confirm': true,
      'card': true,
      'plan': true
    });
    expect(copies['card'], isNotNull);
    expect(copies['plan'], isNotNull);
    final back = feedback(row);
    const when = 1800123123456;
    goal['events'].add(<String, dynamic>{
      'id': back['eventId'],
      'act': action['id'],
      'what': row['action'],
      'rev': 1,
      'kind': '做完了',
      'at': when,
      'result': true,
      'did': true,
      'fieldAction': action,
      'observed': back['note']
    });
    goal['status'] = 'next';
    await store.save(version, workspace);
    final reopened = JourneyStore(() async => db);
    final reloaded = (await reopened.read()).$2!;
    final e = reloaded['goals'][0]['events'][0];
    final inspection = await run('inspect', {'event': e['id']});
    final returned = await run('return', {
      'event': e['id'],
      'token': inspection['token'],
      'confirm': true,
      'observation': true,
      'log': true,
      'execution': 'done',
      'review': true
    });
    expect(returned['conflict'], isNull);
    for (final key in ['log', 'review', 'observation']) {
      expect(returned[key], isNotNull);
    }
    expect((await src.writeFeedback(back))['state'], 'recorded');
    expect((await src.writeFeedback(back))['state'], 'recorded');
    final record =
        (await BehaviorTrackingDao(database: () async => db).recent()).single;
    final evidence = (await dao.evidenceForGoal(original.id)).single;
    expect(record.outcome, e['observed']);
    expect(evidence.userOriginalText, record.outcome);
    expect((await db.query('action_mind_plans')).single['status'], 'completed');
    expect((await db.query('woop_action_plan_logs')).single['result'], 'done');
    expect((await reopened.read()).$2!['goals'][0]['status'], 'next');
    expect((await dao.goalById(original.id))!.state, XiangjiGoalState.feedback);
  });

  test('only a matching explicit change can become a growth action', () {
    final data = {
      'id': 'j',
      'status': 'ACTIVE',
      'node': 'ACTION',
      'contract': {'confirmed': true},
      'plan': {'strategy': '核实实际需求', 'version': 5},
      'previous_plan_version': 5,
    };
    final g = GrowthJourney(data);
    final strategy = JourneySources.growthRow(g);
    expect(strategy['strategy'], '核实实际需求');
    expect(strategy.containsKey('action'), false);
    data['next_change'] = {'next_action': '发出一封征询邮件'};
    expect(JourneySources.growthRow(g)['action'], '发出一封征询邮件');
    data['previous_plan_version'] = 4;
    expect(JourneySources.growthRow(g)['action'], isNull);
  });

  test(
      'mentor versioned checkin is explicit, replay-safe, and visible in evidence',
      () async {
    final dao = XiangjiGoalMentorDao(database: db);
    final g = await dao.createAndActivateGoal(_draft());
    final row = (await src.list('mentor')).single;
    expect(row['stepId'], (await dao.currentStep(g.id))!.id);
    expect(row['stepVersion'], g.versionId);
    final request = feedback(row);
    await expectLater(src.writeFeedback({...request, 'confirmed': false}),
        throwsArgumentError);
    expect(await dao.evidenceForGoal(g.id), isEmpty);
    final receipt = await src.writeFeedback(request);
    expect(receipt['state'], 'recorded');
    expect(await src.writeFeedback(request), receipt);
    expect((await src.writeFeedback({...request, 'note': '换了内容'}))['state'],
        'stale');
    final evidence = (await dao.evidenceForGoal(g.id)).single;
    expect(evidence.userOriginalText, request['note']);
    expect((await dao.goalById(g.id))!.state, XiangjiGoalState.feedback);
    expect((await src.list('mentor', origin: row['key'])).single['action'],
        isNull);
    expect(await db.query('xiangji_checkins'), hasLength(1));
  });

  test('new step invalidates previous step even when the text is unchanged',
      () async {
    final dao = XiangjiGoalMentorDao(database: db);
    final g = await dao.createAndActivateGoal(_draft());
    final row = (await src.list('mentor')).single;
    final old = (await dao.currentStep(g.id))!;
    await dao.replaceCurrentStep(g, _draft().step);
    expect((await src.writeFeedback(feedback(row)))['state'], 'stale');
    await expectLater(
        dao.addCheckinAndEvidenceDraft(
            goal: g,
            step: old,
            resultType: 'completed',
            userText: '已写好',
            evidenceType: 'action',
            evidenceSummary: '已写好',
            confirmedSourceEvent: 'old'),
        throwsStateError);
    expect(await db.query('xiangji_checkins'), isEmpty);
  });

  test('task receipt and local reflection remain separate from fulfillment',
      () async {
    final dao = TodoGoalDao(database: () async => db);
    await dao.ensureTables(db);
    await db.insert('ms_todo_tasks', {
      'task_id': 'A',
      'list_id': 'L',
      'title': '测试报告',
      'synced_at_ms': 1,
      'status': 'notStarted',
      'body_text': '不应复制'
    });
    await db.insert('goal_profiles', {
      'goal_id': 'G',
      'goal_title': '测试报告',
      'source_type': 'todo',
      'source_task_id': 'A',
      'created_at_ms': 1,
      'updated_at_ms': 1
    });
    await db.insert('goal_action_steps', {
      'step_id': 'S',
      'goal_id': 'G',
      'title': '交付',
      'created_at_ms': 1,
      'updated_at_ms': 1
    });
    final todo = (await src.list('todo')).single;
    final task = (await src.list('task')).single;
    expect(todo['relatedTask'], task['key']);
    expect(task.toString(), isNot(contains('不应复制')));
    final r = await src.writeFeedback(feedback(todo));
    expect(r['state'], 'recorded');
    expect(await src.writeFeedback(feedback(todo)), r);
    expect(await db.query('goal_reflections'), hasLength(1));
    expect((await src.list('task')).single['receipt'], false);
    await dao.completeStep('S');
    expect(
        (await src
            .writeFeedback({...feedback(todo), 'eventId': 'new'}))['state'],
        'stale');
    await db.update('ms_todo_tasks', {'status': 'completed'});
    expect(await src.list('task'), isEmpty);
    final receipt = (await src.list('task', origin: task['key'])).single;
    expect(receipt['receipt'], true);
    expect(receipt['action'], isNull);
  });

  test('tree source keeps active goal identity without copying other records',
      () async {
    expect(await src.list('tree'), isEmpty);
    await db.insert('zhixing_goals', {
      'id': 7,
      'title': '练习报告',
      'value_direction': '帮助复现',
      'created_at_ms': 1,
      'updated_at_ms': 2,
    });
    final tree = (await src.list('tree')).single;
    expect(tree['key'], 'tree-7');
    expect(tree['why'], '帮助复现');
    await db.update('zhixing_goals', {'status': 'archived'});
    expect(await src.list('tree'), isEmpty);
    expect((await src.list('tree', origin: 'tree-7')).single['retired'], true);
  });

  test('strategist retains only actionable steps under the right campaign',
      () async {
    final dao = XiangjiDao(database: db);
    await dao.createCampaign(
        id: 'c', title: '学习', northStar: '练习', strategicValue: '交付');
    await dao.createAction(
        id: 'a',
        title: '准备材料',
        whyChain: {},
        prediction: '45 分钟',
        campaignId: 'c');
    await dao.createAction(
        id: 'b',
        title: '失效的行动',
        whyChain: {},
        prediction: '',
        campaignId: 'c',
        state: XiangjiActionState.invalidated);
    final c = (await src.list('strategist', origin: 'strategist-c')).single;
    expect(c['stepId'], 'a');
    expect(c['action'], '准备材料');
  });
}

XiangjiGoalDraft _draft() {
  const guidance = XiangjiGuidance(
    systemId: 'yangming',
    mentorName: '王阳明',
    mechanismId: 'knowledge_action_gap',
    mechanismLabel: '知行连接',
    coreJudgment: '先形成一个真实行动。',
    selectionReason: '这是可撤回的起点。',
    boundaryNote: '不替代专业支持。',
    knowledgeView: '知识需要进入行动。',
    structureText: '目标—行动—反馈。',
    detailText: '根据现实反馈调整。',
    actionDerivation: '写下第一句。',
    confidence: 0.8,
    sources: <XiangjiSourceCitation>[],
  );
  const step = XiangjiDailyStep(
    id: 0,
    goalId: 0,
    goalVersionId: 0,
    actionText: '写下第一句。',
    triggerContext: '打开文档时。',
    minimumDone: '一句。',
    evidenceRule: '保留文字。',
    controllabilityReason: '由自己控制。',
    smallerVariant: '写一个词。',
    sourceSystemId: 'yangming',
    status: 'ready',
    createdAtMs: 0,
  );
  return const XiangjiGoalDraft(
    originalText: '开始写作',
    whyText: '保留表达与成长',
    higherValues: <String>['自主', '成长'],
    successDefinition: '完成一个可控行动',
    scopeText: '未来七天',
    guidance: guidance,
    step: step,
  );
}
