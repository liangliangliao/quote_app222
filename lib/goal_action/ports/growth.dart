import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../act_compass/act_compass_ai_service.dart';
import '../../act_compass/act_compass_dao.dart';
import '../../act_compass/act_compass_models.dart';
import '../../adaptation_compass/adaptation_compass_ai_service.dart';
import '../../adaptation_compass/adaptation_compass_dao.dart';
import '../../boundary_action_coach/boundary_action_coach_home_page.dart';
import '../../boundary_practice/boundary_practice_home_page.dart';
import '../../defense_compass/defense_compass_ai_service.dart';
import '../../defense_compass/defense_compass_dao.dart';
import '../../defense_compass/defense_compass_models.dart';
import '../../mi_growth/mi_growth_ai_service.dart';
import '../../mi_growth/mi_growth_dao.dart';
import '../../mi_growth/mi_growth_models.dart';
import '../../new_tablets/new_tablets_dao.dart';
import '../../realistic_positivity_os/realistic_positivity_os_ai_service.dart';
import '../../realistic_positivity_os/realistic_positivity_os_dao.dart';
import '../../second_thought/second_thought_ai_service.dart';
import '../../second_thought/second_thought_dao.dart';
import '../../second_thought/second_thought_models.dart';
import '../../self_determination_growth/self_determination_growth_home_page.dart';
import '../../sustainable_excellence/sustainable_excellence_ai_service.dart';
import '../../sustainable_excellence/sustainable_excellence_todo_bridge.dart';
import '../../sustainable_excellence/sustainable_excellence_models.dart';
import '../../realistic_optimism_training/realistic_optimism_training_ai_service.dart';
import '../../realistic_optimism_training/realistic_optimism_training_dao.dart';
import '../../realistic_optimism_module/realistic_optimism_ai_service.dart';
import '../../realistic_optimism_module/realistic_optimism_dao.dart';
import '../../cognitive_consistency/cognitive_consistency_ai_service.dart';
import '../../cognitive_consistency/cognitive_consistency_dao.dart';
import '../../cognitive_consistency/cognitive_consistency_home_page.dart';
import '../../shame_transform/shame_transform_dao.dart';
import '../../shame_transform/shame_transform_models.dart';
import '../../semantic_consistency/semantic_consistency_service.dart';
import '../../semantic_consistency/semantic_consistency_models.dart';
import '../../life_note_module/life_note_home_page.dart';
import '../../life_note_module/life_note_ai_service.dart';
import '../../will_module/will_seed.dart';
import '../../will_module/will_route_resolver.dart';
import '../../will_module/will_dao.dart';
import '../../goal_module/goal_models.dart';
import '../../goal_module/goal_concept_seed.dart';
import '../../goal_module/goal_concept_advanced.dart';
import 'contract.dart';
import 'review_transfer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite_common/sqlite_api.dart';
import '../../goal_setting_module/goal_setting_seed.dart';
import '../../goal_setting_module/goal_setting_models.dart'
    show GoalSettingAction;
import '../../happiness_module/happiness_seed.dart';
import '../../happiness_module/happiness_training_specs.dart'
    show actionPlanFor;
import '../../happiness_module/happiness_models.dart' show HappinessAction;
import '../../stress_module/stress_seed.dart';
import '../../stress_module/stress_models.dart' show StressAction;
import '../../positive_psych_module/positive_psych_seed.dart';
import '../../positive_psych_module/positive_psych_models.dart'
    show PositivePsychAction;
import '../../yangming_module/yangming_seed.dart';
import '../../yangming_module/yangming_dao.dart';
import '../../failure_module/fp_dao.dart';
import '../../failure_module/fp_models.dart' show FpTask;
import '../../belief_lab/belief_action_seed.dart';
import '../../belief_lab/belief_dao.dart';
import '../../concept_engine/action_engine/models/action_engine_models.dart'
    show ActionPlan;
import '../../concept_engine/action_engine/repository/action_engine_dao.dart';
import '../../belief_lab/belief_action_runtime.dart';
import '../../conscious_change/conscious_change_dao.dart'
    show consciousChangeCoreIdea;
import '../../change_lab/data/change_lab_seed.dart';
import '../../concept_engine/action_engine/repository/action_engine_repository.dart';

part 'growth_courses.dart';

/// Only explicit submission can create a record. Native modules that normally
/// auto-create actions get a session only. The user decides on the next step.
Future<WorkTask?> growthTask(WorkOrder order) async {
  return switch (order.module) {
    1 => _determination(order),
    2 => _responsibility(order),
    3 => _rehearsal(order),
    4 => _standard(order),
    5 => _adaptation(order),
    6 => _defense(order),
    7 => _event(order),
    10 => _acceptance(order),
    11 => _ambivalence(order),
    12 => _readiness(order),
    13 => _excellence(order),
    14 => _prediction(order),
    15 => _baseline(order),
    16 => _gap(order),
    17 => _resolution(order),
    18 => _avoidance(order),
    23 => _verification(order),
    24 => _experience(order),
    25 => _will(order),
    26 => _tiers(order),
    29 when order.operation == '29.6' => _moodChanges(order),
    >= 27 && <= 31 => await _course(order),
    32 => await _perfection(order),
    33 => _testBelief(order),
    34 => await _changeSource(order),
    35 => _changeExercise(order),
    36 => _concept(order),
    _ => null,
  };
}

typedef _Values = Map<String, String>;

String _step(WorkOrder o) => [o.first, o.action, o.goal]
    .firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');

String _obstacle(WorkOrder o) => o.need.isNotEmpty ? o.need : o.fact;

const _save = WorkField('save', '记录去向', initial: 'no', options: {
  'no': '只带回知行',
  'yes': '同时把本次输入和结果保存到原模块',
});

/// Reuse the receipt on a retry of an unchanged submission. The original
/// answers (in particular private reflections) must not be copied to metadata.
Future<WorkResult> _returnRecord(
  WorkOrder order,
  _Values values,
  WorkResult result,
  Future<Object> Function() save,
) async {
  if (values['save'] != 'yes') return result;
  final fingerprint = sha256
      .convert(utf8.encode(jsonEncode([
        order.linkId,
        order.module,
        order.goal,
        order.action,
        {for (final k in (values.keys.toList()..sort())) k: values[k]!.trim()},
      ])))
      .toString();
  final previous = order.previous;
  if (previous != null &&
      previous.recordId.isNotEmpty &&
      previous.data['inputTag'] == fingerprint) {
    return previous;
  }
  final id = await save();
  return WorkResult(
      text: result.text,
      next: result.next,
      kind: result.kind,
      data: {...result.data, 'inputTag': fingerprint},
      recordId: id.toString());
}

bool _needsSupport(String risk) =>
    const ['high', 'crisis', 'L3', 'L4'].contains(risk);

const _support = WorkResult(
    kind: 'recovery',
    text: '先暂停这项练习，把安全和现实支持放在前面。',
    next: '先离开危险环境，联系可信任的人或当地专业支持。如有即时危险，请联系当地紧急服务。');

WorkTask _determination(WorkOrder o) {
  final score = o.operation == '1.1';
  return WorkTask(
    title: score ? '三种基本需要评估' : '动机与最小行动',
    description: score
        ? '按今天的实际感受作答，0 表示完全不符合，100 表示完全符合。'
        : '对照当前目标，区分自己的理由与外界压力。只带回你认可的建议。',
    fields: [
      if (score)
        for (final (i, question) in sdgNeedQuestions.indexed)
          WorkField('need$i', question, options: const {
            '0': '0',
            '25': '25',
            '50': '50',
            '75': '75',
            '100': '100'
          })
      else ...[
        WorkField('reason', '什么让你愿意做这件事？', initial: o.need),
        const WorkField('identity', '你想成为怎样的人？', required: false),
      ],
    ],
    submit: (v) async {
      final analysis = SelfDeterminationGrowthEngine.analyzeGoal(
          goal: o.goal,
          reason: v['reason'] ?? '',
          identity: v['identity'] ?? '');
      if (score) {
        final needs = SelfDeterminationGrowthEngine.scoreNeeds([
          for (final (i, _) in sdgNeedQuestions.indexed)
            double.parse(v['need$i']!)
        ]);
        final scores = {
          '自主感': needs.autonomy,
          '胜任感': needs.competence,
          '关系感': needs.relatedness
        };
        return WorkResult(
          text: scores.entries.map((e) => '${e.key} ${e.value}').join(' · '),
          next: switch (needs.lowestNeed) {
            '自主感' => '开始「${_step(o)}」前，写下一条自己认可的理由，也可以决定先不做。',
            '关系感' => '为「${_step(o)}」找一位可信任的人，问对方是否愿意提供一次具体帮助。',
            _ => analysis.minimumAction,
          },
          data: {'scores': scores},
        );
      }
      return WorkResult(
          text:
              '动机线索供核对 · ${analysis.stage.label}。${analysis.signals.join('。')}',
          kind: 'first',
          next: o.operation == '1.4'
              ? analysis.failureRecovery
              : analysis.minimumAction);
    },
  );
}

WorkTask _responsibility(WorkOrder o) => WorkTask(
    title: '场景边界与责任分工',
    description: '用边界教练核对协商范围。下面的内容只用于预演，不向对方发送。',
    fields: [
      WorkField('scene', '沟通场景', options: {
        for (final scene in [
          BacScene.work,
          BacScene.family,
          BacScene.friend,
          BacScene.intimacy,
          BacScene.parenting
        ])
          scene.name: BoundaryActionCoachEngine.sceneName(scene)
      }),
      const WorkField('person', '对方怎么称呼？', lines: 1),
      WorkField('request', '对方希望我做什么？', initial: _obstacle(o)),
      WorkField('limit', '我想保留的安排', initial: _step(o)),
      const WorkField('agreed', '我已经答应的部分', required: false),
    ],
    submit: (v) async {
      final plan = BoundaryActionCoachEngine.analyze(
          scene: BacScene.values.byName(v['scene']!),
          event: v['request']!,
          person: v['person']!,
          feeling: '',
          request: v['request']!,
          alreadyAgreed: v['agreed'] ?? '',
          desire: v['limit']!,
          tone: '温和坚定',
          guilt: 0,
          resentment: 0,
          energy: 0);
      if (plan.safetyRisk.startsWith('检测到')) return _support;
      final roles = plan.responsibilityMap;
      return WorkResult(
          kind: 'condition',
          text:
              '我要保留「${v['limit']}」。我负责${roles.mine.take(3).join('、')}，可以协商${roles.shared.last}。${plan.reviewQuestion}',
          next: '先预演给${v['person']}的答复。${plan.boundary}',
          data: {'scene': v['scene']});
    });

WorkTask _rehearsal(WorkOrder o) => WorkTask(
      title: '对方反应演练',
      description: '选择可能出现的回应。对方已经拒绝时，停止劝说。这里只排练，不发消息。',
      fields: [
        WorkField('line', '我想表达的边界', initial: _step(o)),
        WorkField('reaction', '假设对方的反应', options: {
          for (final key in boundaryPracticeResponses.keys) key: key,
          'declined': '明确拒绝',
          'unsafe': '有威胁或危险',
        }),
      ],
      submit: (v) async {
        final reaction = v['reaction']!;
        if (reaction == 'unsafe') return _support;
        final answer = reaction == 'declined'
            ? '好的，我尊重你的决定。先到这里。'
            : boundaryPracticeResponses[reaction]!;
        return WorkResult(
            kind: 'cue',
            text: '预演「${v['line']}」',
            next:
                '若对方${reaction == 'declined' ? '明确拒绝' : reaction}，可以说「$answer」',
            data: {'reaction': reaction});
      },
    );

WorkTask _standard(WorkOrder o) => WorkTask(
      title: '重写判断标准',
      writes: true,
      description: '给当前目标选一条自己的标准。保存到新榜时会增加一条待验证的尺度，旧记录保留。',
      fields: [
        WorkField('value', '我选择的标准', initial: o.standard),
        WorkField('proof', '未来七天用什么行动来验证？', initial: _step(o)),
        _save,
      ],
      submit: (v) async {
        final item = NewTablet(v['value']!, v['proof']!, '待验证');
        if (v['save'] == 'yes') await NewTabletsDao.appendStandard(o.db, item);
        // NewTablet is a value object, not a row with its own id.
        return WorkResult(
            text: '我选择的尺度 · ${item.value}',
            kind: 'condition',
            next: item.proof,
            data: {'saved': v['save'] == 'yes'});
      },
    );

WorkTask _adaptation(WorkOrder o) => WorkTask(
      title: '适应方式分析',
      writes: true,
      description: '用适应力罗盘分析这次反应的作用，比较可以替换的做法。结论只供核对。',
      fields: [
        WorkField('event', '遇到了什么？', initial: _obstacle(o)),
        const WorkField('reaction', '当时我怎么回应？'),
        const WorkField('horizon', '先看哪一步？',
            options: {'10m': '十分钟内', '24h': '今天内', '7d': '这一周'},
            initial: '10m'),
        _save,
      ],
      submit: (v) async {
        final record = AdaptationCompassAiService().localAnalyze(
            scene: 'daily_stress',
            userInput: '${o.goal}。${v['event']}。我的反应是${v['reaction']}');
        if (_needsSupport(record.riskLevel)) return _support;
        final next = switch (v['horizon']) {
          '24h' => record.action24h,
          '7d' => record.action7d,
          _ => record.action10m
        };
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'recovery',
                text:
                    '可能的作用 · ${record.protectiveFunction}。可比较 ${record.matureAlternatives.take(2).join('、')}',
                next: next,
                data: {
                  'horizon': v['horizon']
                }),
            () => AdaptationCompassDao(database: o.db)
                .insertSession(record, createActions: false));
      },
    );

WorkTask _defense(WorkOrder o) => WorkTask(
      title: '保护与替代动作',
      writes: true,
      description: '核对当时的行为可能在保护什么。外部限制也可能解释困难，不作诊断。',
      fields: [
        WorkField('event', '发生的事与当时的限制', initial: _obstacle(o)),
        const WorkField('response', '当时的感受与保护自己的方式'),
        _save,
      ],
      submit: (v) async {
        final record = DefenseCompassAiService().localAnalyze(
            scene: 'event_analysis',
            userInput: '${o.goal}。${v['event']}。${v['response']}',
            profile: const DefenseCompassProfile(),
            recentContextJson: '{}');
        if (_needsSupport(record.riskLevel)) return _support;
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'recovery',
                text:
                    '可能的保护作用 · ${record.protectiveFunction}\n长期代价待核对 · ${record.longTermCost}',
                next: record.microAction),
            () => DefenseCompassDao(database: o.db)
                .insertSession(record, createActions: false));
      },
    );

WorkTask _event(WorkOrder o) => WorkTask(
      title: '事件与解释拆分',
      writes: true,
      description: '把发生的事和我的判断分开，用真实积极模块选择一次可以尝试的回应。',
      fields: [
        WorkField('event', '可核实的事件', initial: o.fact),
        WorkField('story', '我现在怎么理解？', initial: o.need),
        _save,
      ],
      submit: (v) async {
        final record = RealisticPositivityOsAiService()
            .analyzeLocal('目标 ${o.goal}\n事件 ${v['event']}\n我的解释 ${v['story']}');
        if (_needsSupport(record.riskLevel)) return _support;
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'insight',
                text:
                    '换个问题 · ${record.betterQuestion}\n${record.abcPlan.cognition}',
                next: record.abcPlan.behavior,
                data: {'scene': record.sceneType}), () async {
          await RealisticPositivityOsDao(database: o.db).upsertRecord(record);
          return record.id;
        });
      },
    );

WorkTask _acceptance(WorkOrder o) => WorkTask(
      title: '当下练习与价值行动',
      writes: true,
      description: '先把注意力带回当下，再决定要不要带着不适做一小步。',
      fields: [
        WorkField('thought', '牵住我的感受或念头', initial: _obstacle(o)),
        const WorkField('value', '此刻我最重视什么？'),
        const WorkField('choice', '这次想怎么做？',
            initial: 'rest',
            options: {'rest': '先练习，暂不行动', 'act': '也看一个与价值有关的小动作'}),
        _save,
      ],
      submit: (v) async {
        final record = ActCompassAiService().localAnalyze(
            scene: 'daily_checkin',
            userInput: '${o.action}。${v['thought']}',
            profile: ActCompassProfile(coreValues: [v['value']!]),
            radar: const ActCompassFlexRadar());
        if (record.isSafetyRisk) return _support;
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'recovery',
                text: '${record.groundingPractice}\n${record.defusionSentence}',
                next:
                    v['choice'] == 'act' ? record.actionCard.microAction : ''),
            () => ActCompassDao(database: o.db)
                .insertSession(record, createActions: false));
      },
    );

WorkTask _ambivalence(WorkOrder o) => WorkTask(
      title: '矛盾动机与小步试探',
      writes: true,
      description: '把前进和犹豫的理由放在一起，比较第三种可能。暂时不决定也可以。',
      fields: [
        const WorkField('go', '想继续的理由'),
        WorkField('hold', '想停下的理由', initial: o.need),
        const WorkField('choice', '想先看什么？',
            initial: 'options',
            options: {'options': '看看别的可能', 'trial': '看看可逆的小试验'}),
        _save,
      ],
      submit: (v) async {
        final record = SecondThoughtAiService().localAnalyze(
            scene: 'capture',
            userInput: '我想${o.goal}，因为${v['go']}。但我又担心${v['hold']}。',
            profile: const SecondThoughtProfile());
        if (_needsSupport(record.riskLevel)) return _support;
        final options = record.thirdWayPossibilities.take(2).join('；');
        return _returnRecord(
            o,
            v,
            WorkResult(
                text: '可能的拉扯 · ${record.coreConflict}\n$options',
                next: v['choice'] == 'trial'
                    ? record.actionExperiment.microAction
                    : ''),
            () => SecondThoughtDao(database: o.db)
                .insertCase(record.copyWith(status: 'exploring')));
      },
    );

WorkTask _readiness(WorkOrder o) => WorkTask(
      title: '改变意愿与准备度',
      writes: true,
      description: '动机访谈只帮助整理你自己的理由。先暂停时不会给出新行动。',
      fields: [
        WorkField('reason', '我对这次改变的想法', initial: o.need),
        const WorkField('mode', '我想先做什么？',
            initial: 'explore',
            options: {'explore': '继续探索', 'plan': '看看计划', 'pause': '先停在这里'}),
        _save,
      ],
      submit: (v) async {
        final mode = v['mode'];
        final record = MiGrowthAiService().localGuide(
            scene: 'daily_growth',
            userInput:
                '${o.goal}。${v['reason']}${mode == 'plan' ? '。我想看看下一步怎么做。' : ''}',
            profile: const MiGrowthValueProfile());
        if (_needsSupport(record.riskLevel)) return _support;
        final wantsPlan = mode == 'plan' && record.stage == 'planning';
        return _returnRecord(
            o,
            v,
            WorkResult(
                text: mode == 'pause'
                    ? '选择暂停，保留当前目标。'
                    : '本次关注 · ${record.focus}\n${record.changeTalk.all.isEmpty ? '先找一个自己认同的理由，也可以保持现状。' : '可以核对的改变理由 · ${record.changeTalk.all.first}'}',
                next: wantsPlan ? record.nextAction.action : '',
                data: {
                  'mode': mode
                }),
            () => MiGrowthDao(database: o.db)
                .insertSession(record, createActions: false));
      },
    );

WorkTask _excellence(WorkOrder o) {
  final service = SustainableExcellenceAiService();
  if (o.operation == '13.5') {
    final draft = service.localCase(o.goal, o.action);
    final options = {for (final e in draft.actionExperiments) e.type: e};
    return WorkTask(
      title: '写入试验待办',
      writes: true,
      description:
          '选择试验并核对要写入的内容。将在可持续卓越保存实验，在本地 To Do 的「知行行动实验」清单创建待办及检查项。后续 To Do 同步可能上传到 Microsoft。不会立即联网。',
      button: '确认写入待办并带回',
      fields: [
        WorkField('type', '试验和检查步骤', options: {
          for (final e in options.values)
            e.type: '${e.title} · ${e.steps.join(' → ')}'
        }),
        WorkField('title', '待办标题', initial: o.action),
        WorkField('first', '第一项检查', initial: _step(o)),
        WorkField('proof', '最后核对什么？', initial: o.proof),
      ],
      submit: (v) async {
        final template = options[v['type']]!;
        final experiment = SustainableActionExperiment.fromJson({
          ...template.toJson(),
          'title': v['title'],
          'steps': {v['first'], ...template.steps, v['proof']}.toList(),
        });
        // One native experiment for this work order, even after a lost reply.
        final id = sha256
            .convert(utf8.encode(
                jsonEncode([o.linkId, o.goal, o.action, experiment.toJson()])))
            .toString();
        final item = SustainableExcellenceCase.fromJson({
          ...draft.toJson(),
          'id': 'ga_$id',
          'selected_experiment_type': template.type,
          'action_experiments': [experiment.toJson()],
        });
        final taskId = await SustainableExcellenceTodoBridge()
            .writeGoalExperiment(o.db, item, experiment);
        return WorkResult(
            kind: 'plan',
            text:
                '已在本地关联「${template.title}」待办 · ${experiment.title}，共 ${experiment.steps.length} 个检查项。',
            next: v['first']!,
            data: {'caseId': item.id, 'type': template.type},
            recordId: taskId);
      },
    );
  }
  return WorkTask(
    title: '完美要求与过程重构',
    description: '明确暂时缩小的范围。安全条件和最终验收标准仍要满足。',
    fields: [
      WorkField('state', '是什么让这一版难以交付？', initial: _obstacle(o)),
      WorkField('sample', '只试做哪一部分？', initial: _step(o)),
      const WorkField('method', '选择练习',
          options: {'start': '先启动五分钟', 'sample': '先做可反馈的样本'}),
    ],
    submit: (v) async {
      final scan = service.localExercises(o.goal, v['state']!);
      final start = v['method'] == 'start';
      return WorkResult(
          kind: 'first',
          text:
              '${scan.mode == 'mixed' ? '可核对是否因担心评价而迟迟未开始。' : '保留已选标准。'}${start ? scan.reframe : '样本仅用于征求反馈。'}',
          next: '${v['sample']} · ${start ? scan.starter : scan.sample}',
          data: {'mode': scan.mode});
    },
  );
}

WorkTask _prediction(WorkOrder o) => WorkTask(
      title: '事前预测与验证信号',
      writes: true,
      description: '先记预测，看看实际结果是否如预期。这里不会生成实际表现或失败事实。',
      fields: [
        const WorkField('forecast', '最担心会发生什么？'),
        WorkField('pain', '预计难受程度 · 0 到 10',
            options: {for (int i = 0; i <= 10; i++) '$i': '$i'}),
        const WorkField('recovery', '预计多久能缓过来？', lines: 1),
        WorkField('signal', '事后核对哪个信号？', initial: o.proof),
        _save,
      ],
      submit: (v) async {
        final record = RealisticOptimismTrainingAiService().localPrediction(
            task: o.action,
            forecast: v['forecast']!,
            pain: double.parse(v['pain']!),
            recovery: v['recovery']!);
        if (_needsSupport(record.intensityLevel)) return _support;
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'review',
                text:
                    '事前预测 · ${v['forecast']}。预计难受 ${v['pain']}/10，预计恢复时间 ${v['recovery']}。',
                next: '尝试后核对「${v['signal']}」，再比较预计与实际恢复时间。'), () async {
          await RealisticOptimismTrainingDao(database: o.db)
              .upsertRecord(record);
          return record.id;
        });
      },
    );

WorkTask _baseline(WorkOrder o) => WorkTask(
      title: '挑战与可持续基线',
      writes: true,
      description: '区分一次发挥与长期可承担的负荷。选择下一次愿意试的范围。',
      fields: [
        WorkField('outcome', '上次实际做到哪一步？', initial: o.fact),
        WorkField('limit', '正常状态可以反复做到的量', initial: o.first),
        const WorkField('mode', '下一次', options: {
          'repeat': '沿用自己确定的量',
          'stretch': '看看小幅挑战',
          'fallback': '先降到保底动作'
        }),
        _save,
      ],
      submit: (v) async {
        final item = RealisticOptimismAiService()
            .localCase('${o.goal}。上次${v['outcome']}。可重复的量是${v['limit']}。');
        final next = switch (v['mode']) {
          'repeat' => v['limit']!,
          'stretch' => item.stretchZoneAction,
          _ => item.fallbackAction
        };
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'plan',
                text: '自选基线 · ${v['limit']}。${item.reflectionQuestion}',
                next: next), () async {
          await RealisticOptimismDao(database: o.db).upsertCase(item);
          return item.id;
        });
      },
    );

WorkTask _gap(WorkOrder o) => WorkTask(
      title: '承诺差距分析',
      writes: true,
      description: '用一件发生过的事对照自己的承诺，先排除不可控限制。',
      fields: [
        WorkField('value', '我认同的承诺或价值', initial: o.standard),
        WorkField('event', '这次实际发生了什么？', initial: o.fact),
        const WorkField('cause', '现在能确认的情况', options: {
          'external': '确有外部限制',
          'unclear': '暂时无法判断',
          'adjust': '可以调整自己的行动'
        }),
        _save,
      ],
      submit: (v) async {
        final result = CognitiveConsistencyAiService()
            .localDissonance(o.action, v['event']!, v['value']!);
        final chosen = v['cause'] == 'adjust';
        if (!chosen) {
          return WorkResult(
              kind: 'condition',
              text: '${result.freedomOfChoice} 未将这次限制记为认知失调。',
              next: '先查清影响「${o.action}」的条件能否满足。');
        }
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'review',
                text: '对照「${v['value']}」· ${result.responsibilityFeeling}',
                next: result.repairAction),
            () => CognitiveConsistencyDao(database: o.db).saveSession(
                sceneType: 'dissonance_analysis',
                userGoal: o.action,
                userContext: v['event']!,
                userValues: v['value']!,
                result: result,
                sourceType: 'goal_action',
                sourceId: o.linkId));
      },
    );

WorkTask _resolution(WorkOrder o) {
  final methods = {
    for (final item in cognitiveResolutionMethods) item['id'] as String: item
  };
  final fromGap = o.sourceModule == 16 && o.sourceId.isNotEmpty;
  return WorkTask(
    title: '选择失调解决方法',
    writes: true,
    description: fromGap
        ? '将所选的方法关联到上一步保存的认知一致性事件，保留同一事件编号。'
        : '选择一种方法试一次。保存时仅记录方法使用，不另建失调事件。',
    fields: [
      WorkField('method', '哪一种方法符合当前情况？', options: {
        for (final e in methods.entries)
          e.key: '${e.value['shortTitle']} · ${e.value['quickAction']}'
      }),
      WorkField('trial', '本次想尝试什么？', initial: _step(o)),
      _save,
    ],
    submit: (v) async {
      final m = methods[v['method']]!;
      if (fromGap &&
          (await o.db.query('cc_sessions',
                  columns: ['session_id'],
                  where: 'session_id = ? AND source_type = ?',
                  whereArgs: [o.sourceId, 'goal_action'],
                  limit: 1))
              .isEmpty) {
        throw StateError('来源事件已不存在，请重新核对要关联的事件。');
      }
      return _returnRecord(
          o,
          v,
          WorkResult(
              kind: 'plan',
              text: '${m['shortTitle']} · ${m['quickAction']}',
              next: v['trial']!,
              data: {
                'methodId': m['id'],
                if (fromGap) 'sessionId': o.sourceId
              }),
          () => CognitiveConsistencyDao(database: o.db)
              .saveResolutionMethodUsage(
                  methodId: v['method']!,
                  methodTitle: m['title'] as String,
                  sessionId: fromGap ? o.sourceId : '',
                  sourceType: 'goal_action',
                  sourceId: o.linkId,
                  selectedReason: v['trial']!,
                  enteredSceneKey: m['sceneKey'] as String,
                  sourcebookSupportLevel: m['supportLevel'] as String));
    },
  );
}

WorkTask _avoidance(WorkOrder o) => WorkTask(
      title: '回避链与替代行动',
      writes: true,
      description: '把信号与应对分开。原模块可保留完整练习，知行只接收触发条件和替代动作。',
      fields: [
        WorkField('signal', '回避前注意到的信号', initial: _obstacle(o)),
        const WorkField('avoid', '随后通常做什么？'),
        const WorkField('protect', '这暂时帮我避开了什么？', required: false),
        WorkField('try', '下次愿意试的动作', initial: _step(o)),
        const WorkField('restore', '承受不了时如何恢复？', required: false),
        _save,
      ],
      submit: (v) async {
        final now = DateTime.now();
        final item = AvoidanceCycleRecord(
            id: 'ga_${now.microsecondsSinceEpoch}',
            createdAt: now.millisecondsSinceEpoch,
            shameBefore: v['signal']!,
            avoidanceBehavior: v['avoid']!,
            shortFunction: v['protect'] ?? '',
            secondaryShame: '',
            replacementAction: v['try']!,
            recoveryAction: v['restore'] ?? '',
            sourceEventId: '');
        return _returnRecord(
            o,
            v,
            WorkResult(
                kind: 'cue',
                text: '当我注意到「${item.shameBefore}」时，试一次新的回应。',
                next: item.replacementAction,
                data: {
                  'when': item.shameBefore,
                  'response': item.replacementAction
                }), () async {
          await ShameTransformDao(database: () async => o.db)
              .saveAvoidanceCycleRecord(item);
          return item.id;
        });
      },
    );

String _excerpt(String text) => text.runes.length <= 140
    ? text
    : '${String.fromCharCodes(text.runes.take(140))}…';

WorkTask _verification(WorkOrder o) {
  final rank = o.operation == '23.1', title = o.operation == '23.3';
  final mode = rank
      ? SemanticPrecisionMode.retrievalRerank
      : title
          ? SemanticPrecisionMode.titleFaithfulness
          : SemanticPrecisionMode.strictFact;
  return WorkTask(
    title: '语义精判 · ${mode.label}',
    writes: true,
    description: '默认只在本机比较文字线索，不能证明现实已发生。选择模型精判时，这两项输入将发送到原模块配置的服务并写入原模块历史。',
    fields: [
      WorkField(
          'a',
          rank
              ? '检索的问题'
              : title
                  ? '资料原文'
                  : '来源陈述',
          initial: rank ? o.need : o.fact,
          lines: 3),
      WorkField(
          'b',
          rank
              ? '每段候选材料之间空一行'
              : title
                  ? '待核对的标题'
                  : '需要核对的说法',
          initial: rank ? '' : o.sourceText,
          lines: 3),
      const WorkField('mode', '核对方式',
          initial: 'local',
          options: {'local': '仅在本机预检', 'ai': '同意发送以上文字并使用模型精判'}),
    ],
    submit: (v) async {
      final service = SemanticConsistencyService();
      final a = v['a']!, b = v['b']!;
      if (a.length > 5000 || b.length > 8000)
        throw StateError('请只选要核对的片段，第一段不超过 5000 字，第二段不超过 8000 字。');
      final candidates = rank ? service.rankLocally(a, b) : const <String>[];
      if (rank && (candidates.length < 2 || candidates.length > 12))
        throw StateError('请提供 2 至 12 段材料，每段之间空一行。');
      if (v['mode'] == 'ai') {
        final result = await service.check(textA: a, textB: b, mode: mode);
        if (const ['exception', 'judge_exception', 'empty_judge_response']
            .contains(result.errorType))
          throw StateError('模型未返回可用结果，请检查语义精判配置，或选择仅在本机预检。');
        return WorkResult(
            text: '模型参考 · ${result.relationLabel}。${_excerpt(result.reason)}',
            next: rank
                ? '回到原文核对优先候选「${_excerpt(result.textB)}」。'
                : '回到原文核对 ${_excerpt(result.keyDifference)}',
            recordId: result.id?.toString() ?? '',
            data: {'mode': mode.id});
      }
      if (rank) {
        return WorkResult(
            text:
                '本机预检 · 优先核对以下资料\n${candidates.take(3).map(_excerpt).join('\n')}',
            next: '核对第一段材料的来源和适用条件。',
            data: {'count': candidates.length});
      }
      final local = service.compareLocally(a, b);
      return WorkResult(
          text: '本机预检 · ${local.common} ${local.difference}',
          next: title ? '对照正文确认标题没有放大结论。' : '回到来源核对人物、时间、数量与限制条件。',
          data: {'relation': local.relation});
    },
  );
}

WorkTask _experience(WorkOrder o) => WorkTask(
      title: '人生注解 · 解读自选经历',
      description: '仅将下方自选经历、情绪与场景发给你在应用中配置的 AI。请删去不愿分享的信息。不会读取日记。',
      fields: [
        WorkField('event', '我愿意分享的经历', initial: o.fact, lines: 3),
        WorkField('emotion', '情绪',
            required: false,
            options: {for (final item in lifeNoteEmotionOptions) item: item}),
        WorkField('scene', '场景',
            required: false,
            options: {for (final item in lifeNoteSceneOptions) item: item}),
        const WorkField('consent', '使用模型', options: {'yes': '同意发送上面选定的内容'}),
      ],
      button: '发送给 AI 并带回建议',
      submit: (v) async {
        if (v['consent'] != 'yes') throw StateError('请先确认是否愿意向配置的 AI 发送所选内容。');
        final report = await LifeNoteAiService().analyze(
            experience: v['event']!,
            selectedEmotions: [
              if ((v['emotion'] ?? '').isNotEmpty) v['emotion']!
            ],
            sceneTags: [
              if ((v['scene'] ?? '').isNotEmpty) v['scene']!
            ]);
        if (_needsSupport(report.safetyLevel)) return _support;
        if (o.operation == '24.3' && report.healingBooks.isNotEmpty) {
          final book = report.healingBooks.first;
          return WorkResult(
              text: 'AI 推荐，出处待核对 · ${book.title} ${book.author}',
              next: book.readingTip);
        }
        if (o.operation == '24.2' && report.relatedThoughts.isNotEmpty) {
          final thought = report.relatedThoughts.first;
          return WorkResult(
              text: '观点参考 · ${thought.title}。${thought.reason}',
              next: thought.useCase);
        }
        final text = [
          report.gentleReframe,
          report.summary,
          ...report.deeperNeeds
        ].where((s) => s.trim().isNotEmpty).firstOrNull;
        if (text == null) throw StateError('人生注解未返回可用内容，请检查应用内 AI 配置。');
        return WorkResult(
            text: 'AI 视角，供本人核对 · $text',
            next: report.smallPractices.firstOrNull ?? '');
      },
    );

WorkTask _will(WorkOrder o) {
  final matches = {
    for (final p in kWillProblemPaths)
      for (final t in WillRouteResolver.recommendedTasksForProblem(p))
        '${p.title}/${t.title}': t,
  };
  return WorkTask(
    title: '按困难匹配意志训练',
    writes: true,
    description: '任选一个与当前障碍匹配的训练，把起步信号转成个人预案。不会覆盖原来的训练计划。',
    fields: [
      WorkField('task', '我遇到的困难和训练', options: {
        for (final e in matches.entries) e.key: '${e.key} · ${e.value.action}'
      }),
      WorkField('if', '我注意到什么时启动？', initial: o.need),
      WorkField('then', '我愿意开始做的动作', initial: _step(o)),
      _save,
    ],
    submit: (v) async {
      final task = matches[v['task']]!;
      final step = '${task.action} ${v['then']}';
      return _returnRecord(
          o,
          v,
          WorkResult(
              kind: 'cue',
              text: '${task.title} · 当${v['if']}时。${task.review}',
              next: step,
              data: {
                'training': task.title,
                'when': v['if'],
                'response': step
              }),
          () => WillDao(database: o.db).addPlanIfVacant(
              taskTitle: task.title, ifText: v['if']!, thenText: step));
    },
  );
}

WorkTask _tiers(WorkOrder o) {
  final actions =
      goalActionSeedTemplates.map(GoalActionTemplate.fromRow).toList();
  final concepts = {
    for (final c in goalConceptSeedCards.map(GoalConceptCard.fromRow))
      if (actions.any((a) => a.conceptId == c.conceptId)) c.conceptId: c
  };
  return WorkTask(
    title: '选择行动强度',
    description: '用目标人生的行动模板决定今天的投入量，保留目标原本的验收条件。',
    fields: [
      WorkField('concept', '选择当前需要练习的部分', options: {
        for (final c in concepts.values) c.conceptId: c.conceptTitle
      }),
      const WorkField('level', '投入强度',
          options: {'0': '微行动', '1': '标准行动', '2': '进阶行动'}),
      WorkField('target', '应用到哪一步？', initial: _step(o)),
    ],
    submit: (v) async {
      final c = concepts[v['concept']]!;
      final tier = buildActionTiers(
          c,
          actions
              .where((a) => a.conceptId == c.conceptId)
              .toList())[int.parse(v['level']!)];
      final action = tier.action;
      return WorkResult(
          kind: 'plan',
          text:
              '${tier.levelLabel} · ${action.actionTitle}，约 ${action.durationMin} 分钟。${tier.emphasis}',
          next: '针对「${v['target']}」${action.steps.join(' → ')}',
          data: {'template': action.actionId, 'level': tier.levelLabel});
    },
  );
}
