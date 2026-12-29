import 'package:sqflite/sqflite.dart';

import '../data/db.dart';
import '../evidence_growth/evidence_growth_dao.dart';
import '../evidence_growth/evidence_growth_journey_models.dart';
import '../external_data/todo_goal_dao.dart';
import '../xiangji_future_strategist/xiangji_database.dart';
import '../xiangji_future_strategist/xiangji_models.dart';
import '../xiangji_goal_mentor/xiangji_dao.dart';
import '../xiangji_goal_mentor/xiangji_models.dart';
import '../zhixing_tree/zhixing_dao.dart';
import '../zhixing_tree/zhixing_models.dart';
import 'journey_store.dart';

/// Project only the goal and the actionable fields chosen for import. Never
/// send unselected journals, tests, task bodies or the whole DAO row to the UI.
class JourneySources {
  JourneySources({Future<Database> Function()? database})
      : database = database ?? AppDatabase.instance,
        _usesHost = database == null;
  final bool _usesHost;
  late final _growth = EvidenceGrowthDao(database: database);
  late final _mentor = database()
      .then((db) => XiangjiGoalMentorDao(database: _usesHost ? null : db));
  late final _strategist =
      database().then((db) => XiangjiDao(database: _usesHost ? null : db));

  final Future<Database> Function() database;

  static Document mentorRow(XiangjiGoal g, XiangjiDailyStep? step) {
    final active = step != null &&
        g.state == XiangjiGoalState.active &&
        step.goalId == g.id &&
        step.goalVersionId == g.versionId &&
        ['ready', 'in_progress'].contains(step.status);
    return {
      'key': 'mentor-${g.id}',
      'title': g.originalText,
      'standard': g.successDefinition,
      'why': g.whyText,
      'version': g.versionId,
      'status': g.state.label,
      'retired': g.state == XiangjiGoalState.archived ||
          g.state == XiangjiGoalState.completed,
      if (active) ...{
        'stepId': step.id,
        'stepVersion': step.goalVersionId,
        'action': step.actionText,
        'first': step.smallerVariant,
        'proof': step.evidenceRule,
      },
    };
  }

  static Document growthRow(GrowthJourney g) {
    final change = growthMap(g.data['next_change']);
    final next = (change['next_action'] ?? '').toString().trim();
    final strategy = (g.plan['strategy'] ?? '').toString().trim();
    // A strategy and a proposed next experiment are separate objects.
    // Invalidate an old experiment when the plan has advanced.
    final usable = g.confirmed &&
        g.status == 'ACTIVE' &&
        g.node == 'ACTION' &&
        !['EXIT', 'RECOVER', 'NO_ACTION_YET'].contains(change['target']) &&
        g.data['previous_plan_version'] != null &&
        growthInt(g.data['previous_plan_version']) ==
            growthInt(g.plan['version']) &&
        next.isNotEmpty &&
        next != strategy;
    return {
      'key': 'growth-${g.id}',
      'title': g.title,
      'standard': g.contract['criterion'] ?? '',
      'why': g.contract['goal'] ?? '',
      'version': g.version,
      'status': g.statusLabel,
      'lifecycle': g.profile.lifecycle,
      'retired': g.terminal,
      if (strategy.isNotEmpty) 'strategy': strategy,
      if (usable) ...{
        'stepId': '${g.id}-${g.cycle}',
        'stepVersion': g.plan['version'],
        'action': next,
      }
    };
  }

  Future<List<Document>> list(String kind, {String? origin}) async {
    final prefix = '$kind-';
    if (origin != null &&
        (!origin.startsWith(prefix) || origin.length == prefix.length)) {
      throw ArgumentError('Invalid source');
    }
    final id = origin?.substring(prefix.length);
    final db = await database();
    switch (kind) {
      case 'mentor':
        final dao = await _mentor;
        final goals = id == null
            ? await dao.allGoals()
            : <XiangjiGoal?>[await dao.goalById(int.parse(id))];
        return [
          for (final g in goals.whereType<XiangjiGoal>())
            if (id != null ||
                ![XiangjiGoalState.archived, XiangjiGoalState.completed]
                    .contains(g.state))
              mentorRow(g, await dao.currentStep(g.id)),
        ];
      case 'growth':
        final store = _growth.journeys;
        final goals = id == null
            ? await store.list()
            : <GrowthJourney?>[await store.find(id)];
        return [
          for (final g in goals.whereType<GrowthJourney>())
            if (!g.profile.sensitive && (id != null || !g.terminal))
              growthRow(g)
        ];
      case 'todo':
      case 'task':
        await TodoGoalDao(database: database).ensureTables(db);
        if (kind == 'task') return _tasks(db, id);
        return _todoGoals(db, id);
      case 'strategist':
        return _campaigns(await _strategist, id);
      case 'tree':
        await ZxDao().ensureTables(db: db);
        final goals = await db.query('zhixing_goals',
            where: id == null ? "status='active'" : 'id=?',
            whereArgs: id == null ? null : [int.parse(id)],
            orderBy: 'updated_at_ms DESC');
        return [
          for (final g in goals.map(ZxGoal.fromMap))
            if (id != null ? '${g.id}' == id : g.status == 'active')
              {
                'key': 'tree-${g.id}',
                'title': g.title,
                'standard': '',
                'why': g.valueDirection,
                'status': g.status == 'active' ? '进行中' : '已停用',
                'retired': g.status != 'active',
                'version': g.updatedAtMs,
              }
        ];
      default:
        throw ArgumentError('Unknown goal source');
    }
  }

  Future<List<Document>> _campaigns(XiangjiDao dao, String? id) async {
    final campaigns = id == null
        ? await dao.campaigns()
        : <XiangjiCampaignRecord?>[await dao.campaign(id)];
    final actions = await dao.actions(campaignId: id ?? '', currentOnly: true);
    final active = <String, XiangjiActionRecord>{};
    for (final a in actions) {
      if (a.state == XiangjiActionState.ready ||
          a.state == XiangjiActionState.inProgress) {
        active.putIfAbsent(a.campaignId, () => a);
      }
    }
    final rows = <Document>[];
    for (final c in campaigns.whereType<XiangjiCampaignRecord>()) {
      final retired = [
        XiangjiCampaignState.won,
        XiangjiCampaignState.lost,
        XiangjiCampaignState.closed,
        XiangjiCampaignState.retreat
      ].contains(c.state);
      if (retired && id == null) continue;
      final a = !retired && c.state != XiangjiCampaignState.hold
          ? active[c.id]
          : null;
      rows.add({
        'key': 'strategist-${c.id}',
        'title': c.title,
        'version': c.updatedAtMs,
        'standard': c.victoryCriteria,
        'why': c.strategicValue,
        'strategy': c.grandStrategy,
        'retired': retired,
        'status': c.state.label,
        if (a != null) ...{
          'stepId': a.id,
          'stepVersion': a.updatedAtMs,
          'action': a.title,
        },
      });
    }
    return rows;
  }

  // Read local, already-synced IDs only. A completed task is a receipt, never
  // proof of a real-world outcome. Direct refresh includes completed tasks.
  Future<List<Document>> _tasks(Database db, String? id) async {
    final tasks = await db.query('ms_todo_tasks',
        columns: [
          'task_id',
          'title',
          'last_modified_date_time',
          'status',
          'due_date_time',
          'is_reminder_on'
        ],
        where: 'COALESCE(local_deleted,0)=0 AND ' +
            (id == null ? "status != 'completed'" : 'task_id=?'),
        whereArgs: id == null ? null : [id],
        orderBy: 'is_my_day DESC,last_modified_date_time DESC',
        limit: 200);
    return [
      for (final t in tasks)
        {
          'key': 'task-${t['task_id']}',
          'title': t['title'],
          'why': '',
          'standard': '',
          'version': t['last_modified_date_time'] ?? '',
          'status': t['status'] == 'completed' ? '待办已勾选' : '待办未勾选',
          'receipt': t['status'] == 'completed',
          'scheduled': t['is_reminder_on'] == 1,
          'due': t['due_date_time'] ?? '',
          if (t['status'] != 'completed') ...{
            'stepId': t['task_id'],
            'action': t['title'],
          },
        }
    ];
  }

  // One query and one snapshot for both the profile and its first open step.
  // Blocked or failed steps must not silently become today's proposed action.
  Future<List<Document>> _todoGoals(DatabaseExecutor db, String? id) async {
    final rows = await db.rawQuery('''
      SELECT g.goal_id,g.goal_title,g.result_goal,g.value_goal,g.source_task_id,
        g.updated_at_ms,g.status,s.step_id,s.title,s.updated_at_ms AS step_version,
        s.minimum_standard,s.simplified_standard,s.completion_question,s.planned_date,
        s.planned_time,s.remote_task_id
      FROM goal_profiles g
      LEFT JOIN goal_action_steps s ON s.step_id=(
        SELECT x.step_id FROM goal_action_steps x WHERE x.goal_id=g.goal_id
          AND x.status IN ('not_started','in_progress','ready','planned')
        ORDER BY CASE x.status WHEN 'in_progress' THEN 0 ELSE 1 END,
          x.step_level,x.sort_order,x.created_at_ms,x.step_id LIMIT 1)
      WHERE ${id == null ? "g.status='active'" : "g.goal_id=? AND g.status!='deleted'"}
      ORDER BY g.updated_at_ms DESC LIMIT 200
    ''', id == null ? null : [id]);
    return [
      for (final r in rows)
        {
          'key': 'todo-${r['goal_id']}',
          'title': r['goal_title'],
          'standard': r['result_goal'] ?? '',
          'why': r['value_goal'] ?? '',
          'version': r['updated_at_ms'],
          'status': r['status'] == 'active' ? '进行中' : '已停用',
          'retired': r['status'] != 'active',
          if ('${r['source_task_id'] ?? ''}'.isNotEmpty)
            'relatedTask': 'task-${r['source_task_id']}',
          if (r['step_id'] != null && r['status'] == 'active') ...{
            'stepId': r['step_id'],
            'stepVersion': r['step_version'],
            'action': r['title'],
            'first': r['simplified_standard'] ?? '',
            'proof': '${r['completion_question'] ?? ''}'.isNotEmpty
                ? r['completion_question']
                : r['minimum_standard'] ?? '',
            'due': [r['planned_date'], r['planned_time']]
                .whereType<String>()
                .join(' ')
                .trim(),
            if ('${r['remote_task_id'] ?? ''}'.isNotEmpty)
              'actionTask': 'task-${r['remote_task_id']}',
          }
        }
    ];
  }

  /// The caller shows a preview first. Guard the exact native goal version and
  /// step in the same transaction as the evidence write. Retries use the same
  /// local event ID and never apply to a replacement step.
  Future<Document> writeFeedback(Document m) async {
    final key = m['origin'] as String;
    final split = key.indexOf('-');
    if (split < 1 || split == key.length - 1) throw ArgumentError('origin');
    final kind = key.substring(0, split), id = key.substring(split + 1);
    final note = (m['note'] as String).trim();
    final event = m['eventId'] as String;
    final result = tryParseXiangjiCheckinResult(m['result']);
    if (m['confirmed'] != true ||
        note.length < 2 ||
        note.length > 1500 ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(event) ||
        result == null ||
        result == XiangjiCheckinResult.noLongerRelevant) {
      throw ArgumentError('Incomplete source feedback');
    }
    final db = await database();
    final operation = 'zhixing-$event';
    const changed = {'state': 'stale'};
    if (kind == 'mentor') {
      final dao = await _mentor;
      final goal = await dao.goalById(int.parse(id));
      final step = await dao.currentStep(int.parse(id));
      if (goal == null ||
          step == null ||
          goal.versionId != m['version'] ||
          step.goalVersionId != m['stepVersion'] ||
          step.id != m['stepId'] ||
          step.actionText != m['action']) return changed;
      try {
        final receipt = await dao.addCheckinAndEvidenceDraft(
          goal: goal,
          step: step,
          resultType: result.value,
          userText: note,
          evidenceType: result.defaultEvidenceType.value,
          evidenceSummary: note,
          confirmedSourceEvent: operation,
        );
        return {'state': 'recorded', 'receipt': 'mentor-$receipt'};
      } on StateError catch (e) {
        if (e.message == 'CHECKIN_STALE') return changed;
        rethrow;
      }
    }
    if (kind != 'todo') throw ArgumentError('Read-only source');
    final dao = TodoGoalDao(database: database);
    await dao.ensureTables(db);
    return db.transaction<Document>((tx) async {
      final existing = await tx.query('goal_reflections',
          where: 'reflection_id=?', whereArgs: [operation]);
      final receipt = {'state': 'recorded', 'receipt': operation};
      if (existing.isNotEmpty) {
        final r = existing.single;
        return r['goal_id'] == id &&
                r['step_id'] == m['stepId'] &&
                r['feedback_content'] == note &&
                r['what_done'] == result.label
            ? receipt
            : changed;
      }
      final rows = await _todoGoals(tx, id);
      if (rows.length != 1 ||
          rows.single['stepId'] == null ||
          ['version', 'stepId', 'stepVersion', 'action']
              .any((k) => rows.single[k] != m[k])) return changed;
      // Local reflection only. In particular, never check off the actual task,
      // send data to Microsoft, or claim a verified external result.
      await tx.insert('goal_reflections', {
        'reflection_id': operation,
        'goal_id': id,
        'step_id': m['stepId'],
        'reflection_date': dao.todayDate(),
        'what_done': result.label,
        'feedback_source': '知行',
        'feedback_content': note,
        'process_experience': note,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      });
      return receipt;
    });
  }
}
