import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../external_data/todo_goal_dao.dart';
import '../../external_data/todo_goal_models.dart';
import '../../xiangji_future_strategist/xiangji_database.dart';
import '../../xiangji_future_strategist/xiangji_models.dart';
import '../../xiangji_future_strategist/xiangji_repository.dart';
import '../../xiangji_future_strategist/xiangji_rev4_models.dart';
import 'contract.dart';

/// Local workflows only. Opening this task must not create an empty goal or
/// call Microsoft, an AI service, or the strategist's background monitor.
Future<WorkTask?> conditionsTask(WorkOrder order) async {
  final tree = order.module == 37;
  if (!tree && order.module != 49) return null;
  if (order.linkId.trim().isEmpty || order.goal.trim().isEmpty) {
    throw StateError('请先选定要核查的目标。');
  }
  final port = _Conditions(order, tree);
  if (tree && order.operation == '37.1') return _noteTask(order);
  if (tree && const {'37.2', '37.11', '37.12'}.contains(order.operation) ||
      !tree && const {'49.10', '49.11'}.contains(order.operation)) {
    return _todoTask(port);
  }
  if (!tree && const {'49.7', '49.8'}.contains(order.operation)) {
    return _testProgress(port);
  }
  if (order.operation.isNotEmpty &&
      order.operation != (tree ? '37.tree' : '49.2')) return null;
  final rows = await port.read();
  final previous = order.previous?.recordId ?? '';
  final selected = rows.where((row) => row.recordId == previous).firstOrNull;
  final incoming = port.incoming(rows);
  if (tree &&
      order.sourceModule == 49 &&
      (order.sourceData['sourceId']?.toString() ?? '').startsWith('zx_tree_') &&
      incoming == null) {
    throw StateError('检验对应的原问题树节点已移除，请先重新核对。');
  }
  final existing = incoming ?? selected ?? rows.firstOrNull;
  // A new prerequisite can be passed to the same strategist more than once.
  // Never default to returning the hypothesis for a different prerequisite.
  final newSource = !tree &&
      order.sourceModule == 37 &&
      order.sourceId.startsWith('zx_tree_') &&
      incoming == null;
  final fresh = existing == null;
  final name = tree ? '前提' : '假设';
  final add = fresh ? '' : '新增时填写 · ';
  final initialNeed =
      !newSource && rows.any((r) => r.data['need'] == order.need)
          ? ''
          : order.need;
  final disappeared = previous.isNotEmpty && selected == null;
  // Allocate at form creation so even a repeated submit targets the same ID.
  final suffix =
      fresh && !disappeared ? '' : '-${DateTime.now().microsecondsSinceEpoch}';
  return WorkTask(
    title: tree ? '问题树 · 必要前提' : '向己 · 核验关键假设',
    description: [
      if (tree)
        '把要核实的前提拆成可执行的核查动作，保存到本地问题树。完成核查只代表查过，是否满足条件仍由你核实。不会读写 OneNote 或 Microsoft To Do。'
      else
        '为假设设计一次检验，保存到未来军师。不会自动开始行动，也不会把假设当作事实。',
      if (disappeared) '上次关联的记录已移除或不再可用，不能从历史摘要恢复。',
      if (existing != null && !newSource)
        '原模块最新记录\n${existing.text}\n核查动作：${existing.next}',
      if (newSource && !fresh)
        '已带入另一条前提。默认新建检验，保留先前的假设和结论。'
      else if (!fresh)
        '默认只带回所选记录。需要核查另一项时，选择“另建$name”并填写下方内容。',
    ].join('\n\n'),
    writes: true,
    button: fresh ? (tree ? '保存问题树并带回' : '保存检验行动并带回') : '按所选操作处理并带回',
    fields: [
      if (existing != null)
        WorkField('pick', '选择原模块中的$name',
            initial: newSource ? 'new' : existing.recordId,
            options: {
              for (final row in rows) row.recordId: row.text,
              'new': '另建$name',
            }),
      if (tree && !fresh) ...[
        const WorkField('state', '对已有核查节点的操作', initial: 'read', options: {
          'read': '读取最新记录',
          'completed': '已核查，写回结果',
          'failed': '受阻，写回原因'
        }),
        WorkField('observed', '写回时填写 · 实际核查结果或障碍',
            initial: order.sourceModule == 49
                ? order.sourceData['observed'] ?? ''
                : order.fact,
            required: false),
      ],
      WorkField('need', tree ? '${add}第一个必须核实的前提' : '${add}可被验证或推翻的假设',
          initial: initialNeed,
          hint: tree ? '例如，本省本期是否开放该科目报名？' : '例如，本期报名还未截止',
          required: fresh),
      WorkField('next', '${add}具体怎么核查',
          initial: initialNeed.isNotEmpty || fresh ? order.first : '',
          hint: '例如，核对考试院本期报考简章中的报名日期',
          required: fresh),
      if (tree)
        WorkField('where', '${add}在哪儿核查',
            hint: '例如，省考试院官网或报名窗口', required: fresh),
      WorkField('proof', tree ? '${add}需要留存什么证据' : '${add}什么结果支持假设',
          initial: tree && fresh
              ? order.proof
              : !tree && order.sourceModule == 37
                  ? order.sourceData['proof'] ?? ''
                  : '',
          hint: tree ? '例如，记下公告发布日期、报名截止日和网址' : '例如，官网明确显示报名仍开放',
          required: fresh),
      if (!tree)
        WorkField('counter', '${add}什么结果需要改道',
            hint: '例如，已过截止日，改查下一期安排', required: fresh),
    ],
    submit: (values) async {
      final pick =
          values['pick'] ?? (newSource ? 'new' : existing?.recordId) ?? 'new';
      if (!fresh && pick != 'new') {
        final target = rows.where((r) => r.recordId == pick).firstOrNull;
        if (target == null) {
          throw StateError('记录与本次行动不匹配。');
        }
        if (tree && (values['state'] ?? 'read') != 'read') {
          return port.recordCheck(
              target, values['state']!, values['observed']?.trim() ?? '');
        }
        return port.requireRecord(pick);
      }
      if (tree && (values['state'] ?? 'read') != 'read') {
        throw StateError('需要先选择一个已有核查节点。');
      }
      String field(String key) {
        final value = values[key]?.trim() ?? '';
        if (value.isEmpty) throw StateError('请填完整$name、核查动作和核查依据。');
        return value;
      }

      final need = field('need'), next = field('next'), proof = field('proof');
      if (rows.any((r) => r.data['need'] == need && r.next == next)) {
        throw StateError('这一项已有相同的核查动作，请直接选择原记录。');
      }
      if (tree) {
        return port.addNode(
          need,
          next,
          proof,
          field('where'),
          suffix,
          rows,
        );
      }
      final counter = field('counter');
      if (counter == proof) throw StateError('支持结果和改道条件需要能区分。');
      return port.addHypothesis(need, next, proof, counter, suffix);
    },
  );
}

/// Resolve a node selected in the native tree against this exact action.
/// The returned identifiers and state come from the DAO, never the WebView.
Future<WorkResult?> originalCondition(WorkOrder order, String nodeId) async {
  if (order.module != 37 || order.linkId.isEmpty || nodeId.isEmpty) return null;
  return (await _Conditions(order, true).read())
      .where((node) => node.recordId == nodeId)
      .firstOrNull;
}

class _Conditions {
  _Conditions(this.order, this.tree);
  final WorkOrder order;
  final bool tree;

  String get root => 'zx_${tree ? 'tree' : 'experiment'}_${order.linkId}';
  String get action => order.action.isEmpty ? order.goal : order.action;

  WorkResult? incoming(Iterable<WorkResult> rows) {
    final id = order.sourceId;
    if (id.isEmpty) return null;
    return rows
        .where((row) =>
            row.recordId == id ||
            row.recordId == order.sourceData['targetId'] ||
            (tree &&
                order.sourceModule == 49 &&
                row.recordId == order.sourceData['sourceId']) ||
            (!tree && row.data['sourceId'] == id))
        .firstOrNull;
  }

  Future<WorkResult> recordCheck(
      WorkResult row, String status, String note) async {
    if (!const {'completed', 'failed'}.contains(status) || note.isEmpty) {
      throw StateError('请写下实际核查结果或受阻原因。');
    }
    final current = await requireRecord(row.recordId);
    if (current.text != row.text ||
        current.next != row.next ||
        current.data['status'] == 'completed') {
      throw StateError('该节点已更新或已核查，请重新读取。');
    }
    await TodoGoalDao(database: () async => order.db).updateProblemNodeStatus(
      row.recordId,
      status,
      completionNote: note,
      expectedGoal: root,
      expectedUpdate: row.data['updatedAt'] as int,
    );
    return requireRecord(row.recordId);
  }

  Future<List<WorkResult>> read() async {
    // A fresh installation may not have initialised either module yet.
    final tables = await order.db.rawQuery(
      "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",
      [tree ? 'goal_problem_nodes' : 'xf_hypothesis'],
    );
    if (tables.isEmpty) return [];
    return tree ? _nodes() : _hypotheses();
  }

  Future<WorkResult> requireRecord(String id) async =>
      (await read()).where((r) => r.recordId == id).firstOrNull ??
      (throw StateError('原记录已变更或移除，请重新打开核对。'));

  Future<WorkResult> addNode(String need, String next, String proof,
      String where, String suffix, List<WorkResult> rows) async {
    final id = '$root-check$suffix';
    final trigger = '${order.date} ${order.time}'.trim();
    final plan = TodoGoalSolutionPlan.fromJson({
      'title': '核实“$action”的必要前提',
      'methodName': '知行 · 必要前提核查',
      'problemDefinition': action,
      'coreValueFocus': order.goal,
      'keyAssumptions': need,
      'evidencePlan': proof,
      'nodes': [
        {
          'id': 'root',
          'title': action,
          'nodeType': 'problem',
          'relationType': 'and',
          'acceptanceCriteria': '逐项核查必要前提，再决定是否按原计划推进。',
        },
        {
          'id': 'check',
          'parentId': 'root',
          'nodeType': 'action',
          'title': '核查：$need',
          'logicQuestion': need,
          'assumptions': need,
          'evidenceNeeded': proof,
          'actionableStep': next,
          'actionWhen': trigger.isEmpty ? '开始“$action”前' : trigger,
          'actionWhere': where,
          'actionObject': need,
          'actionProcedure': next,
          'actionOutput': proof,
          'acceptanceCriteria': proof,
          'sequenceOrder': rows.length + 1,
        }
      ],
    });
    final dao = TodoGoalDao(database: () async => order.db);
    await dao.createPrerequisiteTree(
      goalId: root,
      title: order.goal,
      standard: order.standard,
      action: action,
      plan: plan,
      nodeIds: {'root': '$root-root', 'check': id},
      appendTo: rows.isEmpty ? '' : rows.first.data['solutionId'] as String,
    );
    return requireRecord(id);
  }

  Future<List<WorkResult>> _nodes() async {
    final rows = await order.db.rawQuery('''
      SELECT n.*,
        (SELECT s.remote_task_id FROM goal_action_steps s
         WHERE s.goal_id=n.goal_id AND s.source_node_id=n.node_id
            AND s.write_back_to_todo=1 AND COALESCE(s.remote_task_id,'')!=''
         ORDER BY s.updated_at_ms DESC LIMIT 1) AS linked_todo
      FROM goal_problem_nodes n
      JOIN goal_solution_plans p ON p.solution_id=n.solution_id AND p.goal_id=n.goal_id
      JOIN goal_profiles g ON g.goal_id=n.goal_id
      WHERE n.goal_id=? AND n.parent_node_id=? AND g.source_task_id=?
        AND g.status!='deleted' AND p.status!='archived'
      ORDER BY n.updated_at_ms DESC, n.node_id
    ''', [root, '$root-root', 'manual_goal_$root']);
    return rows.map((row) {
      final node = TodoGoalProblemNode.fromMap(row);
      final status = switch (node.status) {
        'completed' => '核查已完成，前提是否成立待确认',
        'failed' => '核查受阻',
        'in_progress' => '核查中',
        _ => '待核查',
      };
      return WorkResult(
        kind: 'condition',
        recordId: node.nodeId,
        next: node.displayAction,
        text: [
          '$status · ${node.assumptions}',
          '核查依据：${node.evidenceNeeded}',
          if (node.completionNote.isNotEmpty) '原记录：${node.completionNote}',
        ].join('\n'),
        data: {
          'goalId': node.goalId,
          'solutionId': node.solutionId,
          'need': node.assumptions,
          'status': node.status,
          'proof': node.evidenceNeeded,
          if (node.completionNote.isNotEmpty) 'observed': node.completionNote,
          'updatedAt': row['updated_at_ms'],
          if (row['linked_todo'] != null) 'todoId': row['linked_todo'],
        },
      );
    }).toList();
  }

  Future<WorkResult> addHypothesis(String need, String next, String proof,
      String counter, String suffix) async {
    final id = '$root$suffix';
    await XiangjiDao(database: order.db).createHypothesisExperiment(
      rootGoalId: root,
      problemId: id,
      sourceRef: order.sourceId,
      goal: order.goal,
      action: action,
      assumption: need,
      experiment: next,
      prediction: proof,
      counterexample: counter,
    );
    return requireRecord('$id-hypothesis');
  }

  Future<List<WorkResult>> _hypotheses() async {
    final rows = await order.db.rawQuery('''
      SELECT h.id, h.statement, h.status, h.problem_id, t.conclusion,p.state AS problem_state,
             t.id AS test_id, a.id AS action_id, a.title, a.state, a.prediction,
             e.source_ref, t.expected_patterns_json, a.todo_ref,
             (SELECT facts_json FROM xf_reality_result WHERE action_id=a.id
              ORDER BY observed_at_ms DESC LIMIT 1) AS facts
      FROM xf_problem p JOIN xf_hypothesis h ON p.id=h.problem_id
      JOIN xf_raw_event e ON e.id=p.raw_event_id
      JOIN xf_hypothesis_test t ON t.problem_id=p.id AND t.id=p.id||'-test'
      JOIN xf_action a ON a.problem_id=p.id AND a.id=t.discriminating_action_id
      WHERE p.root_goal_id=? AND h.id=p.id||'-hypothesis'
        AND p.problem_status!='ARCHIVED'
      ORDER BY h.updated_at_ms DESC, h.id
    ''', [root]);
    return rows.map((row) {
      final status = XiangjiHypothesisStatus.values
          .where((v) => v.wire == row['status'])
          .firstOrNull
          ?.label;
      final phase = XiangjiActionState.values
          .where((v) => v.wire == row['state'])
          .firstOrNull
          ?.label;
      final facts = _lines(row['facts']);
      final patterns = _lines(row['expected_patterns_json']);
      return WorkResult(
        kind: 'condition',
        recordId: row['id'] as String,
        next: row['title'] as String,
        text: [
          '${status ?? '待核实'} · ${row['statement']}',
          if (row['conclusion'] == '' && phase != null) '检验进度：$phase',
          '检验标准：${row['prediction']}',
          if (patterns.length > 1) '改道条件：${patterns[1]}',
          if (facts.isNotEmpty) '原记录：${facts.join('；')}',
          if (row['conclusion'] != '') '验算：${row['conclusion']}',
        ].join('\n'),
        data: {
          'problemId': row['problem_id'],
          'testId': row['test_id'],
          'actionId': row['action_id'],
          'actionState': row['state'],
          'problemState': row['problem_state'],
          'hasFacts': facts.isNotEmpty,
          if (facts.isNotEmpty) 'observed': facts.join('\n'),
          'proof': row['prediction'],
          if (patterns.length > 1) 'counter': patterns[1],
          'todoId': row['todo_ref'],
          'sourceId': row['source_ref'],
          'need': row['statement'],
          'status': row['status'],
        },
      );
    }).toList();
  }

  static List<String> _lines(Object? raw) {
    if (raw is! String) return [];
    try {
      final parsed = jsonDecode(raw);
      if (parsed is List) return parsed.whereType<String>().toList();
    } on FormatException {
      // Never return malformed legacy JSON as observed evidence.
    }
    return [];
  }
}

/// Use the strategist's state machine for the particular action. A completed
/// checkbox can serve only as the starting point for recording reality.
Future<WorkTask> _testProgress(_Conditions port) async {
  final o = port.order;
  final verify = o.operation == '49.8';
  final rows = await port.read();
  final eligible = rows.where((r) {
    final d = r.data;
    if (verify)
      return d['hasFacts'] == true && d['problemState'] == 'VERIFYING';
    return d['hasFacts'] != true &&
        const {'READY', 'IN_PROGRESS', 'BLOCKED', 'DONE'}
            .contains(d['actionState']);
  }).toList();
  final previousId = o.previous?.recordId;
  final previous = eligible.where((r) => r.recordId == previousId).firstOrNull;
  final source = port.incoming(rows);
  if (source != null && !eligible.contains(source)) {
    throw StateError(
        verify ? '这次检验缺少实际观察或已经验算。请核对检验进度。' : '这次检验已有结果或不能执行。请核对假设或进入验算。');
  }
  if (eligible.isEmpty) {
    throw StateError(verify ? '请先开始检验并登记实际结果。' : '暂无可执行的检验，请先在未来军师保存本次假设。');
  }
  final selected =
      source ?? previous ?? (eligible.length == 1 ? eligible.single : null);
  final phases = eligible.map((r) => r.data['actionState']).toSet();
  final canStart = phases.contains('READY');
  final canFinish = phases.any((p) => p != 'READY');
  return WorkTask(
    title: verify ? '未来军师 · 对照预测验算假设' : '未来军师 · 开始检验或回填现实结果',
    description: verify
        ? '对照事前预测、实际观察和改道条件。只有你确认的结论才会写回假设，知行目标仍需独立验收。'
        : '先选择开始，真正核查后再登记观察。已绑定待办的行动请先通过“核对待办完成状态”同步已勾选状态，此处不会更改外部待办。',
    writes: true,
    button: verify ? '保存检验结论并带回' : '确认所选操作并带回',
    fields: [
      WorkField('target', '本次检验', initial: selected?.recordId ?? '', options: {
        for (final r in eligible) r.recordId: '${r.next}\n${r.text}',
      }),
      if (verify)
        const WorkField('verdict', '实际观察与事前预测的关系', options: {
          'supports': '支持本次预测',
          'partly_supports': '部分支持，需收窄范围',
          'refutes': '与预测相反，考虑改道',
          'unknown': '证据仍不足',
        })
      else ...[
        WorkField('mode', '操作', options: {
          if (canStart) 'start': '我决定开始这次检验',
          if (canFinish) 'record': '我已执行，保存实际观察',
        }),
        if (canFinish)
          WorkField('fact', '登记结果时填写 · 实际观察',
              required: !canStart,
              initial: o.sourceModule == 37
                  ? o.sourceData['observed'] ?? ''
                  : o.fact),
      ],
    ],
    submit: (values) async {
      final row =
          eligible.where((r) => r.recordId == values['target']).firstOrNull;
      if (row == null) throw StateError('请选择本次行动中的检验。');
      final current = await port.requireRecord(row.recordId);
      if (jsonEncode(row.toJson()) != jsonEncode(current.toJson()))
        throw StateError(_sourceChanged);
      final repo = XiangjiRepository(dao: XiangjiDao(database: o.db));
      final action = row.data['actionId'] as String;
      final phase = row.data['actionState'];
      if (verify) {
        final verdict = values['verdict'];
        if (!const {'supports', 'partly_supports', 'refutes', 'unknown'}
            .contains(verdict)) throw StateError('请选择检验结论。');
        await repo.verifyAction(
            actionId: action, verdict: verdict!, resolutionCriteriaMet: false);
      } else if (values['mode'] == 'start' && phase == 'READY') {
        await repo.startAction(actionId: action, userConfirmed: true);
      } else if (values['mode'] == 'record' && phase != 'READY') {
        final fact = values['fact']?.trim() ?? '';
        if (fact.isEmpty) throw StateError('请先记录实际观察。');
        if (phase == 'DONE') {
          await repo.recordRealityForCompletedAction(
              actionId: action, realityFacts: [fact]);
        } else {
          if (row.data['todoId'] != '')
            throw StateError('请先用“核对待办完成状态”核实已绑定的检验行动。');
          await repo.completeAction(actionId: action, realityFacts: [fact]);
        }
      } else {
        throw StateError('请按所选行动的实际进度选择操作。');
      }
      return port.requireRecord(row.recordId);
    },
  );
}

typedef _Row = Map<String, Object?>;
const _sourceChanged = '本地来源已更改或移除，请重新打开核对。';

Future<bool> _hasTable(DatabaseExecutor db, String table) async =>
    (await db.rawQuery(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",
            [table]))
        .isNotEmpty;

Future<WorkTask> _noteTask(WorkOrder order) async {
  const empty = '本机暂无已同步的 OneNote 页面，请先在外部数据同步中选择需要的笔记。';
  if (!await _hasTable(order.db, 'ms_onenote_pages')) throw StateError(empty);
  final pages = await order.db.rawQuery('''
    SELECT p.id, p.title, p.last_modified_time, p.synced_at_ms,
      b.display_name AS book, s.display_name AS section
    FROM ms_onenote_pages p
    LEFT JOIN ms_onenote_notebooks b ON p.notebook_id=b.id
    LEFT JOIN ms_onenote_sections s ON p.section_id=s.id
    ORDER BY p.last_modified_time DESC, p.id
  ''');
  if (pages.isEmpty) throw StateError(empty);
  final options = {
    for (final p in pages)
      p['id'] as String: [p['book'], p['section'], p['title'] ?? '无标题页面']
          .whereType<String>()
          .join(' / '),
  };
  final previous = order.previous?.recordId;
  return WorkTask(
    title: 'OneNote · 选取本地笔记',
    description: '只从本机已同步的页面选择。默认带回页名，不读正文、附件或账号信息。',
    fields: [
      WorkField('page', '笔记本 / 分区 / 页面',
          options: options,
          initial: options.containsKey(previous) ? previous! : ''),
      const WorkField('include', '带回范围',
          initial: 'title',
          options: {'title': '仅页名', 'excerpt': '页名与正文开头（最多 160 字）'}),
    ],
    submit: (v) async {
      final id = v['page'];
      if (!options.containsKey(id)) throw StateError('请选择一个页面。');
      final picked = pages.firstWhere((p) => p['id'] == id);
      final include = v['include'] == 'excerpt';
      final current = await order.db.query('ms_onenote_pages',
          columns: [
            'title',
            'last_modified_time',
            'synced_at_ms',
            if (include) 'substr(plain_text,1,160) AS excerpt'
          ],
          where: 'id=?',
          whereArgs: [id]);
      if (current.isEmpty ||
          ['title', 'last_modified_time', 'synced_at_ms']
              .any((k) => current.single[k] != picked[k])) {
        throw StateError(_sourceChanged);
      }
      final title = picked['title'] ?? '无标题页面';
      final snippet = (current.single['excerpt'] as String?)?.trim() ?? '';
      if (include && snippet.isEmpty) throw StateError('本地没有正文，请改为仅带回页名。');
      return WorkResult(
          recordId: id!,
          text: 'OneNote · $title${include ? '\n$snippet' : ''}',
          data: {
            'version': picked['last_modified_time'] ?? picked['synced_at_ms']
          });
    },
  );
}

String _taskInfo(_Row row) {
  final due = row['due_date_time'] as String? ?? '';
  return [
    row['title'],
    row['status'] == 'completed' ? '待办已勾选' : '待办未勾选',
    if (due.isNotEmpty) '到期 $due',
  ].join(' · ');
}

Future<List<_Row>> _taskRows(DatabaseExecutor db, {String? id, String? root}) =>
    db.rawQuery('''
    SELECT t.task_id,t.title,t.status,t.list_id,t.due_date_time,t.last_modified_date_time,
      t.local_status,t.synced_at_ms,l.display_name
    FROM ms_todo_tasks t LEFT JOIN ms_todo_lists l ON t.list_id=l.list_id
    WHERE COALESCE(t.local_deleted,0)=0 AND COALESCE(l.local_deleted,0)=0
      AND COALESCE(t.local_status,'') NOT IN ('remote_deleted','pending_delete')
      AND COALESCE(l.local_status,'') NOT IN ('remote_deleted','pending_delete')
      ${id == null ? '' : 'AND t.task_id=?'}
      ${root == null ? '' : '''AND EXISTS (
        SELECT 1 FROM xf_todo_binding b JOIN xf_action a ON a.id=b.action_id
        JOIN xf_problem p ON p.id=a.problem_id
        WHERE p.root_goal_id=? AND b.todo_task_id=t.task_id AND b.todo_list_id=t.list_id)'''}
    ORDER BY t.is_my_day DESC,t.last_modified_date_time DESC,t.task_id
  ''', [if (id != null) id, if (root != null) root]);

Future<WorkTask> _todoTask(_Conditions port) async {
  final order = port.order;
  final select = order.operation == '37.2';
  final receipt = order.operation == '37.11';
  final check = order.operation == '49.11';
  final title = switch (order.operation) {
    '37.2' => 'Microsoft To Do · 选取待办',
    '37.11' => '问题树 · 确认写回回执',
    '37.12' => '问题树 · 关联已有待办',
    '49.10' => '未来军师 · 为检验行动绑定待办',
    _ => '未来军师 · 核对待办完成状态',
  };
  final targets = <String, WorkResult>{};
  if (!select) {
    for (final result in await port.read()) {
      final d = result.data;
      if (receipt && d['todoId'] == null) continue;
      if (port.tree &&
          !receipt &&
          !['not_started', 'in_progress'].contains(d['status'])) continue;
      if (!port.tree &&
          (check
              ? d['todoId'] == ''
              : !['READY', 'BLOCKED', 'IN_PROGRESS']
                  .contains(d['actionState']))) continue;
      targets[result.recordId] = result;
    }
    if (targets.isEmpty) {
      if (receipt) throw StateError('没有已关联的步骤，请先用“关联已有待办”核对本地记录。');
      throw StateError(check
          ? '请先为这次检验行动绑定待办。'
          : port.tree
              ? '请先在“问题树 · 必要前提”保存一个待核查动作。'
              : '请先在“核验关键假设”保存一个检验行动。');
    }
  }
  const empty = '本机没有匹配的待办，请先在外部数据同步中核对任务。';
  if (!await _hasTable(order.db, 'ms_todo_tasks')) throw StateError(empty);
  final tasks = {
    for (final r in await _taskRows(order.db, root: check ? port.root : null))
      if ((receipt &&
              targets.values.any((e) => e.data['todoId'] == r['task_id'])) ||
          select ||
          check ||
          (!receipt &&
              r['local_status'] == 'synced' &&
              !(r['task_id'] as String).startsWith('local_')))
        r['task_id'] as String: r,
  };
  if (tasks.isEmpty) throw StateError(empty);
  final last = order.previous?.data;
  final taskId = tasks.containsKey(order.sourceId)
      ? order.sourceId
      : order.sourceData['todoId'] ?? last?['todoId'];
  final targetId = port.incoming(targets.values)?.recordId ?? last?['targetId'];
  return WorkTask(
    title: title,
    writes: !select && !receipt,
    description: select
        ? '从本地清单选择一条与目标有关的任务，带回标题、期限和勾选状态。不会读取任务正文或修改待办。'
        : receipt
            ? '只核对本机已关联的步骤、远端任务编号与最近同步状态，不创建任务或修改绑定。'
            : check
                ? '只核对所选行动已绑定的本地待办。若选择同步，已勾选的待办仅标记这条行动完成，假设和目标仍需验证。'
                : port.tree
                    ? '选定问题树动作与本机已同步的任务。只在本地登记对应关系，未转成步骤的动作会生成一个本地步骤。不会向 Microsoft 写入。'
                    : '把所选检验行动和已同步待办关联。已有不同关联时保留原记录。此处只写本地关联，之后原模块完成行动时会联动这条待办。',
    button: select
        ? '带回所选待办'
        : receipt
            ? '核对本地回执并带回'
            : check
                ? '按所选方式核对并带回'
                : '保存本地关联并带回',
    fields: [
      if (!select)
        WorkField('target', port.tree ? '本目标的核查节点' : '本目标的检验行动',
            initial: targets.containsKey(targetId) ? targetId as String : '',
            options: {
              for (final e in targets.entries)
                e.key: [
                  e.value.data['need'],
                  e.value.next,
                  if (check || receipt)
                    tasks[e.value.data['todoId']] == null
                        ? '本地待办已移除'
                        : _taskInfo(tasks[e.value.data['todoId']]!),
                ].join('\n')
            }),
      if (!check && !receipt)
        WorkField('task', '选择本地待办',
            initial: tasks.containsKey(taskId) ? taskId as String : '',
            options: {
              for (final e in tasks.entries)
                e.key:
                    '${e.value['display_name'] ?? '清单'} / ${_taskInfo(e.value)}'
            }),
      if (check)
        const WorkField('mode', '处理方式',
            initial: 'read',
            options: {'read': '只核对状态', 'done': '若待办已勾选，同步该检验行动为已完成'}),
    ],
    submit: (v) => order.db.transaction((tx) async {
      final target = targets[v['target']];
      if (!select && target == null) throw StateError('请选择本目标内的动作。');
      final id =
          check || receipt ? target!.data['todoId'] as String : v['task'];
      if (receipt && v['task'] != null && v['task'] != id)
        throw StateError(_sourceChanged);
      final chosen = tasks[id];
      if (chosen == null || id == null) throw StateError('请选择仍在本机的待办。');
      final current = await _taskRows(tx, id: id);
      if (current.length != 1 ||
          chosen.keys.any((k) => current.single[k] != chosen[k]))
        throw StateError(_sourceChanged);
      final done = chosen['status'] == 'completed';
      final listId = chosen['list_id'] as String;
      final data = <String, dynamic>{
        'todoId': id,
        'listId': listId,
        'status': chosen['status'],
        'version': chosen['last_modified_date_time'] ?? chosen['synced_at_ms'],
        if (target != null) 'targetId': target.recordId,
      };
      if (select)
        return WorkResult(
            recordId: id,
            kind: done ? 'insight' : 'first',
            text: _taskInfo(chosen),
            next: done ? '' : chosen['title'] as String,
            data: data);
      final String record;
      final markDone = check && done && v['mode'] == 'done';
      if (receipt) {
        final step = await tx.rawQuery('''
          SELECT s.step_id FROM goal_action_steps s
          JOIN goal_problem_nodes n ON n.node_id=s.source_node_id AND s.goal_id=n.goal_id
          JOIN goal_sync_links l ON l.local_step_id=s.step_id AND l.goal_id=s.goal_id
          WHERE s.goal_id=? AND s.source_node_id=? AND s.write_back_to_todo=1
            AND s.remote_task_id=? AND l.todo_task_id=s.remote_task_id AND l.todo_list_id=?
        ''', [port.root, target!.recordId, id, listId]);
        if (step.length != 1) throw StateError(_sourceChanged);
        record = step.single['step_id'] as String;
        data['stepId'] = record;
      } else if (port.tree) {
        record = await TodoGoalDao(database: () async => order.db)
            .bindPrerequisiteTask(tx,
                goalId: port.root,
                nodeId: target!.recordId,
                action: target.next,
                taskId: id,
                listId: listId);
        data['stepId'] = record;
      } else {
        final aid = target!.data['actionId'] as String;
        record = await XiangjiDao(database: order.db).linkExperimentTask(tx,
            rootGoalId: port.root,
            actionId: aid,
            title: target.next,
            taskId: id,
            listId: listId,
            checkOnly: check,
            markDone: markDone);
        data['actionId'] = aid;
      }
      return WorkResult(
          recordId: record,
          data: data,
          text: [
            if (receipt)
              '已核对本地关联 · ${target.next}'
            else if (!check)
              '本地已关联 · ${target.next}',
            _taskInfo(chosen),
            if (markDone) '检验行动已完成，仍需核对现实结果。',
          ].join('\n'));
    }),
  );
}
