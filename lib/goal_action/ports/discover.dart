import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../beautiful_enemy/beautiful_enemy.dart';
import '../../belief_lab/belief_mentor_models.dart';
import '../../belief_lab/belief_mentor_policies.dart';
import '../../data/dao.dart' show VisionDao;
import '../../data/emotions.dart';
import '../../diary/diary_dao.dart';
import '../../data/movie_analysis_dao.dart';
import '../../epistemic/movie_cognition.dart';
import '../../kindling/src/data/models.dart';
import '../../kindling/src/domain/controller.dart';
import '../../kindling_host/kindling_host_reminder.dart';
import '../../mental_health_checkup/mental_health_checkup_page.dart';
import '../../services/movie_analysis_service.dart';
import '../../zhixing_tree/zhixing_ai_knowledge_service.dart';
import '../../zhixing_tree/zhixing_dao.dart';
import '../../zhixing_tree/zhixing_extended_models.dart';
import '../../evidence_growth/evidence_growth_models.dart';
import '../../evidence_growth/evidence_growth_review_engine.dart';
import '../../failure_module/fp_dao.dart';
import '../../failure_module/tal/tal_ledger.dart';
import '../../failure_module/tal/tal_models.dart';
import '../../kindling/kindling.dart';
import '../../meditation_module/meditation_timer_page.dart';
import '../../mental_health_checkup/mental_health_checkup_catalog.dart';
import '../../mental_health_checkup/mental_health_checkup_repository.dart';
import '../../mental_health_checkup/mental_health_content_governance.dart';
import '../../pages/epic_image_detail_page.dart';
import '../../pages/scale_history_page.dart';
import '../../pages/apod_detail_page.dart';
import '../../pages/change_self_help_page.dart';
import '../../pages/discover_page.dart'
    show DiscoverPage, VisionFocusSessionPage;
import '../../pages/scale_detail_page.dart';
import '../../pages/scale_answer_page.dart';
import '../../pages/nasa_media_detail_page.dart';
import '../../platform/exact_alarm_permission_coordinator.dart';
import '../../self_os/self_os_engine.dart';
import '../../self_os/self_os_models.dart';
import '../../self_os/self_os_repository.dart';
import '../../services/background_music_player.dart';
import '../../services/nasa_api_service.dart';
import '../../services/open_music_service.dart';
import '../../xiangji_goal_mentor/xiangji_engine.dart';
import '../../xiangji_goal_mentor/xiangji_knowledge_repository.dart';
import '../../xiangji_goal_mentor/xiangji_models.dart';
import '../../zhaojian/src/data/models.dart';
import '../../zhaojian/src/data/zhaojian_dao.dart';
import '../../zhaojian/src/data/zhaojian_schema.dart';
import '../../zhixing_tree/zhixing_engines.dart';
import '../../zhixing_tree/zhixing_knowledge_repository.dart';
import '../../zhixing_tree/zhixing_models.dart';
import 'contract.dart';
import 'review_transfer.dart';

/// 发现之旅提供的窄接口。没有选定的记录不跨模块读取，返回也不代替验收。
Future<WorkTask?> discoverTask(WorkOrder order) async {
  if (order.operation.isNotEmpty &&
      !order.operation.startsWith('${order.module}.')) return null;
  switch (order.operation) {
    case '43.3':
      return _moodContext(order);
    case '45.6':
    case '50.3':
    case '50.4':
      return _recall(order);
    case '54.6':
      return _material(order);
    case '55.2':
      return _measurement(order);
    case '56.2':
    case '56.3':
      return _checkup(order);
    case '62.1':
    case '62.2':
      return _analysis(order);
  }
  switch (order.module) {
    case 42:
      return _reflection(order);
    case 43:
      return _mood(order);
    case 44:
      return _diary(order);
    case 45:
      return _selfObservation(order);
    case 46:
      return _evidence(order);
    case 47:
      return _belief(order);
    case 48:
      return _mentor(order);
    case 50:
      return _kindling(order);
    case 52:
      return _commitment(order);
    case 53:
      return _prediction(order);
    case 54:
      return _tree(order);
    case 55:
      return _selfHelp(order);
    case 56:
      return _course(order);
    case 57:
      return _scale(order);
    case 58:
      return _focus(order);
    case 59:
      return _meditate(order);
    case 60:
      return _alarm(order);
    case 61:
      return _music(order);
    case 62:
      return _movie(order);
    case 63:
      return _space(order);
    default:
      return null;
  }
}

String _action(WorkOrder o) => o.action.isEmpty ? o.goal : o.action;
String _id(WorkOrder o) => o.previous?.recordId ?? '';
BuildContext _context(WorkOrder o) {
  final context = o.context;
  if (context == null || !context.mounted)
    throw StateError('当前任务已关闭，请从知行重新进入。');
  return context;
}

/// Private choices are deliberately made *after* the user has entered the
/// relevant flow. Null means back/cancel, never "confirm first suggestion".
Future<String?> _choose(WorkOrder o, String title, Map<String, String> items) {
  if (items.isEmpty) throw StateError('暂时没有可选内容。');
  return showDialog<String>(
    context: _context(o),
    builder: (ctx) => SimpleDialog(
      title: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .32),
          child: SingleChildScrollView(child: Text(title))),
      children: [
        for (final item in items.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, item.key),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(item.value)),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消，不带回'),
        ),
      ],
    ),
  );
}

const _pace = {
  'continue': '按原计划继续',
  'reduce': '缩小下一步',
  'rest': '暂时休息，稍后再决定',
};

Future<WorkResult?> _returnPace(WorkOrder o) async {
  final key = await _choose(o, '回到「${_action(o)}」\n仅带回你选择的安排', _pace);
  return key == null ? null : WorkResult(text: _pace[key]!, kind: 'recovery');
}

WorkTask _reflection(WorkOrder o) {
  final ledger = TalLessonLedger(dao: FpDao(openDatabase: () async => o.db));
  final previous = _id(o);
  final subject =
      o.linkId.isEmpty ? DateTime.now().microsecondsSinceEpoch : o.linkId;
  final event = previous.isNotEmpty
      ? previous
      : 'journey:$subject${o.attempt.isEmpty ? "" : ":${o.attempt}"}';
  final prior = o.fromSource('prior');
  final prediction = o.fromSource('prediction');
  final check = prediction.isEmpty ? o.proof : prediction;
  final change = o.sourceModule == 46 ? o.fromSource('change') : '';
  WorkResult result(TalRecord r) => WorkResult(
        recordId: r.eventId,
        kind: 'review',
        text:
            '${r.observed}｜${r.choice.label}${r.lesson.isEmpty ? "" : " · ${r.lesson}"}',
        next: [TalChoice.continueGoal, TalChoice.adjust].contains(r.choice)
            ? r.currentTrial?.action ?? ''
            : '',
        data: {
          'state': r.state.code,
          'card': r.cardId,
          'attempt': o.attempt,
          'choice': r.choice.name,
          'updated': r.updatedMs,
          'prior': r.plan,
          'observed': r.observed,
          'lesson': r.lesson,
          'check': r.currentTrial?.check ?? check,
          'currentTrial': r.currentTrial?.id ?? '',
          if ([TalChoice.continueGoal, TalChoice.adjust].contains(r.choice))
            'change': r.currentTrial?.action ?? r.lesson,
        },
      );
  if (previous.isNotEmpty) {
    return WorkTask(
        title: '复核原复盘卡',
        description: '只读取与本次行动关联的卡片，带回最新观察、选择和试验。',
        fields: const [],
        submit: (_) async {
          final r = await ledger.get(event);
          if (r == null ||
              r.source != 'goal_action' ||
              r.subjectKey != o.linkId) throw StateError('原复盘已删除或变更，无法再次引用。');
          return result(r);
        });
  }
  return WorkTask(
    title: '记录本次尝试并复盘',
    description: '把本次计划与观察保存到失败复盘卡，自己的判断可暂留空。不会自动把目标标为失败。',
    writes: true,
    button: '存入复盘并带回',
    fields: [
      WorkField('plan', '原计划', initial: prior.isEmpty ? _action(o) : prior),
      WorkField('actual', '实际发生了什么', initial: o.fact),
      WorkField('lesson', '哪些经验值得再验证', initial: change, required: false),
      WorkField('choice', '我现在的选择',
          options: {for (final c in TalChoice.values) c.name: c.label}),
    ],
    submit: (v) async {
      final choice = TalChoice.values.byName(v['choice']!);
      try {
        final existing = await ledger.get(event);
        if (existing != null) {
          if (existing.subjectKey != o.linkId ||
              existing.source != 'goal_action' ||
              existing.plan != v['plan'] ||
              existing.observed != v['actual'] ||
              existing.choice != choice ||
              existing.lesson != (v['lesson'] ?? '')) {
            throw StateError('这次尝试的复盘已有变化，请返回核对原卡。');
          }
          return result(existing);
        }
        if (SafetyValve.isCrisis(v['lesson'] ?? ''))
          throw const TalCrisisException();
        await ledger.captureManualEvent(
            eventId: event,
            subjectKey: o.linkId,
            source: 'goal_action',
            plan: v['plan']!,
            observed: v['actual']!,
            confirmed: true);
        return result(await ledger.saveDraft(event,
            plan: v['plan']!,
            observed: v['actual']!,
            reflection: {'lessons': v['lesson'] ?? ''},
            choice: choice));
      } on TalCrisisException {
        throw StateError('先暂停这次复盘，优先照顾安全和寻求支持。');
      }
    },
  );
}

WorkTask _mood(WorkOrder o) => WorkTask(
    title: '记录行动时的心情',
    description: '情绪和当时的行为只写入心情模块。知行只收到你选择的安排，不读取自尊分值或既往心情。',
    button: '记录心情，只带回安排',
    writes: true,
    fields: [
      WorkField('behavior', '当时在做什么', initial: _action(o)),
      WorkField('emoji', '此刻感受', options: {
        for (final e in unicornEmotions.indexed)
          '${e.$1}': '${e.$2.char} ${e.$2.name}'
      }),
      const WorkField('pace', '希望怎样继续', options: _pace),
    ],
    submit: (v) async {
      final emoji = unicornEmotions[int.parse(v['emoji']!)];
      final behavior = v['behavior']!;
      if (behavior.length > 500) throw StateError('行为描述请控制在 500 字内。');
      final id = await EmotionDao().insert(
          database: o.db,
          emojiChar: emoji.char,
          emojiName: emoji.name,
          emojiTags: emoji.tags,
          behavior: behavior,
          triggerEvent: '',
          thought: '',
          type: '');
      return WorkResult(
          kind: 'recovery', text: _pace[v['pace']]!, recordId: '$id');
    });

WorkTask _diary(WorkOrder o) {
  final link = o.operation == '44.2', write = o.operation == '44.3';
  return WorkTask(
    title: write
        ? '保存个人叙述'
        : link
            ? '管理日记的私密关联'
            : '解锁后选摘日记',
    description: write
        ? '解锁后再写正文。知行只带回已保存的提示。需要分享时另行选摘，不自动发给 AI。'
        : link
            ? '在日记中添加或移除本次行动专用的匿名标签。知行只带回关联状态。'
            : '先验证日记访问权限，再选一本日记中的一条。只有手选并确认的摘录会复制到「${_action(o)}」，取消不带回任何文字。',
    button: write
        ? '解锁并写入日记'
        : link
            ? '解锁并选择日记'
            : '解锁并选择摘录',
    writes: link || write,
    fields: const [],
    submit: (_) async {
      if (!await DiscoverPage.unlockDiary(_context(o))) return null;
      final dao = DiaryDao();
      await dao.ensureSchema();
      final books = await dao.listNotebooks();
      if (books.isEmpty && !write) throw StateError('还没有日记本。');
      if (write) return _writeEntry(o, dao, books);
      final book =
          await _choose(o, '选择日记本', {for (final b in books) '${b.id}': b.name});
      if (book == null) return null;
      // No full-text scan and no diary body in the route arguments or receipt.
      int page = 0;
      String? chosen;
      do {
        final rows = await o.db.query('entries',
            columns: ['id', 'entry_time', 'preview'],
            where: 'notebook_id=?',
            whereArgs: [int.parse(book)],
            orderBy: 'entry_time DESC,id DESC',
            offset: page * 20,
            limit: 21);
        if (rows.isEmpty) throw StateError('这本日记中暂无记录。');
        chosen = await _choose(o, '选择一条日记', {
          for (final r in rows.take(20))
            '${r["id"]}':
                '${DateTime.fromMillisecondsSinceEpoch(r["entry_time"] as int).toString().substring(0, 16)} · ${r["preview"]}',
          if (page > 0) 'newer': '上一页',
          if (rows.length > 20) 'older': '下一页'
        });
        if (chosen == 'newer') page--;
        if (chosen == 'older') page++;
      } while (chosen == 'older' || chosen == 'newer');
      if (chosen == null) return null;
      if (link) return _tag(o, int.parse(chosen), int.parse(book));
      final entry = await dao.getEntry(int.parse(chosen));
      if (entry == null || entry.notebookId.toString() != book)
        throw StateError('这条日记已变动，请重新选择。');
      final text = await showDialog<String>(
        context: _context(o),
        builder: (ctx) => _Excerpt(text: entry.content, action: _action(o)),
      );
      return text == null ? null : WorkResult(text: text, recordId: chosen);
    },
  );
}

class _Excerpt extends StatefulWidget {
  const _Excerpt({required this.text, required this.action});
  final String text, action;
  @override
  State<_Excerpt> createState() => _ExcerptState();
}

class _ExcerptState extends State<_Excerpt> {
  String selection = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('长按选择一段，最多 300 字'),
        content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
                child: SelectableText(widget.text,
                    onSelectionChanged: (s, _) => setState(() => selection =
                        s.isValid ? s.textInside(widget.text).trim() : '')))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
              onPressed: selection.isEmpty || selection.length > 300
                  ? null
                  : () async {
                      final text = selection;
                      final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                                title: Text('只将这段话复制到「${widget.action}」？'),
                                content:
                                    SingleChildScrollView(child: Text(text)),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('重选')),
                                  FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('确认复制')),
                                ],
                              ));
                      if (ok == true && context.mounted)
                        Navigator.pop(context, text);
                    },
              child: Text('预览摘录（${selection.length}）')),
        ],
      );
}

WorkTask _selfObservation(WorkOrder o) {
  final previous = _id(o);
  return WorkTask(
    title: previous.isEmpty ? '建立自我观察课题' : '复核自我观察课题',
    description: '联动成为自己的课题库与下一步建议。只带回课题、选择的阻力和下一步，不读取其他经历。',
    writes: previous.isEmpty,
    fields: previous.isEmpty
        ? [
            WorkField('question', '我想弄清的问题',
                initial: '为了${o.goal}，是什么影响我${_action(o)}？'),
            const WorkField('blocker', '可能的阻力', options: selfOsBlockers),
            const WorkField('time', '观察时点',
                options: {'before': '行动前', 'after': '行动后'}),
          ]
        : const [],
    submit: (v) async {
      final repository = SelfOsRepository();
      final id = previous.isNotEmpty
          ? previous
          : o.linkId.isEmpty
              ? selfOsId()
              : 'journey:${o.linkId}';
      var item = await repository.loadCase(id);
      if (item == null) {
        if (previous.isNotEmpty) throw StateError('原课题已删除，请勿继续引用。');
        item = SelfOsCase(
            id: id,
            problem: v['question']!,
            retrospective: v['time'] == 'after')
          ..blocker = v['blocker']!;
        await repository.saveCase(item);
      }
      final next = SelfOsEngineService.next(item);
      return WorkResult(
          recordId: item.id,
          text:
              '${item.problem} · ${selfOsBlockers[item.blocker] ?? item.blocker}。${next.reason}',
          next: next.engine.question,
          data: {'revision': item.storageRevision});
    },
  );
}

WorkTask _evidence(WorkOrder o) {
  final transfer = ReviewTransfer(o);
  final linked = transfer.canReport;
  final testing = o.sourceModule == 35;
  final check = o.fromSource('check');
  final prior = testing ? o.fromSource('response') : o.fromSource('prior');
  final action = prior.isEmpty ? _action(o) : prior;
  return WorkTask(
    writes: linked,
    title: '对照预期复核尝试',
    description: linked
        ? '试验 · ${o.fromSource("when")}，$action。请记录这一次实际看到了什么。核对预期和判断是否有帮助是两件事，只有你选择后才更新原复盘卡。'
        : '调用证据成长的本地复盘引擎。未开始、仍在观察与出现反证分别处理，不自动终止目标。',
    fields: [
      WorkField('prediction', '原来预计会看到什么',
          initial: check.isNotEmpty
              ? check
              : o.proof.isEmpty
                  ? o.standard
                  : o.proof),
      WorkField('actual', '已观察到的事实',
          initial: o.sourceModule == 35 && o.operation != '46.7' ? '' : o.fact),
      const WorkField('status', '这次发生了什么', options: {
        'NOT_DONE': '未开始或中止',
        'OBSERVING': '已行动，仍在观察',
        'supported': '结果支持预期',
        'refuted': '结果与预期不符',
        'unclear': '结果尚不能说明问题'
      }),
      const WorkField('safe', '当前做法可撤回且能保留下一轮机会吗',
          options: {'yes': '可以', 'no': '不可以'}),
      const WorkField('change', '若要调整，只改哪个条件', required: false),
      const WorkField('feedback', '这次对目标有帮助吗', initial: 'unclear', options: {
        'helped': '有帮助',
        'not_helped': '没有帮助',
        'unclear': '还不清楚',
        'pending': '仍在观察'
      }),
      if (linked)
        const WorkField('recordFeedback', '记录去向',
            initial: 'no', options: {'no': '只带回知行', 'yes': '把本次观察和效果写回原复盘卡'}),
    ],
    submit: (v) async {
      final status = v['status']!, actual = v['actual']!;
      final safe = v['safe'] == 'yes',
          now = DateTime.now().millisecondsSinceEpoch;
      final trial = RealityTrial(
        id: o.linkId,
        status: 'REVIEWED',
        rawInput: o.goal,
        facts: [actual],
        primaryModule: GrowthModule.review,
        secondaryModules: const [GrowthModule.action],
        nodeIds: const [],
        evidenceLevel: 'SELF_REPORT',
        inference: '',
        operator: 'REVIEW',
        actionInstruction: action,
        completionDefinition: o.standard,
        prediction: v['prediction']!,
        probability: 0.5,
        reviewAtMs: now,
        riskGate: safe ? 'PASS' : 'STOP',
        stretchLevel: '',
        reversible: safe,
        nextRoundPreserved: safe,
        createdAtMs: now,
        updatedAtMs: now,
        didAction: status != 'NOT_DONE',
        actualOutcome: actual,
        resultStatus: switch (status) {
          'NOT_DONE' || 'OBSERVING' => status,
          _ => 'DONE'
        },
        operatorInputs: {
          'decision_evidence': actual,
          'hypothesis_support': status,
          'proposed_change': v['change'] ?? '',
          if (v['feedback'] == 'helped') 'outcome_helpful': 'true',
          if (v['feedback'] == 'not_helped') 'outcome_helpful': 'false',
        },
      );
      final review = const EvidenceGrowthReviewEngine().review(trial);
      final save = v['recordFeedback'] == 'yes';
      if (save) await transfer.report(v);
      final stop = const {'EXIT', 'OBSERVE'}.contains(review.decision);
      return WorkResult(
          kind: 'review',
          text: '预期「${trial.prediction}」；实际「$actual」。${review.learning}',
          next: stop ? '' : review.nextChangeOneVariable,
          data: {
            'decision': review.decision,
            'status': status,
            'prediction': trial.prediction,
            'observed': actual,
            'prior': action,
            // A test of a new method is distinct from the attempt that
            // prompted it, even if the user kept the same action.
            'attempt': testing ? '' : o.attempt,
            'feedback': v['feedback'] ?? 'unclear',
            'check': trial.prediction,
            if (!stop) 'change': v['change'] ?? '',
            if (linked) ...{
              'reviewId': o.fromSource('reviewId'),
              'trialId': o.sourceId,
              'feedbackSaved': save,
            }
          });
    },
  );
}

WorkTask _belief(WorkOrder o) => WorkTask(
      title: '核查信念实验',
      description: '用信念导师的本地规则检查绝对化判断和实验难度。原判断不保存，带回可验证的动作及备用办法。',
      fields: [
        WorkField('thought', '想检验的判断',
            initial:
                o.sourceModule == 33 && o.fromSource('prediction').isNotEmpty
                    ? o.fromSource('prediction')
                    : o.need),
        WorkField('action', '可观察的实验动作',
            initial: o.sourceModule == 33 && o.fromSource('change').isNotEmpty
                ? o.fromSource('change')
                : _action(o)),
        WorkField('min', '最小版本', initial: o.sourceModule == 33 ? '' : o.first),
        const WorkField('backup', '条件不足时的备用动作'),
        const WorkField('difficulty', '难度（1–10）', lines: 1),
        const WorkField('chance', '自己估计的完成机会（0–100）', lines: 1)
      ],
      submit: (v) async {
        final safety = BeliefMentorSafetyPolicy.assess(v.values.join(' '));
        if (safety.blocksNormalFlow) throw StateError(safety.message);
        final draft = BeliefMentorExperimentDraft(
            action: v['action']!,
            minimumVersion: v['min']!,
            fallbackAction: v['backup']!,
            difficulty: int.tryParse(v['difficulty']!) ?? -1,
            completionProbability: int.tryParse(v['chance']!) ?? -1,
            rationale: v['thought']!);
        final errors = BeliefMentorExperimentPolicy.validate(draft);
        if (errors.isNotEmpty) throw StateError(errors.join('，'));
        final signals =
            BeliefMentorCognitivePatternPolicy.detect(draft.rationale);
        final shrink = BeliefMentorExperimentPolicy.shouldShrink(
            draft.completionProbability);
        final check = signals.isEmpty
            ? '先用一次行动收集证据'
            : '可核对的表达倾向：${signals.map((s) => s.label).join('、')}';
        return WorkResult(
            kind: 'first',
            text:
                '$check。${shrink ? "建议先试最小版本。" : ""}备用：${draft.fallbackAction}',
            next: shrink ? draft.minimumVersion : draft.action);
      },
    );

WorkTask _mentor(WorkOrder o) => WorkTask(
      title: '缩小或替换当前步骤',
      description: '向己用本地知识库生成一步草稿，只带回你选的版本和验收依据，不激活旧目标。',
      fields: [
        WorkField('task', '这次要推进的具体事项',
            initial: const {35, 42, 46}.contains(o.sourceModule) &&
                    o.fromSource('change').isNotEmpty
                ? o.fromSource('change')
                : _action(o)),
        WorkField('mode', '要试哪种方式',
            initial: o.operation == '48.6' ? 'alternative' : 'shrink',
            options: const {
              'shrink': '缩小一步',
              'alternative': '改为澄清关键问题',
              'first': '生成第一步'
            }),
      ],
      submit: (v) async {
        final engine = XiangjiGoalMentorEngine();
        final catalog = await XiangjiKnowledgeRepository().load();
        final draft = engine.buildDraft(v['task']!, catalog);
        final step = switch (v['mode']) {
          'alternative' => engine.alternativeStep(
              XiangjiGoal.fromJoinedRow({'original_text': v['task']}),
              draft.step),
          'shrink' => engine.shrinkStep(draft.step),
          _ => draft.step,
        };
        return WorkResult(
            kind: 'first',
            text:
                '${step.triggerContext} ${step.minimumDone} ${step.evidenceRule}',
            next: step.actionText,
            data: {'source': step.sourceSystemId});
      },
    );

WorkTask _kindling(WorkOrder o) => WorkTask(
      title: '从经历提取火种',
      description:
          '围绕「${_action(o)}」重新找动力。只在本机切分你本次输入的经历，不查旧账或已释放的条目。只有选中的一句会带回。',
      fields: const [
        WorkField('memory', '过去什么经历让你愿意再试一次',
            hint: '每句 2–40 字，用换行或句号分隔', lines: 4)
      ],
      button: '本地提取并选择',
      submit: (v) async {
        final candidates = await const LocalOracle()
            .extractCandidates({'memory': v['memory']!});
        if (candidates.isEmpty) throw StateError('请把经历分成 2–40 字的短句。');
        final selected =
            await _choose(o, '只带回你愿意保留的一句', {for (final s in candidates) s: s});
        return selected == null ? null : WorkResult(text: selected);
      },
    );

WorkTask _commitment(WorkOrder o) {
  final id = int.tryParse(_id(o));
  return WorkTask(
    title: id == null ? '登记一项自愿承诺' : '核对原承诺的最新状态',
    description: id == null
        ? '写入美丽的敌人的承诺簿。到期可能在原模块中被提醒。不会开启质疑、刺激或赌注。'
        : '只核对这条承诺，不重建，不将承诺兑现视为整个目标达成。',
    writes: id == null,
    button: id == null ? '我愿意登记这项承诺' : '带回最新状态',
    fields: id == null
        ? [
            WorkField('promise', '我愿意承诺的动作', initial: _action(o)),
            WorkField('due', '可选截止时间',
                initial: o.date.isEmpty || o.time.isEmpty
                    ? ''
                    : '${o.date} ${o.time}',
                hint: '年-月-日 时:分，空白则不设截止',
                lines: 1,
                required: false),
          ]
        : const [],
    submit: (v) async {
      final dao = EnemyDao(o.db);
      int? key = id;
      if (key == null) {
        final promise = v['promise']!, date = v['due']?.trim() ?? '';
        if (SafetyValve.shouldMute(promise))
          throw StateError('这次不启用挑战，请先照顾自己的需要。');
        final deadline = DateTime.tryParse(date);
        if (date.isNotEmpty &&
            (deadline == null ||
                !deadline.isAfter(DateTime.now()) ||
                deadline.toString().substring(0, 16) != date)) {
          throw StateError('请填未来的日期和时间，例如 2030-06-01 09:30，或留空。');
        }
        await EnemySchema.createAll(o.db);
        key = await dao.insertCommitment(
            text: promise,
            createdMs: DateTime.now().millisecondsSinceEpoch,
            dueMs: deadline?.millisecondsSinceEpoch,
            origin: 'goal_action');
      }
      final row = await dao.commitment(key);
      if (row == null ||
          row.origin != 'goal_action' ||
          (id != null && o.previous?.data['created'] != row.createdMs)) {
        throw StateError('原承诺不存在或已变更，无法继续引用。');
      }
      final label = const {
            'open': '待兑现',
            'proposed': '待确认',
            'declined': '未采纳',
            'done': '原模块已记录兑现',
            'missed': '未兑现',
            'excused': '已豁免'
          }[row.status] ??
          '待核实';
      return WorkResult(
          recordId: '$key',
          kind: 'plan',
          text:
              '${row.text} · $label${row.dueMs == null ? "" : " · 截止 ${DateTime.fromMillisecondsSinceEpoch(row.dueMs!).toString().substring(0, 16)}"}',
          data: {'state': row.status, 'created': row.createdMs});
    },
  );
}

WorkTask _prediction(WorkOrder o) {
  final id = int.tryParse(_id(o));
  return WorkTask(
    title: id == null ? '封存行动预测' : '核对已封存的预测',
    description: id == null
        ? '只在照见中封存自己的选择预测。结果由你事后揭晓，知行不会提前判定。'
        : '仅读回这一条预测和已由你揭晓的结果，封存内容不会被修改。',
    writes: id == null,
    button: id == null ? '写入照见并带回' : '读取封存状态',
    fields: id == null
        ? [
            WorkField('question', '面对什么选择', initial: o.goal),
            WorkField('a', '选项 A', initial: _action(o)),
            const WorkField('b', '选项 B'),
            const WorkField('prediction', '预计自己会选',
                options: {'a': 'A', 'b': 'B'}),
            const WorkField('weight', '预测把握（虚拟筹码）',
                options: {'1': '1', '2': '2', '3': '3', '4': '4', '5': '5'}),
            WorkField('condition', '在什么条件下检验',
                initial: o.need, required: false),
          ]
        : const [],
    submit: (v) async {
      final dao = ZhaojianDao(o.db);
      int? key = id;
      if (key == null) {
        if (v['a']!.trim() == v['b']!.trim()) throw StateError('两个选项需要有不同之处。');
        await ZhaojianSchema.createAll(o.db);
        key = await dao.insertDecision(ZDecision(
            question: v['question']!,
            optionA: v['a']!,
            optionB: v['b']!,
            condition: v['condition'] ?? '',
            pred: v['prediction']!,
            stake: int.parse(v['weight']!),
            sealedAt: DateTime.now()));
      }
      final entry = await dao.findDecision(key);
      if (entry == null ||
          (id != null &&
              o.previous?.data['sealed'] !=
                  entry.sealedAt.millisecondsSinceEpoch)) {
        throw StateError('原预测已变更或不存在。');
      }
      final prediction = entry.pred == 'a' ? entry.optionA : entry.optionB;
      final status = entry.revealed
          ? (entry.hit ? '已揭晓，符合预期' : '已揭晓，与预期不同')
          : '已封存，等待现实结果';
      return WorkResult(
          kind: entry.revealed ? 'review' : 'insight',
          recordId: '$key',
          text: '预计选择「$prediction」 · $status',
          data: {
            'sealed': entry.sealedAt.millisecondsSinceEpoch,
            'revealed': entry.revealed
          });
    },
  );
}

WorkTask _tree(WorkOrder o) => WorkTask(
      title: '按障碍匹配知行练习',
      description: '知行树根据当下条件分析阻力并匹配本地练习。可只取降低负荷版，奖励不计入目标证据。',
      fields: [
        WorkField('task', '这次要做的事', initial: _action(o)),
        WorkField('event', '最近在哪一步卡住',
            initial: o.need.isEmpty ? o.fact : o.need),
        const WorkField('blocker', '最接近的阻力', options: {
          'how': '不知道做法',
          'time': '时间不足',
          'tools': '工具不齐',
          'support': '缺少他人支持',
          'mood': '想等状态好一点',
          'other': '其他或不确定'
        }),
        const WorkField('minutes', '这次可用多少分钟', initial: '5', lines: 1),
        WorkField('load', '要带回的版本',
            initial: o.operation == '54.4' ? 'lower' : 'normal',
            options: const {'lower': '降低负荷', 'normal': '常规练习'}),
      ],
      submit: (v) async {
        final minutes = int.tryParse(v['minutes']!) ?? 0;
        if (minutes < 1 || minutes > 1440)
          throw StateError('可用时间请填写 1–1440 分钟。');
        final block = v['blocker'];
        final input = ZxSituationInput(
            goalTitle: o.goal,
            recentEvent: v['event']!,
            targetBehavior: v['task']!,
            availableMinutes: minutes,
            hasTime: block != 'time',
            hasTools: block != 'tools',
            knowsHow: block != 'how',
            hasSupport: block != 'support',
            waitingForMood: block == 'mood');
        final diagnosis = const ZxBehaviourDiagnoser().diagnose(input);
        if (!diagnosis.safety.actionAllowed ||
            diagnosis.safety.requiresSecondConfirmation) {
          return WorkResult(
              kind: 'recovery', text: diagnosis.safety.safeNextStep);
        }
        final knowledge = ZxKnowledgeRepository();
        await knowledge.load();
        final match = const ZxThinkerMatcher().match(
            input: input, diagnosis: diagnosis, lenses: knowledge.lenses);
        final action = const ZxActionGenerator()
            .generate(input: input, diagnosis: diagnosis, match: match);
        if (action == null) throw StateError('当前情境不适合生成练习。');
        return WorkResult(
            kind: 'first',
            text:
                '可能的阻力：${action.primaryBarrier.label}。${action.reviewQuestion} 参考：${match.primary.thinker}',
            next: v['load'] == 'lower' ? action.lowerLoadAlternative : action.mainAction,
            data: {
              'source': action.primaryLensId,
              'barrier': action.primaryBarrier.key
            });
      },
    );

WorkTask _selfHelp(WorkOrder o) => WorkTask(
      title: '选择承受区间与练习',
      description: '只在本地显示你主动选取的分区练习，不启用摄像头、不做测量或诊断。只带回你之后选择的安排。',
      fields: const [
        WorkField('zone', '想查看哪个区间的练习', options: {
          '舒适区': '舒适区 · 小挑战',
          '学习区': '学习区 · 专注与恢复',
          '恐慌区': '恐慌区 · 先缓下来'
        })
      ],
      button: '查看本区练习',
      submit: (v) async {
        final advice = ChangeSelfHelpPage.zoneAdvice(v['zone']!);
        final selected = await _choose(o, '$advice\n\n只带回下面选择的安排', _pace);
        return selected == null
            ? null
            : WorkResult(kind: 'recovery', text: _pace[selected]!);
      },
    );

WorkTask _course(WorkOrder o) => WorkTask(
      title: '选取幸福课行动练习',
      description: '只从幸福课的正式发布库选择练习，不读取个人报告、题目回答或分数。不选练习也可以返回原行动。',
      fields: const [],
      button: '查看已发布的行为练习',
      submit: (_) async {
        final seed = await MentalHealthCheckupCatalog.load();
        final repository = MentalHealthCheckupRepository();
        final indicators = await repository.loadIndicatorCandidates();
        final content = await repository.loadContentCandidates(stages: const {
          CheckupCandidateStage.official,
          CheckupCandidateStage.retired,
        });
        final tasks = seed
            .withGovernedIndicators(indicators)
            .withPublishedContent(content)
            .publishedBehaviorTasks;
        if (tasks.isEmpty) {
          final key = await _choose(o, '本机还没有通过审核的练习。可只选择希望继续了解的课程主题，暂不安排练习。', {
            for (final lesson in seed.prescriptions)
              lesson.id: '第 ${lesson.lecture} 讲 · ${lesson.theme}',
          });
          if (key == null) return null;
          final lesson =
              seed.prescriptions.firstWhere((item) => item.id == key);
          return WorkResult(
              text: '待了解的课程主题：第 ${lesson.lecture} 讲 · ${lesson.theme}。本次未安排练习。',
              data: {'lecture': lesson.lecture});
        }
        final selected = await _choose(o, '选择一项已发布的练习',
            {for (final item in tasks) item.candidateId: item.content});
        if (selected == null) return null;
        final task = tasks.firstWhere((e) => e.candidateId == selected);
        final option =
            await _choose(o, '${task.safetyRule}\n\n带回「${_action(o)}」的版本', {
          'full': task.content,
          if (task.smallerVersion.isNotEmpty) 'small': task.smallerVersion,
        });
        if (option == null) return null;
        return WorkResult(
            kind: 'first',
            recordId: selected,
            text: '幸福课自选练习 · ${task.safetyRule}',
            next: option == 'small' ? task.smallerVersion : task.content,
            data: {'version': task.version});
      },
    );

WorkTask _scale(WorkOrder o) {
  final history = o.operation == '57.3', answer = o.operation == '57.2';
  return WorkTask(
    title: history
        ? '独立查看指定量表历史'
        : answer
            ? '独立答题和本地计分'
            : '独立查看指定量表',
    description:
        '选择量表后直接进入${history ? "历史" : answer ? "本地答题与计分" : "详情与答题"}。评估过程与结果保留在量表模块，返回知行时只询问本人希望的安排。',
    fields: const [],
    button: '选择量表',
    submit: (_) async {
      final scales = await o.db.query('scales', orderBy: 'name');
      if (scales.isEmpty) throw StateError('还没有可用的量表，需先在原应用设置中导入。');
      final selected = await _choose(o, '选择独立查看的量表', {
        for (final scale in scales)
          '${scale['id']}': '${scale['name']} ${scale['version'] ?? ''}'
      });
      if (selected == null) return null;
      final scale = scales.firstWhere((e) => '${e['id']}' == selected);
      await Navigator.of(_context(o)).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => history
            ? ScaleHistoryPage(
                scaleId: int.parse(selected),
                userId: 'default_user',
                scaleName: scale['name'].toString())
            : answer
                ? ScaleAnswerPage(
                    scaleId: int.parse(selected),
                    scaleName: scale['name'].toString(),
                    userId: 'default_user',
                    fromJourney: true)
                : ScaleDetailPage(
                    scale: scale, userId: 'default_user', fromJourney: true),
      ));
      return _returnPace(o);
    },
  );
}

WorkTask _focus(WorkOrder o) {
  final linked = _id(o);
  return WorkTask(
    title: o.operation == '58.6'
        ? '核对这次专注的时长'
        : linked.isEmpty
            ? '为当前行动开始专注'
            : '继续或核对上一次专注',
    description: '进入愿景与目标的专注计时。已结束时只带回投入时间，不读取心情、反思或认定任务完成。',
    fields: linked.isEmpty && o.operation != '58.6'
        ? [
            WorkField('task', '专注事项', initial: _action(o)),
            const WorkField('minutes', '时长（分钟）', initial: '25', lines: 1),
          ]
        : const [],
    writes: true,
    button: linked.isEmpty && o.operation != '58.6' ? '开始专注' : '核对专注记录',
    submit: (v) async {
      final dao = VisionDao();
      String id = linked;
      if (id.isEmpty) {
        if (o.operation == '58.6') throw StateError('当前行动尚无关联专注，请先开始专注。');
        final minutes = int.tryParse(v['minutes']!) ?? 0;
        if (minutes < 1 || minutes > 180) throw StateError('时长需在 1 至 180 分钟内。');
        _context(o);
        id = await dao.startSession(title: v['task']!, plannedMinutes: minutes);
      }
      var row = await dao.getSessionById(id);
      if (row == null) throw StateError('找不到关联的专注记录。');
      if (row['state'] != 'finished') {
        final page = VisionFocusSessionPage(
            sessionId: id,
            taskTitle: row['title'].toString(),
            plannedMinutes: row['planned_minutes'] as int,
            linkedGoal: o.goal);
        await Navigator.of(_context(o))
            .push<void>(MaterialPageRoute(builder: (_) => page));
        row = await dao.getSessionById(id);
        if (row == null) throw StateError('专注记录已删除。');
      }
      final finished = row['state'] == 'finished';
      return WorkResult(
          recordId: id,
          kind: finished ? 'fact' : 'plan',
          text: finished
              ? '本次专注记录为 ${row['actual_minutes']} 分钟。还需核实行动产物。'
              : '专注${row['state'] == 'paused' ? '已暂停' : '仍在计时'}，可再次打开继续。',
          data: {
            'state': row['state'],
            if (finished) 'minutes': row['actual_minutes']
          });
    },
  );
}

WorkTask _meditate(WorkOrder o) => WorkTask(
      title: '选择冥想练习',
      description: '进入无引导冥想计时器。练习记录保留在生理赋能，返回后只带回你对当前行动的安排。',
      button: '选择练习时长',
      fields: const [],
      submit: (_) async {
        final saved = await Navigator.of(_context(o)).push<bool>(
            MaterialPageRoute(builder: (_) => const MeditationTimerPage()));
        if (saved != true) return null;
        return _returnPace(o);
      },
    );

// Uses the same native scheduler and authoritative alarm list as VoiceAlarmPage.
// Its alarms repeat; hence no implicit activation, no one-off wording and no
// substitution of a task title in a public, spoken lock-screen message.
const _alarmChannel = MethodChannel('com.example.quote_app/voice_alarm');
Future<List<Map<String, dynamic>>> _alarms() async {
  final raw = await _alarmChannel.invokeMethod<String>('listAlarms');
  if (raw == null || raw.isEmpty) throw StateError('系统未返回闹钟清单，已停止操作。');
  return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
}

int _androidAlarmId(String key) {
  var hash = 0;
  for (final unit in key.codeUnits) {
    hash = (hash * 31 + unit) & 0x3fffffff;
  }
  return 974100 + hash % 400000;
}

WorkTask _alarm(WorkOrder o) {
  final prior = _id(o);
  final onlyCancel = o.operation == '60.5';
  return WorkTask(
    title: onlyCancel ? '取消本次行动的闹钟' : '为本次行动设置闹钟',
    description: '原语音闹钟按每天重复，会在锁屏朗读。只提交你确认的提示语，不包含目标正文。取消仅影响这一条关联闹钟。',
    fields: onlyCancel
        ? const []
        : [
            WorkField('mode', '要执行的操作', options: {
              'daily': '同意每天重复，直到我取消',
              if (prior.isNotEmpty) 'cancel': '取消此行动的闹钟',
            }),
            WorkField('time', '每日时刻（24 小时制）',
                hint: '08:30', lines: 1, initial: o.time, required: false),
            WorkField('text', '锁屏朗读文字',
                initial: o.sourceModule == 38 && o.sourceData['line'] is String
                    ? o.sourceData['line'] as String
                    : '到约定的行动时间了。',
                required: false),
          ],
    button: onlyCancel ? '只取消本次闹钟' : '核对设置',
    writes: true,
    submit: (v) async {
      final cancel = onlyCancel || v['mode'] == 'cancel';
      if (cancel && prior.isEmpty) throw StateError('当前行动没有已关联的闹钟。');
      final time = v['time'] ?? '', text = v['text']?.trim() ?? '';
      final selected = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(time);
      if (!cancel) {
        if (v['mode'] != 'daily' || selected == null || text.isEmpty)
          throw StateError('请明确同意每天重复，并填写时刻（如 08:30）和提示语。');
        if (text.length > 120) throw StateError('叮嘱请控制在 120 字以内。');
      }
      final confirmed = await _choose(
          o,
          cancel ? '确认只取消当前行动的语音闹钟？' : '每天 $time 锁屏朗读\n「$text」\n直到手动取消，确认设置吗？',
          {'yes': cancel ? '确认取消这条闹钟' : '确认每天重复'});
      if (confirmed == null) return null;
      if (!cancel &&
          !await ExactAlarmPermissionCoordinator.ensureGranted(_context(o),
              featureName: '语音闹钟', explanation: '需允许按指定时刻唤醒。')) return null;
      final all = await _alarms();
      final key = prior.isEmpty
          ? 'journey-${DateTime.now().microsecondsSinceEpoch}'
          : prior;
      if (!key.startsWith('journey-')) throw StateError('关联标识无效，未改动任何闹钟。');
      final id = _androidAlarmId(key);
      if (all.any((e) => e['id'] == id && e['alarmId'] != key))
        throw StateError('闹钟标识冲突，未改动原提醒。');
      final current =
          all.where((e) => e['alarmId'] == key && e['id'] == id).firstOrNull;
      if (cancel) {
        if (current != null) {
          await _alarmChannel.invokeMethod<void>('cancelAlarm', {'id': id});
          if ((await _alarms()).any((e) => e['alarmId'] == key))
            throw StateError('取消未生效，请核对闹钟清单。');
        }
        return const WorkResult(
            kind: 'cue', text: '当前行动的语音闹钟已不在排程中。', data: {'scheduled': false});
      }
      final hour = int.parse(selected!.group(1)!),
          minute = int.parse(selected.group(2)!);
      if (all.any((e) =>
          e['hour'] == hour && e['minute'] == minute && e['alarmId'] != key)) {
        throw StateError('同一时刻已有其他闹钟，未重复添加。');
      }
      final now = DateTime.now();
      var when = DateTime(now.year, now.month, now.day, hour, minute);
      if (!when.isAfter(now))
        when = DateTime(now.year, now.month, now.day + 1, hour, minute);
      await _alarmChannel.invokeMethod<void>('schedule', {
        'atMs': when.millisecondsSinceEpoch,
        'payload': jsonEncode({
          'alarmId': key,
          'text': text,
          'hour': hour,
          'minute': minute,
          'frequency': 'daily',
          'weekdays': [1, 2, 3, 4, 5, 6, 7],
          'mode': 'morning',
          'provider': 'native',
          'aiWakeupEnabled': false,
          'aiWebSearchEnabled': false,
          'adaptiveWakeupEnabled': false,
          'vibrate': true,
          'systemMusic': true,
        }),
      });
      final saved =
          (await _alarms()).where((e) => e['alarmId'] == key).firstOrNull;
      if (saved == null ||
          saved['hour'] != hour ||
          saved['minute'] != minute ||
          saved['frequency'] != 'daily') {
        throw StateError('未能核对系统排程，请在语音闹钟中确认。');
      }
      return WorkResult(
          kind: 'cue',
          recordId: key,
          text: '语音闹钟已排定，每天 $time 重复，直至取消。',
          data: {'scheduled': true, 'time': time});
    },
  );
}

WorkTask _music(WorkOrder o) {
  final stop = o.operation == '61.3', select = o.operation == '61.1';
  return WorkTask(
    title: stop ? '停止背景播放' : '搜索专注背景音乐',
    description: stop
        ? '只停止当前的开放音乐播放器，不改动计时或结果。'
        : '仅把音乐关键词交给原开放音乐搜索服务，不发送目标。${select ? "只选择曲目，不开始播放。" : "点击某一首才开始后台播放。"}',
    fields: stop
        ? const []
        : const [
            WorkField('query', '搜索关键词（请勿填入私人信息）', initial: 'ambient', lines: 1)
          ],
    button: stop ? '停止当前播放' : '搜索并选择',
    submit: (v) async {
      if (stop) {
        await BackgroundMusicPlayer.instance.stop();
        return const WorkResult(kind: 'recovery', text: '背景播放已停止。');
      }
      final tracks = await OpenMusicService().search(v['query']!);
      if (tracks.isEmpty) throw StateError('没有可用的开放音轨，请尝试别的关键词。');
      final selected = await _choose(o, select ? '选择本次专注偏好' : '选择并播放背景音乐', {
        for (final item in tracks.indexed)
          '${item.$1}':
              '${item.$2.title} · ${item.$2.creator}（${item.$2.providerName}）',
      });
      if (selected == null) return null;
      final track = tracks[int.parse(selected)];
      if (!select) await BackgroundMusicPlayer.instance.playTrack(track);
      return WorkResult(
          kind: 'recovery',
          text: '${select ? '本次偏好' : '开始背景播放'}：${track.title}',
          recordId: '${track.provider.name}:${track.sourceId}');
    },
  );
}

WorkTask _movie(WorkOrder o) => WorkTask(
      title: '选择收藏影片',
      description: '由你从本机收藏中选一部与你当前情境相关的影片。只带回片名和影片编号，不分析观影历史。',
      fields: const [],
      button: '选择影片',
      submit: (_) async {
        final movies = await o.db.query('movie_favorites',
            columns: ['tmdb_id', 'title'], orderBy: 'created_at DESC');
        if (movies.isEmpty) throw StateError('本机暂无收藏影片。');
        final options = {
          for (final m in movies) '${m['tmdb_id']}': m['title'].toString()
        };
        final selected = await _choose(o, '为「${_action(o)}」选择影片', options);
        if (selected == null) return null;
        return WorkResult(
            text: '艺术情境参考：《${options[selected]}》。', recordId: selected);
      },
    );

WorkTask _space(WorkOrder o) {
  final earth = o.operation == '63.2', media = o.operation == '63.3';
  return WorkTask(
    title: earth
        ? '查看地球图像'
        : media
            ? '查看媒体详情'
            : '浏览天文图像',
    description: media
        ? '只向 NASA 发送你的检索词，选取后直接查看详细图文。请勿填写私人信息。'
        : '直接打开 NASA ${earth ? "EPIC 地球影像" : "每日天文图片"}详情，不向外部服务发送目标。返回时只带回你选择的安排。',
    fields: media
        ? const [
            WorkField('query', '搜索媒体库（建议使用英文）', lines: 1, initial: 'galaxy')
          ]
        : const [],
    button: media ? '搜索并查看图文' : '查看影像',
    submit: (v) async {
      final service =
          NasaApiService(apiKey: 'DEMO_KEY', allowBadCertificates: false);
      final Widget page;
      if (media) {
        final rows = await service.searchMedia(query: v['query']!);
        if (rows.isEmpty) throw StateError('暂无媒体条目，请换一个检索词。');
        final selected = await _choose(
            o, '选择图文', {for (final item in rows) item.id: item.title});
        if (selected == null) return null;
        page =
            NasaMediaDetailPage(item: rows.firstWhere((r) => r.id == selected));
      } else if (earth) {
        final images = await service.fetchEpicImages();
        if (images.isEmpty) throw StateError('暂时没有可用的地球图像。');
        page = EpicImageDetailPage(image: images.first);
      } else {
        page = ApodDetailPage(apod: await service.fetchTodayApod());
      }
      await Navigator.of(_context(o))
          .push<void>(MaterialPageRoute(builder: (_) => page));
      return _returnPace(o);
    },
  );
}

// These flows need an additional selection after the user has consented.
// Nothing from a private picker is reflected in a receipt by default.
Future<String?> _draftText(WorkOrder o, String title,
    {String initial = '', String confirm = '确认', int limit = 500}) async {
  String draft = initial;
  return showDialog<String>(
      context: _context(o),
      builder: (context) => AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                  child: TextFormField(
                initialValue: initial,
                minLines: 3,
                maxLines: 8,
                maxLength: limit,
                onChanged: (text) => draft = text,
              )),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消')),
                FilledButton(
                    onPressed: () {
                      if (draft.trim().isNotEmpty &&
                          draft.characters.length <= limit)
                        Navigator.pop(context, draft.trim());
                    },
                    child: Text(confirm)),
              ]));
}

WorkTask _moodContext(WorkOrder o) => WorkTask(
    title: '心情 · 回看当时情境',
    description: '先选取一条本地心情，查看当时的行动、触发和想法。只把你对本次行动的安排带回知行。',
    fields: const [],
    button: '选取一条心情',
    submit: (_) async {
      final rows = await o.db.query('emotions',
          columns: ['id', 'inserted_at', 'emoji_name'],
          orderBy: 'inserted_at DESC,id DESC',
          limit: 100);
      if (rows.isEmpty) throw StateError('还没有记录过心情。');
      final key = await _choose(o, '选择记录', {
        for (final r in rows)
          '${r['id']}': '${r['inserted_at']} · ${r['emoji_name']}'
      });
      if (key == null) return null;
      final row = (await o.db.query('emotions',
              where: 'id=?', whereArgs: [int.parse(key)], limit: 1))
          .firstOrNull;
      if (row == null) throw StateError('这条心情已删除，请重新选择。');
      final detail = [
        '${row['inserted_at']} · ${row['emoji_name']}',
        for (final e in const {
          'behavior': '行为',
          'trigger_event': '触发',
          'thought': '想法'
        }.entries)
          if ((row[e.key] ?? '').toString().trim().isNotEmpty)
            '${e.value} · ${row[e.key]}',
        '\n只带回下面的安排',
      ].join('\n');
      final choice = await _choose(o, detail, _pace);
      return choice == null
          ? null
          : WorkResult(kind: 'recovery', text: _pace[choice]!);
    });

Future<WorkResult?> _writeEntry(
    WorkOrder o, DiaryDao dao, List<Notebook> books) async {
  final book = await _choose(o, '选择日记本', {
    for (final b in books) '${b.id}': b.name,
    if (books.isEmpty) 'new': '同时创建本机日记本「行动随记」'
  });
  if (book == null) return null;
  final text = await _draftText(o, '写进日记 · ${_action(o)}',
      initial: o.fact, confirm: '仅保存到日记', limit: 10000);
  if (text == null) return null;
  final notebook =
      book == 'new' ? await dao.createNotebook('行动随记') : int.parse(book);
  final entry = DiaryEntry(
      id: 0,
      notebookId: notebook,
      entryTime: DateTime.now().millisecondsSinceEpoch,
      weatherCode: null,
      weatherName: null,
      moodName: null,
      moodIcon: null,
      content: text,
      preview: text.split('\n').first.characters.take(50).toString(),
      starred: 0);
  final id = await dao.upsertEntry(entry);
  return WorkResult(recordId: '$id', text: '个人叙述已保存在日记。正文未复制，可另行选摘。');
}

Future<WorkResult?> _tag(WorkOrder o, int entry, int notebook) async {
  if (o.linkId.isEmpty) throw StateError('需要当前行动才能关联。');
  final tag = '行动·${o.linkId.characters.take(12)}';
  final linked = (await o.db.rawQuery(
          'SELECT 1 FROM tags t JOIN entry_tags et ON t.id=et.tag_id WHERE et.entry_id=? AND t.name=?',
          [entry, tag]))
      .isNotEmpty;
  final ok = await _choose(
      o, '仅在本机日记中使用匿名标签「$tag」', {'ok': linked ? '解除这条日记与当前行动的关联' : '关联到本次行动'});
  if (ok == null) return null;
  await o.db.transaction((tx) async {
    if ((await tx.query('entries',
            columns: ['id'],
            where: 'id=? AND notebook_id=?',
            whereArgs: [entry, notebook]))
        .isEmpty) throw StateError('日记已移动或删除，请重新选择。');
    if (linked) {
      await tx.rawDelete(
          'DELETE FROM entry_tags WHERE entry_id=? AND tag_id=(SELECT id FROM tags WHERE name=?)',
          [entry, tag]);
      await tx.rawDelete(
          'DELETE FROM tags WHERE name=? AND NOT EXISTS (SELECT 1 FROM entry_tags WHERE tag_id=tags.id)',
          [tag]);
    } else {
      await tx.rawInsert('INSERT OR IGNORE INTO tags(name) VALUES(?)', [tag]);
      await tx.rawInsert(
          'INSERT OR IGNORE INTO entry_tags(entry_id,tag_id) SELECT ?, id FROM tags WHERE name=?',
          [entry, tag]);
    }
  });
  return WorkResult(
      text: linked ? '已解除选中日记的行动标签。' : '已关联选中日记。再次选取同一篇可解除关联。',
      data: {'linked': !linked});
}

WorkTask _recall(WorkOrder o) {
  final release = o.operation == '50.4', revisit = o.operation == '50.3';
  return WorkTask(
      title: release
          ? '火种 · 释放一段回忆'
          : revisit
              ? '火种 · 回访待定条目'
              : '成为自己 · 选取一段经历',
      description: release
          ? '只在你确认后移入「放掉的」并撤销这条回访。过去手动摘取的内容会独立保留。'
          : revisit
              ? '只显示已到回访时间的火种。你可以选择继续保留或七天后再想。遵循火种原有通知设置。'
              : '只显示你仍保留的火种。选一条作为这次行动的参考，带回亲自选择的态度，回忆和备注保留在原处。',
      writes: release || revisit,
      button: revisit ? '查看待回访条目' : '选择仍保留的火种',
      fields: const [],
      submit: (_) async {
        final c = KindlingController(
            db: o.db, reminder: const KindlingHostReminder());
        try {
          await c.dao.ensureSchema();
          final rows = revisit
              ? await c.dao.itemsDueForReask()
              : await c.dao.liveItems();
          if (rows.isEmpty)
            throw StateError(revisit ? '当前没有到期的回访。' : '还没有保留中的火种。');
          final id = await _choose(
              o, '选择一条', {for (final row in rows) '${row.id}': row.title});
          if (id == null) return null;
          final original = rows.singleWhere((r) => '${r.id}' == id);
          final answer = await _choose(
              o,
              original.title,
              release
                  ? {'release': '确认放掉并停止回访'}
                  : revisit
                      ? {
                          KVerdictAnswer.yes: '仍然愿意保留',
                          KVerdictAnswer.unsure: '再想七天'
                        }
                      : {
                          'use': '这段经历让我愿意再走一步',
                          'wait': '保留这段经历，暂缓决定',
                          'change': '这次我想换一种做法'
                        });
          if (answer == null) return null;
          final item = await c.dao.findItem(original.id);
          if (item == null ||
              item.isReleased ||
              item.updatedAt != original.updatedAt)
            throw StateError('原条目已有变化，请重新选择。');
          if (release) {
            await c.release(item.id);
            return const WorkResult(text: '已移入「放掉的」，不再参与回访。');
          }
          if (revisit) {
            if (!(await c.dao.itemsDueForReask()).any((e) => e.id == item.id))
              throw StateError('这条回访已处理。');
            await c.recordVerdict(item.id, answer);
            return WorkResult(
                text: answer == KVerdictAnswer.yes
                    ? '已回应回访，仍愿意保留。'
                    : '已选择七天后在火种中再回访。');
          }
          return WorkResult(
              text: const {
                'use': '一段过往经历让我愿意再走一步。',
                'wait': '保留这段经历，暂缓决定。',
                'change': '这次我想换一种做法。'
              }[answer]!,
              next: answer == 'use' ? o.first : '');
        } finally {
          c.dispose();
        }
      });
}

WorkTask _material(WorkOrder o) => WorkTask(
    title: '知行树 · 关联章节资料',
    description:
        '从知行树的本机书库选择资料或导入单个文件。同一文件重复导入会复用原书。只带回书名、章节定位和自己的练习动作。不会上传书籍。',
    fields: [
      const WorkField('mode', '资料来源',
          options: {'library': '本机书库', 'import': '导入文件（最多 30 MB）'}),
      const WorkField('thinker', '新导入时填写作者或理论体系', required: false, lines: 1),
      const WorkField('chapter', '从哪一讲、哪一章或哪一页开始', lines: 1),
      WorkField('step', '这次想用哪项行动检验所学', initial: o.first),
    ],
    writes: true,
    button: '选定资料并带回章节',
    submit: (v) async {
      final dao = ZxDao();
      final ZxAiBook book;
      if (v['mode'] == 'import') {
        final thinker = v['thinker'] ?? '';
        if (thinker.trim().isEmpty) throw StateError('请填写作者或理论体系。');
        final picked = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: const [
              'pdf',
              'doc',
              'docx',
              'epub',
              'mobi',
              'azw',
              'azw3',
              'fb2',
              'rtf',
              'txt',
              'md'
            ]);
        if (picked == null) return null;
        final path = picked.files.single.path;
        if (path == null || path.trim().isEmpty)
          throw StateError('无法取得文件，请另选一份。');
        book = await ZxAiKnowledgeService(dao: dao)
            .importBook(source: File(path), thinker: thinker);
      } else {
        await dao.ensureTables(db: o.db);
        final rows = (await o.db
                .query('zhixing_ai_books', orderBy: 'created_at_ms DESC'))
            .map(ZxAiBook.fromMap)
            .toList();
        if (rows.isEmpty) throw StateError('本机书库暂无资料，可返回后选择导入文件。');
        final id = await _choose(o, '本机书库', {
          for (final row in rows) '${row.id}': '${row.thinker} · ${row.title}'
        });
        if (id == null) return null;
        book = rows.firstWhere((e) => '${e.id}' == id);
      }
      return WorkResult(
          recordId: '${book.id}',
          text: '${book.thinker} · ${book.title} · ${v['chapter']}',
          next: v['step']!,
          kind: 'first');
    });

WorkTask _measurement(WorkOrder o) => WorkTask(
    title: '心理自助 · 测量质量检查',
    description: '先打开信号质量面板，是否使用摄像头由你决定。读数和可信度不传给知行，不用于推断行动能力。',
    fields: const [],
    button: '查看测量面板',
    submit: (_) async {
      await Navigator.of(_context(o)).push<void>(MaterialPageRoute(
          builder: (_) => const ChangeSelfHelpPage(qualityOnly: true)));
      return _returnPace(o);
    });

WorkTask _checkup(WorkOrder o) {
  final review = o.operation == '56.3';
  return WorkTask(
      title: review ? '幸福课 · 比较复验' : '幸福课 · 建立练习计划',
      description:
          '按原模块隐私设置进入${review ? '复验与比较' : '课程行动计划'}。回答、报告和分数会留在原模块，知行只接收你愿意采用的节奏。',
      button: review ? '进入复验记录' : '进入课程行动计划',
      fields: const [],
      submit: (_) async {
        await Navigator.of(_context(o)).push<void>(MaterialPageRoute(
            builder: (_) =>
                MentalHealthCheckupPage(initialTab: review ? 3 : 2)));
        return _returnPace(o);
      });
}

WorkTask _analysis(WorkOrder o) {
  final generate = o.operation == '62.2';
  return WorkTask(
      title: generate ? '电影 · 生成影片分析' : '电影 · 查看已保存的分析',
      description: generate
          ? '选定影片后另行确认。电影服务会查询影片资料并调用已配置的 AI，可能消耗额度。只发影片信息，不发个人目标或行动。生成的解读会更新本机原影片分析。'
          : '从电影模块已保存的解读中选择一项，再选择想尝试的动作。不会联网。',
      fields: generate
          ? const [
              WorkField('film', '电影名称（留空则从收藏挑选）', lines: 1, required: false)
            ]
          : const [],
      writes: generate,
      button: generate ? '选片并核对发送内容' : '选取已保存的解读',
      submit: (v) async {
        final String title, raw, key;
        if (generate) {
          Map<String, dynamic> movie = {'title': (v['film'] ?? '').trim()};
          if (movie['title'] == '') {
            final options = await o.db.query('movie_favorites',
                columns: ['tmdb_id', 'title'], orderBy: 'created_at DESC');
            if (options.isEmpty) throw StateError('没有收藏影片，请填写希望解读的片名。');
            final selected = await _choose(o, '选择影片',
                {for (final m in options) '${m['tmdb_id']}': '${m['title']}'});
            if (selected == null) return null;
            final film =
                options.firstWhere((m) => '${m['tmdb_id']}' == selected);
            movie = {'id': film['tmdb_id'], 'title': film['title']};
          }
          title = movie['title'].toString();
          final ok = await _choose(
              o, '向已配置的 AI 发送《$title》的片名和影片资料，并更新本机分析？', {'yes': '确认发送影片资料'});
          if (ok == null) return null;
          raw = await MovieAnalysisService().analyzeMovie(movie);
          key = MovieAnalysisDao().movieKeyFromMovie(movie);
        } else {
          await MovieAnalysisDao().ensureTable(o.db);
          final options = await o.db.query('movie_ai_analyses',
              columns: ['movie_key', 'title', 'release_date'],
              orderBy: 'updated_at DESC');
          if (options.isEmpty) throw StateError('尚未保存影片分析，可以返回后选择生成影片分析。');
          final selected = await _choose(o, '选取本机影片分析', {
            for (final m in options)
              '${m['movie_key']}': '${m['title']} ${m['release_date'] ?? ''}'
          });
          if (selected == null) return null;
          key = selected;
          final row = (await o.db.query('movie_ai_analyses',
                  columns: ['title', 'analysis_text'],
                  where: 'movie_key=?',
                  whereArgs: [key],
                  limit: 1))
              .firstOrNull;
          if (row == null) throw StateError('影片分析已经删除，请重新选择。');
          title = row['title'].toString();
          raw = row['analysis_text'].toString();
        }
        final analysis = MovieCognition.decode(raw)?.narrative ?? raw;
        final excerpt = await showDialog<String>(
            context: _context(o),
            builder: (_) => _Excerpt(text: analysis, action: _action(o)));
        if (excerpt == null) return null;
        final next = await _draftText(o, '从《$title》想试哪一个动作？',
            initial: o.first, confirm: '带回这个动作');
        if (next == null) return null;
        return WorkResult(
            kind: 'first',
            recordId: key,
            text: '《$title》艺术情境 · $excerpt',
            next: next);
      });
}
