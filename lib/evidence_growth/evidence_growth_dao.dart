import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:sqflite_common/sqlite_api.dart';

import 'evidence_growth_knowledge.dart';
import 'evidence_growth_models.dart';
import 'evidence_growth_journey_store.dart';
import 'evidence_growth_knowledge_runtime.dart';
import 'evidence_growth_cycle.dart';
import 'evidence_growth_operator_registry.dart';
import 'evidence_growth_reminder_plan.dart';
import 'evidence_growth_workflows.dart';
import 'evidence_growth_decision_engine.dart';
import 'evidence_growth_router.dart';

class EvidenceGrowthDao {
  EvidenceGrowthDao({required Future<Database> Function() database})
      : _databaseProvider = database;
  final Future<Database> Function() _databaseProvider;
  EvidenceGrowthJourneyStore get journeys => EvidenceGrowthJourneyStore(this);
  Future<void>? _ready;
  Future<Database> _database() => _databaseProvider();
  Future<Database> knowledgeDatabase() => _databaseProvider();
  Future<void> ensureTables() async {
    final operation = _ready ??= _createTables();
    try {
      await operation;
    } catch (_) {
      // Do not permanently cache a transient host-migration/SQLite failure.
      if (identical(_ready, operation)) _ready = null;
      rethrow;
    }
  }

  Future<void> _createTables() async {
    final db = await _database();
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_trials (
      trial_id TEXT PRIMARY KEY, status TEXT NOT NULL, raw_input TEXT,
      facts_json TEXT NOT NULL DEFAULT '[]', primary_module TEXT NOT NULL,
      secondary_modules_json TEXT NOT NULL DEFAULT '[]', node_ids_json TEXT NOT NULL DEFAULT '[]',
      evidence_level TEXT, ai_inference TEXT, operator TEXT, action_instruction TEXT,
      completion_definition TEXT, prediction TEXT, probability REAL, review_at_ms INTEGER,
      risk_gate TEXT, stretch_level TEXT, reversible INTEGER NOT NULL DEFAULT 1,
      next_round_preserved INTEGER NOT NULL DEFAULT 1, did_action INTEGER,
      actual_outcome TEXT, unexpected TEXT, failure_class TEXT, learning TEXT,
      rule_update TEXT, decision TEXT, next_action TEXT, kb_version TEXT NOT NULL,
      prompt_version TEXT NOT NULL, created_at_ms INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL
    )''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_eg_trials_status ON evidence_growth_trials(status, updated_at_ms DESC)');
    await db
        .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_trial_evidence (
      id INTEGER PRIMARY KEY AUTOINCREMENT, trial_id TEXT NOT NULL, node_id TEXT NOT NULL,
      node_version INTEGER NOT NULL, source_class TEXT NOT NULL, evidence_level TEXT NOT NULL,
      rank_no INTEGER NOT NULL, applicability_reason TEXT, source_locator_json TEXT NOT NULL,
      UNIQUE(trial_id, node_id))''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_predictions (
      trial_id TEXT PRIMARY KEY, statement TEXT NOT NULL, probability REAL NOT NULL,
      window_end_ms INTEGER NOT NULL, created_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_results (
      trial_id TEXT PRIMARY KEY, did_action INTEGER NOT NULL, actual_outcome TEXT NOT NULL,
      unexpected TEXT, captured_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_reviews (
      trial_id TEXT PRIMARY KEY, prediction_original TEXT NOT NULL, prediction_error TEXT,
      failure_class TEXT, learning TEXT, rule_update TEXT, recommendation TEXT,
      next_change_one_variable TEXT, created_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_decisions (
      trial_id TEXT PRIMARY KEY, decision TEXT NOT NULL, reason TEXT, next_action TEXT,
      next_trial_id TEXT, created_at_ms INTEGER NOT NULL)''');
    await db.execute(
        '''CREATE TABLE IF NOT EXISTS evidence_growth_personal_node_stats (
      node_id TEXT PRIMARY KEY, used_count INTEGER NOT NULL DEFAULT 0,
      completed_count INTEGER NOT NULL DEFAULT 0, positive_outcome_count INTEGER NOT NULL DEFAULT 0,
      strategy_change_count INTEGER NOT NULL DEFAULT 0, last_used_ms INTEGER NOT NULL DEFAULT 0,
      fit_score REAL NOT NULL DEFAULT 0.5)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_router_logs (
      request_id TEXT PRIMARY KEY, raw_input_hash TEXT, candidates_json TEXT NOT NULL,
      selected_json TEXT NOT NULL, required_checks_json TEXT NOT NULL, status TEXT NOT NULL,
      kb_version TEXT NOT NULL, created_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_prompt_runs (
      request_id TEXT PRIMARY KEY, purpose TEXT NOT NULL, prompt_version TEXT NOT NULL,
      provider TEXT, model TEXT, valid_structure INTEGER NOT NULL, error_code TEXT,
      latency_ms INTEGER, created_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_ai_cache (
      cache_key TEXT PRIMARY KEY, purpose TEXT NOT NULL, body_json TEXT NOT NULL, created_at_ms INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_settings (
      setting_key TEXT PRIMARY KEY, setting_value TEXT NOT NULL)''');
    await db.transaction((txn) async {
      final columns =
          (await txn.rawQuery('PRAGMA table_info(evidence_growth_trials)'))
              .map((r) => r['name'])
              .toSet();
      const additions = <String, String>{
        'context_tags_json': "TEXT NOT NULL DEFAULT '[]'",
        'goal_state': "TEXT NOT NULL DEFAULT ''",
        'current_state': "TEXT NOT NULL DEFAULT ''",
        'top_gap': "TEXT NOT NULL DEFAULT ''",
        'operator_inputs_json': "TEXT NOT NULL DEFAULT '{}'",
        'commitment_level': "TEXT NOT NULL DEFAULT ''",
        'worst_case': "TEXT NOT NULL DEFAULT ''",
        'risk_checks_json': "TEXT NOT NULL DEFAULT '{}'",
        'result_status': "TEXT NOT NULL DEFAULT ''",
        'stable_context': "TEXT NOT NULL DEFAULT ''",
        'shame_signal': 'INTEGER NOT NULL DEFAULT 0',
        'image_exposure_signal': 'INTEGER NOT NULL DEFAULT 0',
        'started_at_ms': 'INTEGER NOT NULL DEFAULT 0',
        'result_at_ms': 'INTEGER NOT NULL DEFAULT 0',
        'next_review_at_ms': 'INTEGER NOT NULL DEFAULT 0',
        'next_trial_id': "TEXT NOT NULL DEFAULT ''",
        'decision_reason': "TEXT NOT NULL DEFAULT ''",
      };
      for (final entry in additions.entries) {
        if (!columns.contains(entry.key)) {
          await txn.execute(
              'ALTER TABLE evidence_growth_trials ADD COLUMN ${entry.key} ${entry.value}');
        }
      }
      final evidenceColumns = (await txn
              .rawQuery('PRAGMA table_info(evidence_growth_trial_evidence)'))
          .map((r) => r['name'])
          .toSet();
      if (!evidenceColumns.contains('snapshot_json')) {
        await txn.execute(
            "ALTER TABLE evidence_growth_trial_evidence ADD COLUMN snapshot_json TEXT NOT NULL DEFAULT '{}'");
      }
      await txn.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_events (
        event_id INTEGER PRIMARY KEY AUTOINCREMENT, trial_id TEXT NOT NULL,
        event_type TEXT NOT NULL, payload_json TEXT NOT NULL, created_at_ms INTEGER NOT NULL)''');
      await txn
          .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_learned_nodes (
        node_id TEXT PRIMARY KEY, learned_at_ms INTEGER NOT NULL)''');
      await txn.execute('''CREATE TABLE IF NOT EXISTS evidence_growth_feedback (
        feedback_id INTEGER PRIMARY KEY AUTOINCREMENT, trial_id TEXT NOT NULL,
        node_id TEXT NOT NULL, category TEXT NOT NULL, detail TEXT NOT NULL,
        kb_version TEXT NOT NULL, created_at_ms INTEGER NOT NULL, synced INTEGER NOT NULL DEFAULT 0)''');
      await txn
          .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_api_receipts (
        request_key TEXT PRIMARY KEY, fingerprint TEXT NOT NULL, response TEXT NOT NULL)''');
      await txn
          .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_sync_state (
        trial_id TEXT PRIMARY KEY, remote_digest TEXT NOT NULL, local_digest TEXT NOT NULL)''');
      await txn
          .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_sync_archives (
        archive_id INTEGER PRIMARY KEY AUTOINCREMENT, trial_id TEXT NOT NULL,
        local_bundle TEXT NOT NULL, remote_bundle TEXT NOT NULL, choice TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL)''');
      await txn
          .execute('''CREATE TABLE IF NOT EXISTS evidence_growth_reminders (
        reminder_id INTEGER PRIMARY KEY AUTOINCREMENT, event_key TEXT NOT NULL UNIQUE,
        trial_id TEXT NOT NULL, kind TEXT NOT NULL, scheduled_at_ms INTEGER NOT NULL,
        window_key TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL,
        source_ids_json TEXT NOT NULL, state TEXT NOT NULL DEFAULT 'pending',
        delivered_at_ms INTEGER NOT NULL DEFAULT 0, last_error TEXT NOT NULL DEFAULT '',
        UNIQUE(trial_id, window_key))''');
      await txn.execute(
          'CREATE INDEX IF NOT EXISTS idx_eg_reminders_due ON evidence_growth_reminders(state, scheduled_at_ms)');
      await txn.execute('''CREATE TRIGGER IF NOT EXISTS eg_prediction_immutable
        BEFORE UPDATE ON evidence_growth_predictions BEGIN
        SELECT RAISE(ABORT, 'Original prediction is immutable'); END''');
      await txn
          .execute('''CREATE TRIGGER IF NOT EXISTS eg_trial_prediction_immutable
        BEFORE UPDATE ON evidence_growth_trials
        WHEN NEW.prediction != OLD.prediction OR NEW.probability != OLD.probability
        BEGIN SELECT RAISE(ABORT, 'Original prediction is immutable'); END''');
      final reminderMigration = await txn.query('evidence_growth_settings',
          where: 'setting_key = ?', whereArgs: ['reminder_schema']);
      if (reminderMigration.isEmpty ||
          reminderMigration.first['setting_value'] != '2') {
        final delay = await txn.query('evidence_growth_settings',
            where: 'setting_key = ?', whereArgs: ['missing_result_hours']);
        await txn.insert(
            'evidence_growth_settings',
            {
              'setting_key': 'missing_repeat_hours',
              'setting_value':
                  delay.isEmpty ? '24' : delay.first['setting_value']
            },
            conflictAlgorithm: ConflictAlgorithm.ignore);
        for (final row in await txn.query('evidence_growth_trials')) {
          await _updateReminders(txn, RealityTrial.fromRow(row));
        }
        await txn.insert('evidence_growth_settings',
            {'setting_key': 'reminder_schema', 'setting_value': '2'},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await txn.insert('evidence_growth_settings',
          {'setting_key': 'schema_version', 'setting_value': '4'},
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await EvidenceGrowthJourneyStore.install(db);
  }

  Future<RealityTrial> createTrial(EvidenceRouteResult route,
      {required String prediction,
      required double probability,
      required DateTime reviewAt,
      bool riskConfirmed = false,
      String goalState = '',
      String currentState = '',
      String topGap = '',
      Map<String, String> operatorInputs = const {},
      String commitmentLevel = '',
      String stretchLevel = 'STRETCH',
      String worstCase = '',
      String stableContext = '',
      String previousTrialId = '',
      String requestKey = ''}) async {
    if (!route.canAct ||
        route.evidenceLevel == 'E0' ||
        !riskConfirmed ||
        !route.reversible ||
        !route.nextRoundPreserved ||
        stretchLevel == 'PANIC') {
      throw StateError('行动前必须通过证据、前提、Panic、可逆性和下一轮资格检查。');
    }
    if (prediction.trim().isEmpty ||
        !probability.isFinite ||
        probability < 0 ||
        probability > 1) {
      throw ArgumentError('请填写有效预测和 0–100% 概率。');
    }
    final spec = EvidenceGrowthOperatorRegistry.byId(route.operator);
    EvidenceGrowthWorkflows.validate(route.operator, operatorInputs,
        commitment: commitmentLevel);
    final advanced =
        const {'PREMORTEM', 'SYSTEM_SCAN'}.contains(route.operator);
    final limit = operatorInputs['cost_limit'];
    if (limit != null &&
        (double.tryParse(limit) == null ||
            !double.parse(limit).isFinite ||
            double.parse(limit) <= 0)) {
      throw ArgumentError('行动前预算必须为正数，且需要说明单位');
    }
    final instruction = advanced || route.operator == 'COMMITMENT_LADDER'
        ? EvidenceGrowthWorkflows.action(route.operator, operatorInputs,
            commitment: commitmentLevel)
        : route.actionInstruction;
    if (EvidenceGrowthRouter.protected(
        const EvidenceGrowthRouter().route(instruction)))
      throw ArgumentError('方案动作触发风险条件，请先缩小或调整');
    if (spec.needsCommitment && commitmentLevel.isEmpty)
      throw ArgumentError('请选择最低有效承诺等级。');
    if (route.selectedNodes.isEmpty ||
        (!route.selectedNodes.first.isTal &&
            route.riskChecks['SELECTION'] != 'USER_KNOWLEDGE_SELECTION') ||
        !route.selectedNodes.any((n) => n.operators.contains(route.operator))) {
      throw StateError('行动缺少已路由的知识依据。');
    }
    await ensureTables();
    final db = await _database();
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = requestKey.isEmpty
        ? 'eg_${now}_${DateTime.now().microsecond}'
        : 'eg_request_${sha256.convert(utf8.encode(requestKey))}';
    if (requestKey.isNotEmpty) {
      final existing = await byId(id);
      if (existing != null) {
        if (existing.prediction != prediction.trim() ||
            existing.probability != probability ||
            existing.reviewAtMs != reviewAt.millisecondsSinceEpoch ||
            existing.operator != route.operator) {
          throw StateError('创建请求与已保存的试验冲突。');
        }
        return existing;
      }
    }
    if (route.riskChecks['SELECTION'] == 'USER_KNOWLEDGE_SELECTION') {
      final owner = await journeys.find(operatorInputs['journey_id'] ?? '');
      final chosen = owner == null
          ? <String>{}
          : EvidenceGrowthKnowledgeRuntime.selectedNodes(owner)
              .map((n) => n.id)
              .toSet();
      if (chosen.isEmpty ||
          route.selectedNodes.any((n) => !chosen.contains(n.id)))
        throw StateError('行动依据与用户确认的知识选择不一致，请重新准备。');
    }
    final keepRaw =
        await getSetting('keep_raw_input', fallback: 'true') == 'true';
    final parent = previousTrialId.isEmpty ? null : await byId(previousTrialId);
    if (previousTrialId.isNotEmpty &&
        (parent == null ||
            !parent.isClosed ||
            !const {'ACT', 'ADJUST'}.contains(parent.decision))) {
      throw StateError('只有完成继续或调整决定的上一轮才能承接；已退出路线需另立目标。');
    }
    final cycle = route.cyclePlan.isEmpty
        ? <String, String>{}
        : {
            ...route.cyclePlan,
            'expected_signal': prediction.trim(),
            if ((route.cyclePlan['why_action'] ?? '').isEmpty)
              'why_action': route.inference
          };
    final confirmedGoal =
        goalState.isEmpty ? (cycle['goal'] ?? route.goalState) : goalState;
    final confirmedCurrent = currentState.isEmpty
        ? (cycle['current'] ?? route.currentState)
        : currentState;
    final confirmedGap =
        topGap.isEmpty ? (cycle['gap'] ?? route.topGap) : topGap;
    if (cycle.isNotEmpty) {
      cycle.addAll({
        'goal': confirmedGoal,
        'current': confirmedCurrent,
        'gap': confirmedGap
      });
      EvidenceGrowthCycle.checked(cycle);
    }
    final changedHypothesis = parent != null &&
        cycle.isNotEmpty &&
        cycle['belief'] != EvidenceGrowthCycle.plan(parent)['belief'];
    final facts = keepRaw
        ? route.facts
        : route.facts.where((fact) => !fact.startsWith('用户原话：')).toList();
    final trial = RealityTrial(
      id: id,
      status: 'READY',
      rawInput: keepRaw ? route.rawInput : '',
      facts: facts,
      primaryModule: route.primaryModule,
      secondaryModules: route.secondaryModules,
      nodeIds: route.selectedNodes.map((e) => e.id).toList(),
      evidenceLevel: route.evidenceLevel,
      inference: route.inference,
      operator: route.operator,
      actionInstruction: instruction,
      completionDefinition: route.completionDefinition,
      prediction: prediction.trim(),
      probability: probability.clamp(0, 1).toDouble(),
      reviewAtMs: reviewAt.millisecondsSinceEpoch,
      riskGate: route.riskGate,
      stretchLevel: route.operator == 'RECOVER' ? 'RECOVERY' : stretchLevel,
      reversible: route.reversible,
      nextRoundPreserved: route.nextRoundPreserved,
      createdAtMs: now,
      updatedAtMs: now,
      kbVersion: EvidenceGrowthKnowledge.kbVersion,
      promptVersion: EvidenceGrowthKnowledge.promptVersion,
      contextTags: route.contextTags,
      goalState: confirmedGoal,
      currentState: confirmedCurrent,
      topGap: confirmedGap,
      operatorInputs: {
        if (parent?.operatorInputs['journey_id'] != null)
          'journey_id': parent!.operatorInputs['journey_id']!,
        ...operatorInputs,
        'hypothesis_id': changedHypothesis
            ? id
            : parent?.operatorInputs['hypothesis_id'] ?? parent?.id ?? id,
        'cycle_root': parent?.operatorInputs['cycle_root'] ?? parent?.id ?? id,
        'cycle_parent': parent?.id ?? '',
        'cycle_round':
            '${parent == null ? 1 : EvidenceGrowthCycle.round(parent) + 1}',
        if (cycle.isNotEmpty) 'cycle_plan_json': jsonEncode(cycle),
        if (parent?.operatorInputs.containsKey('cost_limit') == true)
          'cost_limit': parent!.operatorInputs['cost_limit']!
      },
      commitmentLevel:
          EvidenceGrowthWorkflows.normalizeCommitment(commitmentLevel),
      worstCase: worstCase,
      stableContext: stableContext,
      riskChecks: {
        ...route.riskChecks,
        'USER_PREFLIGHT': 'CONFIRMED',
        'REVERSIBLE': 'YES',
        'NEXT_ROUND_PRESERVED': 'YES',
        'STRETCH_ZONE': stretchLevel
      },
    );
    await db.transaction((txn) async {
      await txn.insert('evidence_growth_trials', trial.toRow());
      await txn.insert('evidence_growth_predictions', {
        'trial_id': id,
        'statement': trial.prediction,
        'probability': trial.probability,
        'window_end_ms': trial.reviewAtMs,
        'created_at_ms': now,
      });
      for (var i = 0; i < route.selectedNodes.length; i++) {
        final node = route.selectedNodes[i];
        await txn.insert('evidence_growth_learned_nodes',
            {'node_id': node.id, 'learned_at_ms': now},
            conflictAlgorithm: ConflictAlgorithm.ignore);
        var reason = '';
        for (final item in route.candidates) {
          if (item.node.id == node.id) reason = item.reason;
        }
        await txn.insert('evidence_growth_trial_evidence', {
          'trial_id': id,
          'node_id': node.id,
          'node_version': node.version,
          'source_class': node.sourceClass,
          'evidence_level': route.evidenceLevel,
          'rank_no': i + 1,
          'applicability_reason': reason,
          'source_locator_json': jsonEncode(node.locator.toJson()),
          'snapshot_json': jsonEncode(node.toJson()),
        });
      }
      await txn.insert('evidence_growth_router_logs', {
        'request_id': id,
        'raw_input_hash': _smallHash(route.rawInput),
        'candidates_json': jsonEncode(route.candidates
            .map((e) =>
                {'node_id': e.node.id, 'score': e.score, 'reason': e.reason})
            .toList()),
        'selected_json':
            jsonEncode(route.selectedNodes.map((e) => e.id).toList()),
        'required_checks_json': jsonEncode(route.requiredChecks),
        'status': route.status,
        'kb_version': EvidenceGrowthKnowledge.kbVersion,
        'created_at_ms': now,
      });
      await _event(txn, id, 'CREATED', {'risk_checks': trial.riskChecks}, now);
      await _updateReminders(txn, trial);
      if (previousTrialId.isNotEmpty) {
        final parent = await _current(txn, previousTrialId);
        if (!parent.isClosed ||
            !const {'ACT', 'ADJUST'}.contains(parent.decision) ||
            parent.nextTrialId.isNotEmpty) throw StateError('上一轮尚未决策或已连接下一轮。');
        await txn.update('evidence_growth_trials', {'next_trial_id': id},
            where: 'trial_id = ?', whereArgs: [previousTrialId]);
        await txn.update('evidence_growth_decisions', {'next_trial_id': id},
            where: 'trial_id = ?', whereArgs: [previousTrialId]);
        await _event(txn, previousTrialId, 'NEXT_TRIAL_LINKED',
            {'next_trial_id': id}, now);
      }
    });
    return (await byId(trial.id))!;
  }

  Future<RealityTrial> startTrial(RealityTrial trial) async {
    await ensureTables();
    final db = await _database();
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final current = await _current(txn, trial.id);
      if (current.status == 'IN_PROGRESS') return current;
      if (current.status != 'READY') throw StateError('只有待开始试验可以启动。');
      final updated = current.copyWith(
          status: 'IN_PROGRESS', startedAtMs: now, updatedAtMs: now);
      await txn.update('evidence_growth_trials', updated.toRow(),
          where: 'trial_id = ?', whereArgs: [trial.id]);
      for (final node in current.nodeIds) {
        await _refreshNodeStats(txn, node, now);
      }
      await _event(txn, trial.id, 'STARTED', {}, now);
      await _updateReminders(txn, updated);
      return updated;
    });
  }

  Future<RealityTrial> rescheduleStart(
      RealityTrial trial, DateTime startAt) async {
    await ensureTables();
    final now = DateTime.now().millisecondsSinceEpoch;
    return (await _database()).transaction((txn) async {
      final current = await _current(txn, trial.id);
      if (current.status != 'READY') throw StateError('只有尚未开始的试验可以延后。');
      if (startAt.millisecondsSinceEpoch <= now ||
          startAt.millisecondsSinceEpoch >= current.reviewAtMs) {
        throw ArgumentError('开始时间须在未来且早于原观察窗口；窗口已过请记录未做并创建下一轮。');
      }
      final updated = current.copyWith(operatorInputs: {
        ...current.operatorInputs,
        'scheduled_start_ms': '${startAt.millisecondsSinceEpoch}'
      }, updatedAtMs: now);
      await txn.update('evidence_growth_trials', updated.toRow(),
          where: 'trial_id = ?', whereArgs: [trial.id]);
      await _event(txn, trial.id, 'START_RESCHEDULED',
          {'scheduled_start_ms': startAt.millisecondsSinceEpoch}, now);
      await _updateReminders(txn, updated);
      return updated;
    });
  }

  Future<RealityTrial> captureResult(RealityTrial trial,
      {required bool didAction,
      required String actualOutcome,
      required String unexpected,
      String resultStatus = '',
      Map<String, String> resultMeasurements = const {},
      bool shameSignal = false,
      bool imageExposureSignal = false}) async {
    await ensureTables();
    final db = await _database();
    final now = DateTime.now().millisecondsSinceEpoch;
    final result =
        resultStatus.isEmpty ? (didAction ? 'DONE' : 'NOT_DONE') : resultStatus;
    if (!const {'DONE', 'PARTIAL', 'NOT_DONE', 'ABORTED', 'OBSERVING'}
            .contains(result) ||
        actualOutcome.trim().isEmpty) {
      throw ArgumentError('结果状态或事实不能为空。');
    }
    const allowedMeasurements = {
      'prediction_occurred',
      'outcome_helpful',
      'failure_class',
      'recovery_hours',
      'actual_anxiety',
      'hypothesis_support',
      'decision_evidence',
      'method_changed',
      'cost_spent',
      'goal_fit',
      'alternative_better',
      'next_round_safe',
      'signal_final',
      'proposed_change'
    };
    if (resultMeasurements.keys
        .any((key) => !allowedMeasurements.contains(key))) {
      throw ArgumentError('结果记录不能改写行动前的条件。');
    }
    for (final key in ['prediction_occurred', 'outcome_helpful']) {
      if (resultMeasurements.containsKey(key) &&
          !const {'true', 'false', 'unknown'}
              .contains(resultMeasurements[key])) {
        throw ArgumentError('结果判断必须是发生、未发生或未知。');
      }
    }
    for (final key in [
      'method_changed',
      'goal_fit',
      'alternative_better',
      'next_round_safe',
      'signal_final'
    ]) {
      if (resultMeasurements.containsKey(key) &&
          !const {'true', 'false', 'unknown'}.contains(resultMeasurements[key]))
        throw ArgumentError('无效决策条件');
    }
    if (resultMeasurements.containsKey('hypothesis_support') &&
        !const {'supports', 'refuted', 'unknown'}
            .contains(resultMeasurements['hypothesis_support']))
      throw ArgumentError('无效假设判断');
    for (final key in ['cost_spent', 'cost_limit']) {
      if (!resultMeasurements.containsKey(key) ||
          resultMeasurements[key]!.isEmpty) continue;
      final value = double.tryParse(resultMeasurements[key]!);
      if (value == null || !value.isFinite || value < 0)
        throw ArgumentError('成本与预算必须为非负数且使用同一单位');
    }
    for (final key in ['actual_anxiety', 'recovery_hours']) {
      if (!resultMeasurements.containsKey(key)) continue;
      final value = double.tryParse(resultMeasurements[key]!);
      if (value == null ||
          !value.isFinite ||
          value < 0 ||
          (key == 'actual_anxiety' && value > 10)) {
        throw ArgumentError('焦虑应为 0–10，恢复时长应为非负小时。');
      }
    }
    return db.transaction((txn) async {
      final current = await _current(txn, trial.id);
      if (!const {'IN_PROGRESS', 'OBSERVING'}.contains(current.status) &&
          !(current.status == 'READY' &&
              const {'NOT_DONE', 'ABORTED'}.contains(result))) {
        throw StateError('本轮结果已经保存；尚未开始时只能记录未做或中止。');
      }
      final updated = current.copyWith(
        status: 'RESULT_CAPTURED',
        didAction: result == 'DONE' || result == 'PARTIAL',
        actualOutcome: actualOutcome.trim(),
        unexpected: unexpected.trim(),
        updatedAtMs: now,
        resultStatus: result,
        resultAtMs: now,
        operatorInputs: {
          ...current.operatorInputs,
          ...resultMeasurements,
          'action_completed':
              '${result == 'DONE' || current.operatorInputs['action_completed'] == 'true'}'
        },
        shameSignal: shameSignal,
        imageExposureSignal: imageExposureSignal,
      );
      await txn.update('evidence_growth_trials', updated.toRow(),
          where: 'trial_id = ?', whereArgs: [trial.id]);
      await txn.insert(
          'evidence_growth_results',
          {
            'trial_id': trial.id,
            'did_action': updated.didAction == true ? 1 : 0,
            'actual_outcome': actualOutcome.trim(),
            'unexpected': unexpected.trim(),
            'captured_at_ms': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final node in current.nodeIds) {
        await _refreshNodeStats(txn, node, now);
      }
      await txn.delete('evidence_growth_settings',
          where: 'setting_key=?', whereArgs: ['feedback_state_${trial.id}']);
      await _event(
          txn,
          trial.id,
          'RESULT_CAPTURED',
          {
            'result_status': result,
            'actual_outcome': actualOutcome.trim(),
            'measurements': resultMeasurements
          },
          now);
      await _updateReminders(txn, updated);
      return updated;
    });
  }

  Future<RealityTrial> saveReview(RealityTrial trial, TrialReviewResult review,
      {bool replaceDraft = false}) async {
    await ensureTables();
    final db = await _database();
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final current = await _current(txn, trial.id);
      if (current.status != 'RESULT_CAPTURED' &&
          !(replaceDraft &&
              current.status == 'REVIEWED' &&
              current.decision.isEmpty))
        throw StateError('先保存现实结果再复盘；已决策的历史不可改写。');
      final links = await txn.query('evidence_growth_journey_actions',
          where: 'trial_id=?', whereArgs: [trial.id]);
      final parent = links.isEmpty
          ? null
          : await EvidenceGrowthJourneyStore.read(
              txn, links.single['journey_id'] as String);
      final reviewNodes = parent == null
          ? <EvidenceKNode>[]
          : EvidenceGrowthKnowledgeRuntime.appliedNodes(parent, 'REVIEW');
      final allowed = {...current.nodeIds, ...reviewNodes.map((n) => n.id)};
      if (review.knowledgeNodeIds.isEmpty ||
          review.predictionOriginal != current.prediction ||
          review.knowledgeNodeIds.any((id) => !allowed.contains(id))) {
        throw StateError('复盘不得改写原预测或引入未引用知识。');
      }
      if (review.actualFacts
          .any((f) => f != current.actualOutcome && f != current.unexpected)) {
        throw StateError('复盘不能增加或改写现实事实。');
      }
      final cycleUpdate = review.cycleUpdate.isEmpty
          ? <String, String>{}
          : EvidenceGrowthCycle.checked(review.cycleUpdate, update: true);
      final updated = current.copyWith(
        status: 'REVIEWED',
        failureClass: review.failureClass,
        learning: review.learning,
        ruleUpdate: review.ruleUpdate,
        operatorInputs: {
          ...current.operatorInputs,
          'recommended_decision': review.decision,
          'prediction_error': review.predictionError,
          'review_content_origin': review.contentOrigin,
          'review_content_detail': review.contentDetail,
          'cycle_confirmed_json': '{}',
          if (cycleUpdate.isNotEmpty)
            'cycle_update_json': jsonEncode(cycleUpdate)
        },
        nextAction: review.nextChangeOneVariable,
        updatedAtMs: now,
      );
      await txn.update('evidence_growth_trials', updated.toRow(),
          where: 'trial_id = ?', whereArgs: [trial.id]);
      await txn.insert(
          'evidence_growth_reviews',
          {
            'trial_id': trial.id,
            'prediction_original': review.predictionOriginal,
            'prediction_error': review.predictionError,
            'failure_class': review.failureClass,
            'learning': review.learning,
            'rule_update': review.ruleUpdate,
            'recommendation': review.decision,
            'next_change_one_variable': review.nextChangeOneVariable,
            'created_at_ms': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      if (parent != null)
        await EvidenceGrowthJourneyStore.log(
            txn, parent, 'REVIEW_KNOWLEDGE_USED', {
          'trial_id': trial.id,
          'node_ids': review.knowledgeNodeIds,
          'additional_review_sources': reviewNodes
              .where((n) => review.knowledgeNodeIds.contains(n.id))
              .map((n) => n.toJson())
              .toList(),
        });
      await _event(
          txn, trial.id, 'REVIEWED', {'rule_update': review.ruleUpdate}, now);
      await _updateReminders(txn, updated);
      return updated;
    });
  }

  Future<RealityTrial> decide(RealityTrial trial,
      {required String decision,
      required String reason,
      required String nextAction,
      DateTime? nextReviewAt,
      Map<String, String>? cycleUpdate}) async {
    final normalized = decision.toUpperCase();
    if (!const {'ACT', 'ADJUST', 'EXIT', 'OBSERVE'}.contains(normalized)) {
      throw ArgumentError.value(decision, 'decision');
    }
    await ensureTables();
    final db = await _database();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (reason.trim().isEmpty || nextAction.trim().isEmpty)
      throw ArgumentError('请保留决定依据与下一动作。');
    return db.transaction((txn) async {
      final current = await _current(txn, trial.id);
      if (current.status != 'REVIEWED') throw StateError('本轮尚未复盘或已决策。');
      final safety = EvidenceGrowthDecisionEngine.evaluate(current);
      if (safety.protective && normalized != 'EXIT')
        throw StateError('成本或下一轮资格已触发保护条件，请先结束当前路线。');
      final confirmedCycle = cycleUpdate == null
          ? <String, String>{}
          : EvidenceGrowthCycle.checked(cycleUpdate, update: true);
      final nextAt =
          (nextReviewAt ?? DateTime.now().add(const Duration(days: 1)))
              .millisecondsSinceEpoch;
      if (normalized == 'OBSERVE' && nextAt <= now)
        throw ArgumentError('继续观察必须设置未来复盘时间。');
      final updated = current.copyWith(
          status: normalized == 'OBSERVE' ? 'OBSERVING' : 'DECIDED',
          decision: normalized,
          decisionReason: reason.trim(),
          nextAction: nextAction.trim(),
          operatorInputs: {
            ...current.operatorInputs,
            if (confirmedCycle.isNotEmpty)
              'cycle_confirmed_json': jsonEncode(
                  {...confirmedCycle, 'carry_forward': nextAction.trim()})
          },
          nextReviewAtMs: normalized == 'OBSERVE' ? nextAt : 0,
          updatedAtMs: now);
      await txn.update('evidence_growth_trials', updated.toRow(),
          where: 'trial_id = ?', whereArgs: [trial.id]);
      await txn.insert(
          'evidence_growth_decisions',
          {
            'trial_id': trial.id,
            'decision': normalized,
            'reason': reason.trim(),
            'next_action': nextAction.trim(),
            'created_at_ms': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final node in current.nodeIds) {
        await _refreshNodeStats(txn, node, now);
      }
      await _event(txn, trial.id, 'DECIDED',
          {'decision': normalized, 'reason': reason.trim()}, now);
      await _updateReminders(txn, updated);
      return updated;
    });
  }

  Future<void> recordPromptRun({
    required String requestId,
    required String purpose,
    required String provider,
    required String model,
    required bool valid,
    required int latencyMs,
    String errorCode = '',
  }) async {
    await ensureTables();
    final db = await _database();
    await db.insert(
        'evidence_growth_prompt_runs',
        {
          'request_id': requestId,
          'purpose': purpose,
          'prompt_version': EvidenceGrowthKnowledge.promptVersion,
          'provider': provider,
          'model': model,
          'valid_structure': valid ? 1 : 0,
          'error_code': errorCode,
          'latency_ms': latencyMs,
          'created_at_ms': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, Object?>?> apiReceipt(String key) async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_api_receipts',
        where: 'request_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveApiReceipt(
      String key, String fingerprint, String response) async {
    await ensureTables();
    await (await _database()).insert('evidence_growth_api_receipts',
        {'request_key': key, 'fingerprint': fingerprint, 'response': response},
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> recordRoute(EvidenceRouteResult route) async {
    await ensureTables();
    await (await _database()).insert('evidence_growth_router_logs', {
      'request_id': 'route_${DateTime.now().microsecondsSinceEpoch}',
      'raw_input_hash': sha256.convert(utf8.encode(route.rawInput)).toString(),
      'candidates_json': jsonEncode(route.candidates
          .map((c) =>
              {'node_id': c.node.id, 'score': c.score, 'reason': c.reason})
          .toList()),
      'selected_json':
          jsonEncode(route.selectedNodes.map((n) => n.id).toList()),
      'required_checks_json': jsonEncode(route.riskChecks),
      'status': route.status,
      'kb_version': EvidenceGrowthKnowledge.kbVersion,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch
    });
  }

  Future<RealityTrial?> byId(String id) async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_trials',
        where: 'trial_id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : RealityTrial.fromRow(rows.first);
  }

  Future<List<RealityTrial>> activeTrials({int limit = 5}) async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_trials',
        where:
            "status IN ('READY','IN_PROGRESS','OBSERVING','RESULT_CAPTURED','REVIEWED')",
        orderBy: 'updated_at_ms DESC',
        limit: limit);
    return rows.map(RealityTrial.fromRow).toList();
  }

  Future<List<RealityTrial>> recentTrials({int limit = 80}) async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_trials',
        orderBy: 'updated_at_ms DESC', limit: limit);
    return rows.map(RealityTrial.fromRow).toList();
  }

  Future<List<RealityTrial>> decisionHistory(RealityTrial trial) async {
    await ensureTables();
    // Follow explicit parent links only. Same-node use is not the same hypothesis.
    final db = await _database();
    final result = <RealityTrial>[];
    final seen = {trial.id};
    var child = trial.id;
    for (var i = 0; i < 100; i++) {
      final rows = await db.query('evidence_growth_trials',
          where: 'next_trial_id = ?', whereArgs: [child], limit: 1);
      if (rows.isEmpty) break;
      final parent = RealityTrial.fromRow(rows.single);
      if (!seen.add(parent.id)) break;
      result.add(parent);
      child = parent.id;
    }
    return result;
  }

  Future<List<RealityTrial>> cycleHistory(RealityTrial trial) async {
    final parents = await decisionHistory(trial);
    final chain = [...parents.reversed, trial];
    final seen = chain.map((t) => t.id).toSet();
    var next = trial.nextTrialId;
    while (next.isNotEmpty && chain.length < 200 && seen.add(next)) {
      final item = await byId(next);
      if (item == null) break;
      chain.add(item);
      next = item.nextTrialId;
    }
    return chain;
  }

  Future<EvidenceSummary> summary() async {
    await ensureTables();
    final trials = await recentTrials(limit: 1000);
    final stats = await (await _database()).query(
        'evidence_growth_personal_node_stats',
        orderBy: 'used_count DESC');
    final counts = {for (final module in GrowthModule.values) module: 0};
    final runs = Map<GrowthModule, int>.from(counts),
        ai = Map<GrowthModule, int>.from(counts),
        uses = Map<GrowthModule, int>.from(counts);
    void count(Map<GrowthModule, int> target, Object? value) {
      final at = '${value ?? ''}';
      if (!const {
        'BELIEF',
        'GOAL',
        'ACTION',
        'OUTCOME',
        'FAILURE',
        'REVIEW',
        'CHANGE',
        'BELIEF_CHECKPOINT',
        'GOAL_GATE',
        'MAINTENANCE_GATE',
        'EXPLORATION_GATE'
      }.contains(at)) return;
      final m = EvidenceGrowthKnowledgeRuntime.module(at);
      target[m] = target[m]! + 1;
    }

    final journal = await (await _database()).query('evidence_growth_journal');
    for (final row in journal) {
      final value = Map<String, dynamic>.from(
          jsonDecode(row['body_json'] as String) as Map);
      if (row['kind'] == 'NODE_RUN') count(runs, value['node']);
      if (row['kind'] == 'AI_DRAFT') {
        final output = Map<String, dynamic>.from(value['output'] as Map? ?? {});
        if (output['origin'] == 'AI') count(ai, output['stage']);
      }
      if (row['kind'] == 'KNOWLEDGE_APPLICATION') {
        final snapshot =
            Map<String, dynamic>.from(value['snapshot'] as Map? ?? {});
        count(uses, snapshot['module']);
      }
    }
    // Include actual frozen Trial sources (all modules), not just the initial router label.
    for (final trial in trials) {
      for (final id in trial.nodeIds.toSet()) {
        final node = EvidenceGrowthKnowledge.byId(id);
        if (node != null) uses[node.module] = uses[node.module]! + 1;
      }
    }
    for (final module in GrowthModule.values)
      counts[module] = runs[module]! + ai[module]! + uses[module]!;
    return EvidenceSummary(
      learnedNodes:
          (await (await _database()).query('evidence_growth_learned_nodes'))
              .length,
      activatedNodes: stats
          .where((e) => ((e['used_count'] as num?)?.toInt() ?? 0) > 0)
          .length,
      startedTrials:
          trials.where((e) => e.startedAtMs > 0 || e.status != 'READY').length,
      completedActions: trials
          .where((e) =>
              e.resultStatus == 'DONE' ||
              (e.resultStatus.isEmpty && e.didAction == true))
          .length,
      failureSamples: trials
          .where((e) => const {'BASIC', 'COMPLEX', 'INTELLIGENT'}
              .contains(e.failureClass))
          .length,
      strategyChanges: trials.where((e) => e.decision == 'ADJUST').length,
      exits: trials.where((e) => e.decision == 'EXIT').length,
      moduleCounts: counts,
      nodeRunCounts: runs,
      aiCounts: ai,
      knowledgeCounts: uses,
      topNodeIds:
          stats.take(5).map((e) => (e['node_id'] ?? '').toString()).toList(),
      partialActions: trials.where((e) => e.resultStatus == 'PARTIAL').length,
      notDoneActions: trials.where((e) => e.resultStatus == 'NOT_DONE').length,
      abortedActions: trials.where((e) => e.resultStatus == 'ABORTED').length,
      exposureCount: trials
          .where((e) => e.startedAtMs > 0 && e.operator.contains('EXPOSURE'))
          .length,
      averageRecoveryHours: _mean(trials
          .map((e) => double.tryParse(e.operatorInputs['recovery_hours'] ?? ''))
          .whereType<double>()),
      calibrationError: _mean(trials
          .where((e) => const {'true', 'false'}
              .contains(e.operatorInputs['prediction_occurred']))
          .map((e) {
        final delta = e.probability -
            (e.operatorInputs['prediction_occurred'] == 'true' ? 1 : 0);
        return delta * delta;
      })),
      ruleChanges: trials
          .where((e) => e.ruleUpdate.isNotEmpty)
          .map((e) => e.ruleUpdate)
          .take(10)
          .toList(),
    );
  }

  Future<void> setSetting(String key, String value) async {
    await ensureTables();
    await (await _database()).insert('evidence_growth_settings',
        {'setting_key': key, 'setting_value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String> getSetting(String key, {String fallback = ''}) async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_settings',
        where: 'setting_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty
        ? fallback
        : (rows.first['setting_value'] ?? fallback).toString();
  }

  Future<void> deletePersonalEvidence() async {
    await ensureTables();
    final db = await _database();
    await db.transaction((txn) async {
      for (final table in const [
        'evidence_growth_trial_evidence',
        'evidence_growth_predictions',
        'evidence_growth_results',
        'evidence_growth_reviews',
        'evidence_growth_decisions',
        'evidence_growth_personal_node_stats',
        'evidence_growth_ai_cache',
        'evidence_growth_router_logs',
        'evidence_growth_prompt_runs',
        'evidence_growth_trials',
        'evidence_growth_events',
        'evidence_growth_learned_nodes',
        'evidence_growth_feedback',
        'evidence_growth_api_receipts',
        'evidence_growth_sync_state',
        'evidence_growth_reminders',
        'evidence_growth_sync_archives',
        'evidence_growth_journal',
        'evidence_growth_journey_actions',
        'evidence_growth_journeys'
      ]) {
        await txn.delete(table);
      }
      await txn.delete('evidence_growth_settings',
          where: 'setting_key LIKE ? OR setting_key LIKE ?',
          whereArgs: ['workflow_draft_%', 'discovery_session_%']);
    });
  }

  Future<String> exportJson() async {
    await ensureTables();
    final db = await _database();
    return const JsonEncoder.withIndent('  ').convert({
      'schema': 'evidence_growth_export_v2.7',
      'journeys': await db.query('evidence_growth_journeys'),
      'journey_records': await db.query('evidence_growth_journal'),
      'journey_actions': await db.query('evidence_growth_journey_actions'),
      'kb_version': EvidenceGrowthKnowledge.kbVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'trials': await db.query('evidence_growth_trials',
          orderBy: 'created_at_ms ASC'),
      'trial_evidence': await db.query('evidence_growth_trial_evidence'),
      'predictions': await db.query('evidence_growth_predictions'),
      'results': await db.query('evidence_growth_results'),
      'reviews': await db.query('evidence_growth_reviews'),
      'decisions': await db.query('evidence_growth_decisions'),
      'personal_node_stats':
          await db.query('evidence_growth_personal_node_stats'),
      'events': await db.query('evidence_growth_events'),
      'learned_nodes': await db.query('evidence_growth_learned_nodes'),
      'feedback': await db.query('evidence_growth_feedback'),
      'reminders': await db.query('evidence_growth_reminders'),
      'sync_conflict_archives': await db.query('evidence_growth_sync_archives'),
    });
  }

  Future<void> markLearned(String nodeId) async {
    await ensureTables();
    if (EvidenceGrowthKnowledge.byId(nodeId) == null) return;
    await (await _database()).insert(
        'evidence_growth_learned_nodes',
        {
          'node_id': nodeId,
          'learned_at_ms': DateTime.now().millisecondsSinceEpoch
        },
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  static const _bundleTables = [
    'trial_evidence',
    'predictions',
    'results',
    'reviews',
    'decisions',
    'events'
  ];
  static String bundleDigest(Map<String, dynamic> bundle) {
    Object? sorted(Object? value) {
      if (value is Map) {
        final keys = value.keys.map((e) => e.toString()).toList()..sort();
        return {for (final key in keys) key: sorted(value[key])};
      }
      if (value is List) return value.map(sorted).toList();
      return value;
    }

    return sha256.convert(utf8.encode(jsonEncode(sorted(bundle)))).toString();
  }

  Future<Map<String, dynamic>> trialBundle(String trialId) async {
    final trial = await byId(trialId);
    if (trial == null) throw StateError('Trial 不存在');
    final db = await _database();
    final bundle = <String, dynamic>{'schema': 1, 'trial': trial.toRow()};
    for (final name in _bundleTables) {
      final rows = await db.query('evidence_growth_$name',
          where: 'trial_id = ?',
          whereArgs: [trialId],
          orderBy: name == 'events'
              ? 'event_id ASC'
              : name == 'trial_evidence'
                  ? 'rank_no ASC'
                  : null);
      bundle[name] = rows
          .map((row) => Map<String, Object?>.from(row)
            ..remove('id')
            ..remove('event_id'))
          .toList();
    }
    return bundle;
  }

  Future<Map<String, Map<String, String>>> syncState() async {
    await ensureTables();
    final rows = await (await _database()).query('evidence_growth_sync_state');
    return {
      for (final row in rows)
        row['trial_id'] as String: {
          'remote_digest': row['remote_digest'] as String,
          'local_digest': row['local_digest'] as String
        }
    };
  }

  Future<void> acknowledgeSync(
      String id, String remoteDigest, String localDigest) async {
    await ensureTables();
    await (await _database()).insert(
        'evidence_growth_sync_state',
        {
          'trial_id': id,
          'remote_digest': remoteDigest,
          'local_digest': localDigest
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Compare-and-swap on the complete evidence bundle; concurrent devices never
  /// silently replace one another's observations. Conflicts stay local.
  Future<String> importTrialBundle(Map<String, dynamic> bundle,
      {required String baseDigest}) async {
    await ensureTables();
    if (bundle['schema'] != 1 || bundle['trial'] is! Map)
      throw const FormatException('无效同步格式');
    final trial =
        RealityTrial.fromRow(Map<String, Object?>.from(bundle['trial'] as Map));
    final digest = bundleDigest(bundle);
    final existing = await byId(trial.id);
    if (existing != null) {
      final currentDigest = bundleDigest(await trialBundle(trial.id));
      if (currentDigest == digest) return digest;
      if (currentDigest != baseDigest) throw StateError('SYNC_CONFLICT');
      if (existing.prediction != trial.prediction ||
          existing.probability != trial.probability ||
          existing.reviewAtMs != trial.reviewAtMs ||
          jsonEncode(existing.nodeIds) != jsonEncode(trial.nodeIds)) {
        throw StateError('同步不能改写预测与原证据');
      }
    } else if (baseDigest.isNotEmpty) {
      throw StateError('SYNC_MISSING_BASE');
    }
    if (trial.id.isEmpty ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,120}$').hasMatch(trial.id) ||
        trial.prediction.isEmpty ||
        !trial.probability.isFinite ||
        trial.probability < 0 ||
        trial.probability > 1 ||
        !const {
          'READY',
          'IN_PROGRESS',
          'RESULT_CAPTURED',
          'REVIEWED',
          'OBSERVING',
          'DECIDED'
        }.contains(trial.status) ||
        trial.riskGate != 'PASS' ||
        !trial.reversible ||
        !trial.nextRoundPreserved ||
        trial.stretchLevel == 'PANIC') {
      throw const FormatException('同步 Trial 未通过状态与安全合同');
    }
    final predictions = bundle['predictions'] as List;
    final evidence = bundle['trial_evidence'] as List;
    if (predictions.length != 1 ||
        predictions.single['statement'] != trial.prediction ||
        predictions.single['probability'] != trial.probability ||
        predictions.single['window_end_ms'] != trial.reviewAtMs ||
        evidence.length != trial.nodeIds.length ||
        evidence.isEmpty ||
        evidence.first['source_class'] != 'K_TAL' ||
        !evidence.every((e) => trial.nodeIds.contains(e['node_id'])))
      throw const FormatException('同步证据链不完整');
    for (final name in _bundleTables) {
      if (bundle[name] is! List ||
          (bundle[name] as List)
              .any((r) => r is! Map || r['trial_id'] != trial.id)) {
        throw const FormatException('同步记录归属不一致');
      }
    }
    final events = bundle['events'] as List;
    if (events.isNotEmpty) {
      String? state;
      for (final event in events) {
        final type = event['event_type'];
        final payload = jsonDecode(event['payload_json'] as String) as Map;
        if (type == 'CREATED' && state == null) {
          state = 'READY';
        } else if (type == 'STARTED' && state == 'READY') {
          state = 'IN_PROGRESS';
        } else if (type == 'START_RESCHEDULED' && state == 'READY') {
          /* Same prediction, future start moved within its window. */
        } else if (type == 'RESULT_CAPTURED' &&
            (const {'IN_PROGRESS', 'OBSERVING'}.contains(state) ||
                (state == 'READY' &&
                    const {'NOT_DONE', 'ABORTED'}
                        .contains(payload['result_status'])))) {
          state = 'RESULT_CAPTURED';
        } else if (type == 'REVIEWED' && state == 'RESULT_CAPTURED') {
          state = 'REVIEWED';
        } else if (type == 'DECIDED' && state == 'REVIEWED') {
          state = payload['decision'] == 'OBSERVE' ? 'OBSERVING' : 'DECIDED';
        } else if (type == 'NEXT_TRIAL_LINKED' && state == 'DECIDED') {
          /* state retained */
        } else {
          throw const FormatException('同步事件不能重放为合法闭环');
        }
      }
      if (state != trial.status) throw const FormatException('同步状态与事件不一致');
    }
    final db = await _database();
    await db.transaction((txn) async {
      if (existing != null &&
          jsonEncode((await _current(txn, trial.id)).toRow()) !=
              jsonEncode(existing.toRow())) {
        throw StateError('SYNC_CONFLICT');
      }
      if (existing == null) {
        await txn.insert('evidence_growth_trials', trial.toRow());
      } else {
        await txn.update('evidence_growth_trials', trial.toRow(),
            where: 'trial_id = ?', whereArgs: [trial.id]);
      }
      for (final name in _bundleTables) {
        if (name == 'predictions' && existing != null) continue;
        await txn.delete('evidence_growth_$name',
            where: 'trial_id = ?', whereArgs: [trial.id]);
        for (final row in bundle[name] as List) {
          final clean = Map<String, Object?>.from(row as Map)
            ..remove('id')
            ..remove('event_id');
          await txn.insert('evidence_growth_$name', clean);
        }
      }
      for (final id in trial.nodeIds) {
        await txn.insert('evidence_growth_learned_nodes',
            {'node_id': id, 'learned_at_ms': trial.createdAtMs},
            conflictAlgorithm: ConflictAlgorithm.ignore);
        await _refreshNodeStats(txn, id, DateTime.now().millisecondsSinceEpoch);
      }
      await _updateReminders(txn, trial);
    });
    return bundleDigest(await trialBundle(trial.id));
  }

  Future<Map<String, double>> nodeFitScores(
      {List<String> contextTags = const []}) async {
    await ensureTables();
    if (contextTags.isNotEmpty) {
      final trials = (await recentTrials(limit: 10000))
          .where((t) =>
              t.startedAtMs > 0 && t.contextTags.any(contextTags.contains))
          .toList();
      final ids = trials.expand((t) => t.nodeIds).toSet();
      final now = DateTime.now().millisecondsSinceEpoch;
      return {
        for (final id in ids)
          id: (_nodeStats(
                  id,
                  trials.where((t) => t.nodeIds.contains(id)).toList(),
                  now)['fit_score'] as num)
              .toDouble()
      };
    }
    final rows =
        await (await _database()).query('evidence_growth_personal_node_stats');
    return {
      for (final row in rows)
        row['node_id'] as String: (row['fit_score'] as num).toDouble()
    };
  }

  Future<List<Map<String, Object?>>> personalEvidenceFor(
      EvidenceRouteResult route) async {
    final ids = route.selectedNodes.map((n) => n.id).toSet();
    return (await recentTrials(limit: 10000))
        .where((t) =>
            t.resultAtMs > 0 &&
            t.nodeIds.any(ids.contains) &&
            (route.contextTags.isEmpty ||
                t.contextTags.any(route.contextTags.contains)))
        .take(5)
        .map((t) => {
              'trial_id': t.id,
              'result_status': t.resultStatus,
              'actual_outcome': t.actualOutcome,
              'prediction': t.prediction,
              'prediction_occurred': t.operatorInputs['prediction_occurred'],
              'outcome_helpful': t.operatorInputs['outcome_helpful'],
              'decision': t.decision,
              'context_tags': t.contextTags,
              'rule_update': t.ruleUpdate,
            })
        .toList();
  }

  Future<List<Map<String, Object?>>> timeline(String trialId) async {
    await ensureTables();
    return (await _database()).query('evidence_growth_events',
        where: 'trial_id = ?', whereArgs: [trialId], orderBy: 'event_id ASC');
  }

  Future<List<Map<String, Object?>>> evidenceSnapshots(String trialId) async {
    await ensureTables();
    return (await _database()).query('evidence_growth_trial_evidence',
        where: 'trial_id = ?', whereArgs: [trialId]);
  }

  Future<RealityTrial> _current(DatabaseExecutor db, String id) async {
    final rows = await db.query('evidence_growth_trials',
        where: 'trial_id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw StateError('Trial 不存在');
    return RealityTrial.fromRow(rows.first);
  }

  Future<void> _event(DatabaseExecutor db, String id, String type,
      Map<String, Object?> payload, int now) async {
    await db.insert('evidence_growth_events', {
      'trial_id': id,
      'event_type': type,
      'payload_json': jsonEncode(payload),
      'created_at_ms': now
    });
    await EvidenceGrowthJourneyStore.onTrialEvent(db, id, type);
  }

  double? _mean(Iterable<double> values) {
    final list = values.where((v) => v.isFinite && v >= 0).toList();
    return list.isEmpty ? null : list.reduce((a, b) => a + b) / list.length;
  }

  Future<void> _refreshNodeStats(
      DatabaseExecutor db, String nodeId, int now) async {
    final rows =
        await db.query('evidence_growth_trials', where: 'started_at_ms > 0');
    final trials = rows
        .map(RealityTrial.fromRow)
        .where((t) => t.nodeIds.contains(nodeId))
        .toList();
    await db.insert(
        'evidence_growth_personal_node_stats', _nodeStats(nodeId, trials, now),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Map<String, Object?> _nodeStats(
      String nodeId, List<RealityTrial> trials, int now) {
    final u = trials.length;
    final c = trials
        .where((t) =>
            t.resultStatus == 'DONE' ||
            t.operatorInputs['action_completed'] == 'true')
        .length;
    final p = trials
        .where(
            (t) => t.isClosed && t.operatorInputs['outcome_helpful'] == 'true')
        .length;
    final s = trials.where((t) => t.decision == 'ADJUST').length;
    final last =
        trials.fold<int>(0, (n, t) => t.updatedAtMs > n ? t.updatedAtMs : n);
    final completionRate = u == 0 ? 0.0 : c / u;
    final positiveRate = u == 0 ? 0.0 : p / u;
    final repeatability = (c / 3).clamp(0, 1).toDouble();
    final contexts = <String, int>{};
    for (final t in trials) {
      final key = t.stableContext.trim().isNotEmpty
          ? t.stableContext.trim()
          : (t.contextTags.toList()..sort()).join('|');
      if (key.isNotEmpty) contexts[key] = (contexts[key] ?? 0) + 1;
    }
    final contextFit = u == 0 || contexts.isEmpty
        ? .5
        : contexts.values.reduce((a, b) => a > b ? a : b) / u;
    final recency = last == 0
        ? .5
        : (1 - ((now - last) / 86400000) / 30).clamp(0, 1).toDouble();
    final fit = u == 0
        ? .5
        : (completionRate * .30 +
                positiveRate * .25 +
                repeatability * .20 +
                contextFit * .15 +
                recency * .10)
            .clamp(0, 1);
    return {
      'node_id': nodeId,
      'used_count': u,
      'completed_count': c,
      'positive_outcome_count': p,
      'strategy_change_count': s,
      'last_used_ms': last,
      'fit_score': fit,
    };
  }

  Future<bool> repeatedAvoidance(RealityTrial trial) async {
    await ensureTables();
    return _repeatedExit(await _database(), trial);
  }

  Future<void> archiveSyncConflict(String id, Map<String, dynamic> local,
      Map<String, dynamic> remote, String choice) async {
    await ensureTables();
    await (await _database()).insert('evidence_growth_sync_archives', {
      'trial_id': id,
      'local_bundle': jsonEncode(local),
      'remote_bundle': jsonEncode(remote),
      'choice': choice,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch
    });
  }

  Future<bool> _repeatedExit(DatabaseExecutor db, RealityTrial trial) async {
    if (trial.nodeIds.isEmpty || !trial.isClosed || trial.decision != 'EXIT')
      return false;
    final rows = await db.query('evidence_growth_trials',
        where: "status = 'DECIDED'",
        orderBy: 'updated_at_ms DESC, created_at_ms DESC, trial_id DESC');
    final same = rows
        .map(RealityTrial.fromRow)
        .where((t) =>
            t.nodeIds.isNotEmpty && t.nodeIds.first == trial.nodeIds.first)
        .take(3)
        .toList();
    return same.length == 3 &&
        same.first.id == trial.id &&
        same.every((t) => t.decision == 'EXIT');
  }

  Future<void> _updateReminders(DatabaseExecutor db, RealityTrial trial) async {
    final settings = {
      for (final row in await db.query('evidence_growth_settings'))
        row['setting_key'] as String: row['setting_value'] as String
    };
    final parentTables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='evidence_growth_journey_actions'");
    var parentAllowed = true;
    var sensitive = false;
    if (parentTables.isNotEmpty) {
      final links = await db.query('evidence_growth_journey_actions',
          where: 'trial_id=?', whereArgs: [trial.id]);
      if (links.isNotEmpty) {
        final j = await EvidenceGrowthJourneyStore.read(
            db, links.single['journey_id'] as String);
        parentAllowed = EvidenceGrowthJourneyStore.allowsReminder(j) &&
            (j == null || j.trialId == trial.id);
        sensitive = j?.profile.sensitive ?? false;
        if (j != null) {
          final p = await EvidenceGrowthJourneyStore.portfolioData(db);
          final dep = await EvidenceGrowthJourneyStore.evaluateDependencies(
              db, j.id, p);
          parentAllowed = parentAllowed && (dep['blocked_by'] as List).isEmpty;
        }
      }
    }
    final enabled = parentAllowed &&
        settings['reminders_enabled'] != 'false' &&
        (settings['remind_trial_${trial.id}'] ??
                trial.operatorInputs['remind']) ==
            'true';
    final delay = (int.tryParse(settings['missing_result_hours'] ?? '') ?? 24)
        .clamp(1, 168);
    final repeat =
        (int.tryParse(settings['missing_repeat_hours'] ?? '') ?? delay)
            .clamp(1, 168);
    final due =
        trial.nextReviewAtMs > 0 ? trial.nextReviewAtMs : trial.reviewAtMs;
    final first = due + delay * 3600000;
    final history = await db.query('evidence_growth_reminders',
        where:
            "trial_id = ? AND kind = 'missing_result' AND scheduled_at_ms >= ? AND (state IN ('delivered','expired') OR delivered_at_ms > 0)",
        whereArgs: [trial.id, due]);
    var covered = 0;
    for (final row in history) {
      for (final key in ['scheduled_at_ms', 'delivered_at_ms']) {
        final value = (row[key] as num).toInt();
        if (value > covered) covered = value;
      }
    }
    final plans = enabled
        ? EvidenceGrowthReminderPlan.build(
            trial, DateTime.now().millisecondsSinceEpoch,
            includeOverdue: true,
            repeatedAvoidance: await _repeatedExit(db, trial),
            missingHours: delay,
            missingAtMs: EvidenceGrowthReminderPlan.nextMissingAt(
                first, repeat * 3600000, covered))
        : <EvidenceGrowthReminder>[];
    // Retain delivered records for idempotency; cancel obsolete schedules atomically with the Trial.
    await db.update('evidence_growth_reminders', {'state': 'cancelled'},
        where: "trial_id = ? AND state IN ('pending','scheduled','blocked')",
        whereArgs: [trial.id]);
    final cap = int.tryParse(trial.operatorInputs['max_repeat'] ?? '0') ?? 0;
    for (final plan in plans) {
      if (plan.kind == 'missing_result' &&
          cap > 0 &&
          history
                  .where((r) => (r['delivered_at_ms'] as num).toInt() > 0)
                  .length >=
              cap) continue;
      final window = '${plan.atMs ~/ 60000}';
      final old = await db.query('evidence_growth_reminders',
          where: 'trial_id = ? AND window_key = ?',
          whereArgs: [trial.id, window]);
      if (old.isNotEmpty &&
          (const {'delivered', 'expired'}.contains(old.first['state']) ||
              (old.first['delivered_at_ms'] as num).toInt() > 0)) continue;
      final values = <String, Object?>{
        'event_key': '${trial.id}:$window',
        'trial_id': trial.id,
        'kind': plan.kind,
        'scheduled_at_ms': plan.atMs,
        'window_key': window,
        'title': plan.title,
        'body': sensitive
            ? '私密目标 · ${plan.kind == 'trial_start' ? '到达开始时间' : plan.kind == 'recovery_end' ? '核对恢复情况' : plan.kind == 'repeated_avoidance' ? '回看本轮退出与下一步' : '补充现实反馈'}；点击进入对应记录。'
            : plan.body,
        'source_ids_json': jsonEncode(plan.sourceIds),
        'state': 'pending',
        'last_error': ''
      };
      if (old.isEmpty) {
        await db.insert('evidence_growth_reminders', values);
      } else {
        await db.update('evidence_growth_reminders', values,
            where: 'reminder_id = ?', whereArgs: [old.first['reminder_id']]);
      }
    }
  }

  Future<void> configureReminders(
      {bool? enabled,
      int? missingHours,
      int? repeatHours,
      String? trialId,
      bool? trialEnabled}) async {
    if (missingHours != null && (missingHours < 1 || missingHours > 168))
      throw ArgumentError('缺结果提醒应为 1–168 小时。');
    if (repeatHours != null && (repeatHours < 1 || repeatHours > 168))
      throw ArgumentError('重复间隔应为 1–168 小时。');
    await ensureTables();
    await (await _database()).transaction((txn) async {
      final changes = <String, String>{
        if (enabled != null) 'reminders_enabled': '$enabled',
        if (missingHours != null) 'missing_result_hours': '$missingHours',
        if (repeatHours != null) 'missing_repeat_hours': '$repeatHours',
        if (trialId != null && trialEnabled != null)
          'remind_trial_$trialId': '$trialEnabled',
      };
      for (final e in changes.entries) {
        await txn.insert('evidence_growth_settings',
            {'setting_key': e.key, 'setting_value': e.value},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in await txn.query('evidence_growth_trials',
          where: trialId == null ? null : 'trial_id = ?',
          whereArgs: trialId == null ? null : [trialId])) {
        await _updateReminders(txn, RealityTrial.fromRow(row));
      }
    });
  }

  Future<List<Map<String, Object?>>> reminderRecords({String? trialId}) async {
    await ensureTables();
    return (await _database()).query('evidence_growth_reminders',
        where: trialId == null ? null : 'trial_id = ?',
        whereArgs: trialId == null ? null : [trialId],
        orderBy: 'scheduled_at_ms DESC',
        limit: 300);
  }

  Future<void> submitEvidenceFeedback(
      {required String trialId,
      required String nodeId,
      required String category,
      required String detail}) async {
    await ensureTables();
    final trial = trialId.isEmpty ? null : await byId(trialId);
    if ((EvidenceGrowthKnowledge.byId(nodeId) == null &&
            (trial == null || !trial.nodeIds.contains(nodeId))) ||
        (trialId.isNotEmpty &&
            (trial == null || !trial.nodeIds.contains(nodeId))) ||
        !const {'NOT_APPLICABLE', 'SOURCE_ERROR', 'MISUNDERSTOOD', 'OTHER'}
            .contains(category) ||
        detail.trim().isEmpty) {
      throw ArgumentError('请选择已引用节点，填写具体依据问题。');
    }
    await (await _database()).insert('evidence_growth_feedback', {
      'trial_id': trialId,
      'node_id': nodeId,
      'category': category,
      'detail': detail.trim(),
      'kb_version': trial?.kbVersion ?? EvidenceGrowthKnowledge.kbVersion,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch
    });
  }

  Future<List<Map<String, Object?>>> pendingFeedback() async {
    await ensureTables();
    return (await _database())
        .query('evidence_growth_feedback', where: 'synced = 0', limit: 20);
  }

  Future<void> acknowledgeFeedback(int id) async {
    await (await _database()).update('evidence_growth_feedback', {'synced': 1},
        where: 'feedback_id = ?', whereArgs: [id]);
  }

  String _smallHash(String value) {
    var hash = 17;
    for (final unit in value.codeUnits) hash = (hash * 31 + unit) & 0x7fffffff;
    return hash.toRadixString(16);
  }
}
