import 'package:sqflite_common/sqlite_api.dart';
import 'contract.dart';

// Only these business fields on the local app database can be suggested.
// No diary bodies, chat transcripts, credentials, Graph sync, or JSON dumps.
// The columns and tables are compiled into the app, never sent by JS or AI.
class _Source {
  const _Source(this.table, this.names, {this.key = 'id', this.next = ''});
  final String table, names, key, next;
}

const _consistency = [
  _Source('cc_daily_consistency_reviews', 'growth_reframe',
      key: 'review_id', next: 'tomorrow_action'),
  _Source('cc_user_choice_records', 'label',
      key: 'choice_id', next: 'next_action'),
];
const _sources = <int, List<_Source>>{
  5: [
    _Source('adaptation_compass_actions', 'title reflection'),
    _Source('adaptation_compass_sessions', 'event_summary facts')
  ],
  6: [
    _Source('defense_compass_actions', 'action_text reflection'),
    _Source('defense_compass_sessions', 'event_summary facts')
  ],
  7: [
    _Source('realistic_positivity_os_action_evidence',
        'action_title evidence_text reflection'),
    _Source('realistic_positivity_os_experiments', 'title')
  ],
  8: [
    _Source('woop_action_cards', 'wish outcome obstacle'),
    _Source('woop_action_plan_logs', 'trigger_text note', next: 'action_text'),
    _Source('woop_action_reviews', 'actual_event', next: 'next_adjustment')
  ],
  9: [
    _Source('action_mind_goals', 'title deep_goal'),
    _Source('action_mind_plans', 'trigger action', next: 'minimum_action'),
    _Source('action_mind_reviews', 'learned', next: 'next_if_then')
  ],
  10: [
    _Source('act_compass_actions', 'value_direction', next: 'micro_action'),
    _Source('act_compass_reviews', 'learned', next: 'next_action')
  ],
  11: [
    _Source('second_thought_cases', 'title core_conflict'),
    _Source('second_thought_reviews', 'adjustment', next: 'next_micro_action')
  ],
  12: [
    _Source('mi_growth_actions', 'title action backup_plan'),
    _Source('mi_growth_reviews', 'done_part stuck_part',
        next: 'next_adjustment')
  ],
  14: [
    _Source('realistic_optimism_training_records', 'primary_emotion',
        next: 'five_minute_action'),
    _Source('realistic_optimism_training_actions', 'action evidence_text')
  ],
  15: [
    _Source('realistic_optimism_cases', 'title'),
    _Source('realistic_optimism_action_logs', 'note'),
    _Source('realistic_optimism_failure_reviews', 'event original_explanation')
  ],
  16: _consistency,
  17: _consistency,
  18: [
    _Source('shame_evidence', 'action identity_evidence'),
    _Source('avoidance_cycle_records', 'replacement_action',
        next: 'recovery_action')
  ],
  22: [_Source('behavior_tracking_records', 'title')],
  25: [
    _Source('will_task_execution', 'task_title'),
    _Source('will_review_entry', 'task_title', next: 'next_step')
  ],
  26: [
    _Source('goal_workshop_draft', 'vision weekly_goal', next: 'first_step'),
    _Source('goal_action_record', 'action_title_snapshot'),
    _Source('goal_action_followup', 'decision', next: 'next_step')
  ],
  36: [
    _Source('ce_sessions', 'concept scene_title'),
    _Source('ce_action_plans', 'title')
  ],
  37: [
    _Source('goal_profiles', 'goal_title', key: 'goal_id'),
    _Source('goal_action_steps', 'title minimum_standard', key: 'step_id'),
    _Source('goal_problem_nodes', 'title',
        key: 'node_id', next: 'actionable_step'),
    _Source('james_will_action_ideas', 'original_goal',
        key: 'idea_id', next: 'minimum_action'),
    _Source('change_action_cards', 'action_text completion_standard',
        key: 'card_id')
  ],
  42: [_Source('fp_learning_card', 'title body')],
  46: [
    _Source('evidence_growth_results', 'actual_outcome unexpected',
        key: 'trial_id'),
    _Source('evidence_growth_reviews', 'learning rule_update',
        key: 'trial_id', next: 'next_change_one_variable')
  ],
  47: [
    _Source('belief_mentor_experiments', 'action_text',
        next: 'minimum_version'),
    _Source('belief_mentor_evidence', 'action_text outcome_text learning_text')
  ],
  48: [
    _Source('xiangji_daily_steps', 'action_text evidence_rule',
        next: 'smaller_variant')
  ],
  49: [
    _Source('xf_action', 'title prediction'),
    _Source('xf_campaign', 'title victory_criteria')
  ],
  50: [_Source('k_item', 'title')],
  52: [_Source('be_commitment', 'text'), _Source('be_lesson', 'lesson')],
  53: [
    _Source('z_decision', 'question pred actual'),
    _Source('z_hyp', 'text', next: 'test')
  ],
  54: [
    _Source('zhixing_goals', 'title value_direction'),
    _Source('zhixing_actions', 'title'),
    _Source('zhixing_review_reports', 'summary progress_evidence')
  ],
  58: [
    _Source('vision_goal', 'title'),
    _Source('vision_woop', 'wish outcome', next: 'plan'),
    _Source('vision_sessions', 'title actual_minutes'),
    _Source('vision_hooks', 'text', next: 'next_action')
  ],
};
String _clip(Object? value, int size) {
  if (value is! String && value is! num) return '';
  final v = value.toString().trim();
  return v.length > size ? String.fromCharCodes(v.runes.take(size)) : v;
}

class OriginalChanges {
  OriginalChanges._(this._rows);
  final Map<String, OriginalResult> _rows;

  static Future<OriginalChanges> capture(
      DatabaseExecutor db, int module) async {
    final rows = <String, OriginalResult>{};
    for (final s in _sources[module] ?? const <_Source>[]) {
      try {
        final columns = (await db.rawQuery('PRAGMA table_info("${s.table}")'))
            .map((row) => row['name'])
            .toSet();
        final fields = s.names.split(' ').where(columns.contains);
        final next = columns.contains(s.next) ? s.next : null;
        if (!columns.contains(s.key) || fields.isEmpty && next == null)
          continue;
        final timestamp = const [
          'updated_at_ms',
          'updated_at',
          'created_at_ms',
          'created_at',
          'ts_ms',
          'created_ms',
          'completed_at_ms',
          'actual_at',
          'start_ts'
        ].where(columns.contains).firstOrNull;
        final result = await db.query(s.table,
            columns: [s.key, ...fields, if (next != null) next],
            where: columns.contains('deleted_at_ms')
                ? 'deleted_at_ms IS NULL'
                : null,
            orderBy:
                '${timestamp == null ? '' : '"$timestamp" DESC, '}"${s.key}" DESC',
            limit: 32);
        for (final r in result) {
          final id = _clip(r[s.key], 140);
          if (id.isEmpty) continue;
          final value = fields
              .map((key) => _clip(r[key], 260))
              .where((v) => v.isNotEmpty)
              .toSet()
              .join(' · ');
          final action = next == null ? '' : _clip(r[next], 240);
          if (value.isEmpty && action.isEmpty) continue;
          final key = '${s.table}:$id';
          rows[key] = OriginalResult(
              recordId: key,
              text: value.isEmpty ? action : _clip(value, 600),
              next: action);
        }
      } on DatabaseException {
        // Legacy schemas and optional modules may be absent. A failed read
        // must not turn old rows into "new" records.
        rows['${s.table}:*'] = const OriginalResult(text: '');
      }
    }
    return OriginalChanges._(rows);
  }

  List<OriginalResult> since(OriginalChanges before) => _rows.entries
      .where((e) {
        final old = before._rows[e.key];
        return e.value.text.isNotEmpty &&
            !before._rows.containsKey('${e.key.split(':').first}:*') &&
            (old?.text != e.value.text || old?.next != e.value.next);
      })
      .map((e) => e.value)
      .take(8)
      .toList();
}
