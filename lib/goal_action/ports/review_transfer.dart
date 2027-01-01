import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../failure_module/fp_dao.dart';
import '../../failure_module/tal/tal_ledger.dart';
import '../../failure_module/tal/tal_models.dart';
import 'contract.dart';

/// The only write-through path from a change exercise or evidence review.
/// Identifiers and the review subject come from Exchange, never the form.
class ReviewTransfer {
  ReviewTransfer(this.order)
      : ledger =
            TalLessonLedger(dao: FpDao(openDatabase: () async => order.db));

  final WorkOrder order;
  final TalLessonLedger ledger;

  static const _stale = '原复盘或试验已有变化，请重新带回最新卡片。';
  static const _active = {'continueGoal', 'adjust'};

  bool get canPlan =>
      order.operation == '35.1' &&
      order.sourceModule == 42 &&
      order.reviewLink.isNotEmpty &&
      order.sourceId.isNotEmpty &&
      _active.contains(order.fromSource('choice'));

  bool get canReport =>
      order.operation == '46.7' &&
      order.sourceModule == 35 &&
      order.reviewLink.isNotEmpty &&
      order.fromSource('reviewId').isNotEmpty &&
      order.fromSource('trialId').isNotEmpty &&
      order.fromSource('trialId') == order.sourceId;

  Future<TalRecord> _current(String id) async {
    final r = await ledger.get(id);
    if (r == null ||
        r.source != 'goal_action' ||
        r.subjectKey != order.reviewLink ||
        !_active.contains(r.choice.name)) throw StateError(_stale);
    return r;
  }

  Future<TalTrial> plan(Map<String, String> values) async {
    if (!canPlan) throw StateError(_stale);
    final trigger = values['when']?.trim() ?? '';
    if (trigger.isEmpty) throw StateError('保存到复盘卡前，请填写何时试验。');
    final action = values['change']!, check = values['check']!;
    final r = await _current(order.sourceId);
    if (r.choice.name != order.fromSource('choice') ||
        r.plan != order.sourceData['prior'] ||
        r.observed != order.sourceData['observed'] ||
        r.lesson != order.sourceData['lesson']) throw StateError(_stale);
    final previous = r.currentTrial;
    if (previous != null &&
        previous.evidence.isEmpty &&
        previous.methodId == 'personal_trial' &&
        previous.action == action &&
        previous.trigger == trigger &&
        previous.check == check) return previous;
    if (r.updatedMs != order.sourceData['updated'] ||
        (previous?.id ?? '') != order.fromSource('currentTrial'))
      throw StateError(_stale);
    try {
      final saved = await ledger.recordTrial(r.eventId,
          methodId: 'personal_trial',
          action: action,
          trigger: trigger,
          check: check,
          reason: values['prior']!);
      return saved.currentTrial!;
    } on TalCrisisException {
      throw StateError('先暂停这次试验，优先照顾安全和寻求支持。');
    }
  }

  Future<void> report(Map<String, String> values) async {
    if (!canReport) throw StateError(_stale);
    final r = await _current(order.fromSource('reviewId'));
    final t = r.currentTrial;
    if (t == null ||
        t.id != order.sourceId ||
        t.action != order.fromSource('response') ||
        t.trigger != order.fromSource('when') ||
        t.check != order.fromSource('check')) throw StateError(_stale);
    final outcome = values['feedback']!,
        status = values['status']!,
        actual = values['actual']!;
    if (status == 'NOT_DONE' && outcome != 'unclear' ||
        status == 'OBSERVING' && outcome != 'pending' ||
        status != 'OBSERVING' && outcome == 'pending' ||
        actual.trim().isEmpty) {
      throw StateError('未开始时请选择「还不清楚」，观察未结束时请选择「仍在观察」。');
    }
    // A replay after a lost response must not generate duplicate evidence.
    final id = sha256
        .convert(utf8.encode(jsonEncode(
            [order.linkId, order.attempt, t.id, actual, status, outcome])))
        .toString();
    if (t.evidence.any((e) => e['id'] == id)) return;
    if (t.evidence.isNotEmpty && t.evidence.last['outcome'] != 'pending') {
      throw StateError('这次试验已有反馈，请先核对原卡。');
    }
    try {
      await ledger.appendOutcome(r.eventId,
          trialId: t.id,
          evidenceId: id,
          actionDone: status != 'NOT_DONE',
          outcome: outcome,
          observation: actual,
          context: order.stage);
    } on TalCrisisException {
      throw StateError('先暂停这次复核，优先照顾安全和寻求支持。');
    }
  }
}
