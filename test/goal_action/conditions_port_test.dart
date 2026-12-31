import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/external_data/todo_goal_dao.dart';
import 'package:quote_app/external_data/onenote_dao.dart';
import 'package:quote_app/external_data/todo_dao.dart';
import 'package:quote_app/goal_action/ports/conditions.dart';
import 'package:quote_app/goal_action/ports/contract.dart';
import 'package:quote_app/goal_action/ports/exchange.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/xiangji_future_strategist/xiangji_database.dart';
import 'package:quote_app/xiangji_future_strategist/xiangji_models.dart';
import 'package:quote_app/xiangji_future_strategist/xiangji_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  const nodeValues = {
    'need': '本省本期开放报名',
    'next': '打开报名简章核对时间',
    'where': '省考试院官网',
    'proof': '记录报名截止日期和原始网址',
  };
  const experiment = {
    'need': '本省本期开放报名',
    'next': '打开报名简章核对时间',
    'proof': '当前日期落在报名期内',
    'counter': '若已关闭，改查下期安排',
  };

  Future<WorkTask> open(int module,
      {String? operation,
      String linkId = 'g1-a1',
      int sourceModule = 0,
      WorkResult? previous,
      WorkResult? from}) async {
    return (await conditionsTask(WorkOrder(
      db: db,
      module: module,
      goal: '完成自考',
      standard: '取得毕业证',
      action: '确认本期报名',
      operation: operation ?? (module == 37 ? '37.tree' : '49.2'),
      need: from?.data['need'] ?? nodeValues['need']!,
      first: from?.next ?? nodeValues['next']!,
      proof: nodeValues['proof']!,
      sourceId: from?.recordId ?? '',
      sourceModule: sourceModule,
      sourceText: from?.text ?? '',
      sourceData: from?.data ?? const {},
      date: '2030-03-01',
      time: '10:00',
      previous: previous,
      linkId: linkId,
    )))!;
  }

  test(
      'opening either task, cancelling or failing validation makes no business records',
      () async {
    final tree = await open(37);
    final strategist = await open(49);
    expect(tree.writes, isTrue);
    expect(strategist.writes, isTrue);
    await expectLater(tree.submit({}), throwsStateError);
    await expectLater(
        strategist.submit({...experiment, 'counter': experiment['proof']!}),
        throwsStateError);
    expect(
        await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE name IN ('goal_profiles','xf_problem')"),
        isEmpty);
  });

  test(
      'necessary condition is an executable native problem node, with live progress and siblings',
      () async {
    final first = await open(37);
    expect(first.fields.first.initial, nodeValues['need']);
    final result = (await first.submit(nodeValues))!;
    final dao = TodoGoalDao(database: () async => db);
    final goalId = result.data['goalId'] as String;
    final goal = (await dao.getGoal(goalId))!;
    expect(goal.goalTitle, '完成自考');
    expect(goal.sourceType, 'manual_input');
    expect(goal.resultGoal, '取得毕业证');
    expect(await db.query('ms_todo_tasks'), isEmpty);
    expect((await dao.getSelectedSolutionPlan(goalId))!.solutionId,
        result.data['solutionId']);
    final nodes = await dao.listSelectedProblemNodes(goalId);
    final leaf = nodes.singleWhere((n) => n.nodeId == result.recordId);
    expect(leaf.parentNodeId,
        nodes.singleWhere((n) => n.parentNodeId.isEmpty).nodeId);
    expect(leaf.hasConcreteActionContract, isTrue);
    expect(leaf.actionWhen, '2030-03-01 10:00');
    expect(leaf.actionWhere, nodeValues['where']);
    expect(leaf.displayAction, result.next);
    expect(leaf.assumptions, result.data['need']);
    final step = await dao.createStepFromProblemNode(leaf,
        sourceTaskId: goal.sourceTaskId);
    final before = await open(37, previous: result);
    await dao.updateProblemNodeStatus(result.recordId, 'completed',
        completionNote: '已确认 3 月 12 日截止');
    final live = (await before.submit({}))!;
    expect(live.text, contains('3 月 12 日'));
    expect(live.data['status'], 'completed');
    expect(live.kind, 'condition');
    expect((await dao.getActionStep(step))!.status, 'completed');
    await expectLater(first.submit(nodeValues), throwsStateError);
    final reopened = await open(37, previous: live);
    expect(reopened.description, contains('3 月 12 日'));
    final sibling = (await reopened.submit(
        {...nodeValues, 'pick': 'new', 'need': '本专业可报考', 'next': '核对专业目录'}))!;
    expect(sibling.data['goalId'], goalId);
    expect(sibling.data['solutionId'], live.data['solutionId']);
    expect(sibling.recordId, isNot(live.recordId));
    expect((await dao.listSelectedProblemNodes(goalId)).length, 3);
    expect((await dao.getProblemNode(live.recordId))!.completionNote,
        '已确认 3 月 12 日截止');
    final latest = await open(37, previous: sibling);
    expect((await latest.submit({'pick': live.recordId}))!.text, live.text);
    await expectLater(latest.submit({'pick': 'unknown'}), throwsStateError);
    expect((await open(37, linkId: 'other')).description,
        isNot(contains('3 月 12 日')));
    await db.delete('goal_problem_nodes',
        where: 'node_id=?', whereArgs: [live.recordId]);
    await expectLater(latest.submit({'pick': live.recordId}), throwsStateError);
    expect((await dao.listGoals()).length, 1);
  });

  test(
      'problem node → strategist → native action, reality & verdict → same goal condition',
      () async {
    final source = (await (await open(37)).submit(nodeValues))!;
    final task = await open(49, from: source);
    expect(task.fields.firstWhere((f) => f.key == 'need').initial,
        source.data['need']);
    expect(task.fields.firstWhere((f) => f.key == 'next').initial, source.next);
    final result = (await task.submit(experiment))!;
    expect(result.data['sourceId'], source.recordId);
    final dao = XiangjiDao(database: db);
    final problemId = result.data['problemId'] as String;
    final actionId = result.data['actionId'] as String;
    expect((await dao.problem(problemId))!.goalText, '完成自考');
    expect((await dao.hypothesesForProblem(problemId)).single['id'],
        result.recordId);
    expect(
        (await dao.hypothesisTests(problemId))
            .single['discriminating_action_id'],
        actionId);
    expect((await dao.action(actionId))!.state, XiangjiActionState.ready);
    final repo = XiangjiRepository(dao: dao);
    await repo.startAction(actionId: actionId, userConfirmed: true);
    await repo.completeAction(actionId: actionId, realityFacts: ['公告显示上周已截止']);
    await repo.verifyAction(
        actionId: actionId, verdict: 'refutes', resolutionCriteriaMet: false);
    final reopened = await open(49, previous: result);
    expect(reopened.description, contains('上周已截止'));
    final live = (await reopened.submit({}))!;
    expect(live.kind, 'condition');
    expect(live.recordId, result.recordId);
    expect(live.data['status'], 'CONTRADICTED');
    expect(live.text, contains('挑战'));
    final second = (await reopened.submit(
        {...experiment, 'pick': 'new', 'need': '下周还可以补报', 'next': '致电考试院确认'}))!;
    expect(second.recordId, isNot(result.recordId));
    final again = await open(49, previous: second);
    expect((await again.submit({'pick': live.recordId}))!.text, live.text);
    expect(await db.query('xf_action'), hasLength(2));
    expect(await db.query('ms_todo_tasks'), isEmpty);
  });

  test(
      'failure halfway through a native insert leaves no partial experiment or problem tree',
      () async {
    await XiangjiDao(database: db).ensureSchema();
    await TodoGoalDao(database: () async => db).ensureTables();
    for (final table in ['goal_problem_nodes', 'xf_hypothesis_test']) {
      await db.execute(
          "CREATE TRIGGER fail_$table BEFORE INSERT ON $table BEGIN SELECT RAISE(ABORT, 'rollback'); END;");
    }
    await expectLater(
        (await open(37)).submit(nodeValues), throwsA(isA<DatabaseException>()));
    await expectLater(
        (await open(49)).submit(experiment), throwsA(isA<DatabaseException>()));
    for (final table in [
      'goal_profiles',
      'goal_solution_plans',
      'xf_problem',
      'xf_hypothesis',
      'xf_action',
      'xf_prediction'
    ]) {
      expect(await db.query(table), isEmpty, reason: table);
    }
  });
  Future<void> seedTasks() async {
    await TodoDao().ensureTables(db);
    await db.insert('ms_todo_lists',
        {'list_id': 'study', 'display_name': '自考', 'synced_at_ms': 1});
    for (final id in ['one', 'two', 'deleted', 'local_draft']) {
      await db.insert('ms_todo_tasks', {
        'task_id': id,
        'list_id': 'study',
        'title': '核对考试时间 $id',
        'status': 'notStarted',
        'due_date_time': '2030-04-01',
        'local_deleted': id == 'deleted' ? 1 : 0,
        'synced_at_ms': 10,
        'body_text': '不要导出待办正文',
      });
    }
  }

  test(
      'OneNote is title-only by default. Adding an excerpt is explicit and revision checked',
      () async {
    await OneNoteDao().ensureTables(db);
    await db.insert('ms_onenote_pages', {
      'id': 'page-1',
      'notebook_id': 'n',
      'section_id': 's',
      'title': '复习安排',
      'plain_text': '五月报名',
      'html_content': '不要导出 HTML',
      'synced_at_ms': 11,
    });
    final note = await open(37, operation: '37.1');
    expect(note.writes, isFalse);
    final result = (await note.submit({'page': 'page-1'}))!;
    expect(result.recordId, 'page-1');
    expect(result.text, contains('复习安排'));
    expect(result.text, isNot(contains('五月报名')));
    final excerpt =
        (await note.submit({'page': 'page-1', 'include': 'excerpt'}))!;
    expect(excerpt.text, contains('五月报名'));
    expect(excerpt.text, isNot(contains('HTML')));
    await db
        .update('ms_onenote_pages', {'synced_at_ms': 12, 'plain_text': '已修改'});
    await expectLater(note.submit({'page': 'page-1', 'include': 'excerpt'}),
        throwsStateError);
  });

  test(
      'local To Do selection and tree step binding only target the selected live task',
      () async {
    await seedTasks();
    final picker = await open(37, operation: '37.2');
    expect(picker.fields.single.options.containsKey('deleted'), isFalse);
    final task = (await picker.submit({'task': 'one'}))!;
    expect(task.next, '核对考试时间 one');
    expect(task.text, contains('2030-04-01'));
    expect(task.text, isNot(contains('正文')));
    final source = (await (await open(37)).submit(nodeValues))!;
    await expectLater(
        open(37, operation: '37.11', from: source), throwsStateError);
    final bind = await open(37, operation: '37.12', from: task);
    expect(bind.fields.last.initial, 'one');
    expect(bind.fields.last.options.containsKey('local_draft'), isFalse);
    final choice = {'target': source.recordId, 'task': 'one'};
    final link = (await bind.submit(choice))!;
    final receipt = await open(37, operation: '37.11', from: source);
    expect(receipt.writes, isFalse);
    expect(receipt.fields.single.key, 'target');
    expect(receipt.fields.first.initial, source.recordId);
    expect((await receipt.submit({'target': source.recordId}))!.data['todoId'],
        'one');
    expect((await receipt.submit(choice))!.recordId, link.recordId);
    await expectLater(
        receipt.submit({...choice, 'task': 'two'}), throwsStateError);
    expect(await db.query('goal_action_steps'), hasLength(1));
    final step = (await TodoGoalDao(database: () async => db)
        .getActionStep(link.recordId))!;
    expect(step.sourceNodeId, source.recordId);
    expect(step.writeBackToTodo, isTrue);
    expect(step.remoteTaskId, 'one');
    expect((await db.query('goal_sync_links')).single['todo_task_id'], 'one');
    await db.update('ms_todo_tasks', {'status': 'completed'},
        where: 'task_id=?', whereArgs: ['one']);
    await expectLater(picker.submit({'task': 'one'}), throwsStateError);
    final current =
        (await (await open(37, operation: '37.2')).submit({'task': 'one'}))!;
    expect(current.next, isEmpty);
    expect(current.kind, 'insight');
    expect(await db.query('ms_todo_tasks'), hasLength(4));
  });

  test(
      'only the explicitly selected strategist action can adopt a local checkbox, never its hypothesis',
      () async {
    await seedTasks();
    final dao = XiangjiDao(database: db);
    final first = (await (await open(49)).submit(experiment))!;
    final other = (await (await open(49, linkId: 'other')).submit(experiment))!;
    final bind = await open(49, operation: '49.10');
    final selection = {'target': first.recordId, 'task': 'one'};
    final binding = (await bind.submit(selection))!;
    expect((await bind.submit(selection))!.recordId, binding.recordId);
    await expectLater(
        bind.submit({...selection, 'task': 'two'}), throwsStateError);
    await expectLater(bind.submit({'target': other.recordId, 'task': 'two'}),
        throwsStateError);
    await (await open(49, operation: '49.10', linkId: 'other'))
        .submit({'target': other.recordId, 'task': 'two'});
    await db.update('ms_todo_tasks', {'status': 'completed'});
    final inspect = await open(49, operation: '49.11');
    expect(inspect.fields.first.options.keys, [first.recordId]);
    final preview = (await inspect.submit({'target': first.recordId}))!;
    expect(preview.text, contains('待办已勾选'));
    expect((await dao.action(first.data['actionId']))!.state,
        XiangjiActionState.ready);
    await inspect.submit({'target': first.recordId, 'mode': 'done'});
    expect((await dao.action(first.data['actionId']))!.state,
        XiangjiActionState.done);
    expect((await dao.action(other.data['actionId']))!.state,
        XiangjiActionState.ready);
    expect(await dao.realityResult(first.data['actionId']), isNull);
    expect(
        (await dao.hypothesesForProblem(first.data['problemId']))
            .single['status'],
        'PROPOSED');
    expect((await dao.todoBindings()), hasLength(2));
    final supplement =
        await open(49, operation: '49.7', from: first, sourceModule: 49);
    final fact = (await supplement.submit({
      'mode': 'record',
      'target': first.recordId,
      'fact': '官网显示报名截止日为下周五'
    }))!;
    expect(fact.data['problemState'], 'VERIFYING');
    final verdict =
        await open(49, operation: '49.8', from: fact, sourceModule: 49);
    final verified = (await verdict
        .submit({'verdict': 'supports', 'target': first.recordId}))!;
    expect(verified.data['status'], 'SUPPORTED');
    expect(verified.data['problemState'], isNot('RESOLVED'));
    expect((await dao.action(other.data['actionId']))!.state,
        XiangjiActionState.ready);
  });

  test(
      'receipts preserve the exact node through strategy, fact, verdict and write-back',
      () async {
    final store = JourneyStore(() async => db);
    await store.read();
    final goal = <String, dynamic>{
      'id': 'g',
      'title': '取得会计证书',
      'standard': '核对毕业资格',
      'rev': 1,
      'status': 'active',
      'events': [],
      'at': 0,
      'steps': [
        {'name': '报考'}
      ],
      'act': {
        'id': 'a',
        'name': '本期报考',
        'first': nodeValues['next'],
        'need': nodeValues['need'],
        'proof': nodeValues['proof'],
        'checked': false
      }
    };
    await store.save(0, {
      'schema': 1,
      'goals': [goal],
      'id': 'g',
      'feedback': []
    });
    final ex = Exchange(db);
    final scope = <String, dynamic>{
      'goal': 'g',
      'rev': 1,
      'action': 'a',
      'name': '本期报考'
    };
    Future<Document> handoff(String operation, Map<String, String> values,
        {Document? source}) async {
      final query = {
        ...scope,
        'module': int.parse(operation.split('.').first),
        'operation': operation,
        'source': source?['id']
      };
      final order = await ex.prepare(query);
      final task = (await conditionsTask(order))!;
      final initial = {
        for (final field in task.fields) field.key: field.initial
      };
      await ex.check(query, order);
      final result = (await task.submit({...initial, ...values}))!;
      return ex.record(query, order, task.title, result);
    }

    final node = await handoff('37.tree', nodeValues);
    final created = await handoff('49.2', {'counter': experiment['counter']!},
        source: node);
    expect(created['data']['sourceId'], node['recordId']);
    expect(created['data']['proof'], nodeValues['proof']);
    final other = await handoff('37.tree',
        {...nodeValues, 'pick': 'new', 'need': '该专业允许报考', 'next': '核对专业目录'});
    final otherTest =
        await handoff('49.2', {'counter': '该专业要求额外证书'}, source: other);
    expect(otherTest['recordId'], isNot(created['recordId']));
    expect(otherTest['data']['sourceId'], other['recordId']);
    final started = await handoff('49.7', {'mode': 'start'}, source: created);
    expect(started['recordId'], created['recordId']);
    expect(started['data']['actionState'], 'IN_PROGRESS');
    await expectLater(
        handoff('49.7', {'mode': 'record'}, source: started), throwsStateError);
    const observation = '查到本期已过截止日';
    final fact = await handoff('49.7', {'mode': 'record', 'fact': observation},
        source: started);
    expect(fact['data']['observed'], observation);
    final verdict = await handoff('49.8', {'verdict': 'refutes'}, source: fact);
    expect(verdict['data']['status'], 'CONTRADICTED');
    final returned =
        await handoff('37.tree', {'state': 'completed'}, source: verdict);
    expect(returned['recordId'], node['recordId']);
    expect(returned['data']['observed'], observation);
    expect(returned['text'], contains('是否成立待确认'));
    final dao = TodoGoalDao(database: () async => db);
    expect(
        (await dao.getProblemNode(other['recordId']))!.status, 'not_started');
    expect((await store.read()).$2!['goals'][0]['act']['checked'], false);
    final inbox = await ex.inbox(scope);
    expect(inbox.last['source'], verdict['id']);
    expect(
        (await handoff('37.tree', {}, source: verdict))['id'], returned['id']);
    await expectLater(
        handoff('37.tree', {'state': 'failed', 'observed': '新的解释'},
            source: verdict),
        throwsStateError);
    await expectLater(handoff('49.8', {'verdict': 'supports'}, source: fact),
        throwsStateError);
  });

  test('a stale check cannot overwrite a changed node or its step', () async {
    final node = (await (await open(37)).submit(nodeValues))!;
    final inspect = await open(37, previous: node);
    final dao = TodoGoalDao(database: () async => db);
    final stepId = await dao
        .createStepFromProblemNode((await dao.getProblemNode(node.recordId))!);
    final args = {
      'pick': node.recordId,
      'state': 'completed',
      'observed': '确定本期条件'
    };
    await db.execute(
        "CREATE TRIGGER stop_advance BEFORE UPDATE ON goal_action_steps BEGIN SELECT RAISE(ABORT,'rollback'); END;");
    await expectLater(inspect.submit(args), throwsA(isA<DatabaseException>()));
    expect((await dao.getProblemNode(node.recordId))!.status, 'not_started');
    await db.execute('DROP TRIGGER stop_advance');
    await dao.updateProblemNodeStatus(node.recordId, 'failed',
        completionNote: '无法打开官网');
    await expectLater(inspect.submit(args), throwsStateError);
    expect((await dao.getProblemNode(node.recordId))!.completionNote, '无法打开官网');
    expect((await dao.getActionStep(stepId))!.status, 'blocked');
  });
}
