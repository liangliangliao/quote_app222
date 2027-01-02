import 'package:flutter/material.dart';
import 'contract.dart';
import '../../self_determination_growth/self_determination_growth_home_page.dart';
import '../../boundary_action_coach/boundary_action_coach_home_page.dart';
import '../../boundary_practice/boundary_practice_home_page.dart';
import '../../new_tablets/new_tablets_home_page.dart';
import '../../adaptation_compass/adaptation_compass_home_page.dart';
import '../../defense_compass/defense_compass_home_page.dart';
import '../../realistic_positivity_os/realistic_positivity_os_home_page.dart';
import '../../woop_action_engine/woop_action_engine_home_page.dart';
import '../../action_mind/action_mind_home_page.dart';
import '../../act_compass/act_compass_home_page.dart';
import '../../second_thought/second_thought_home_page.dart';
import '../../mi_growth/mi_growth_home_page.dart';
import '../../sustainable_excellence/sustainable_excellence_home_page.dart';
import '../../realistic_optimism_training/realistic_optimism_training_home_page.dart';
import '../../realistic_optimism_module/realistic_optimism_home_page.dart';
import '../../cognitive_consistency/cognitive_consistency_home_page.dart';
import '../../shame_transform/shame_transform_home_page.dart';
import '../../shame_transform/shame_transform_dao.dart';
import '../../shame_transform/shame_transform_models.dart';
import '../../realistic_optimism_training/realistic_optimism_training_experience_pages.dart';
import '../../realistic_positivity_os/realistic_positivity_os_workbench_page.dart';
import '../../woop_action_engine/woop_action_extra_pages.dart';
import '../../woop_action_engine/woop_action_v7_pages.dart';
import '../../woop_action_engine/woop_action_models.dart';
import '../../sustainable_excellence/sustainable_excellence_pages.dart';

String _action(WorkOrder o) => o.first.trim().isNotEmpty ? o.first : o.action;
String _input(WorkOrder o) => (<String>{
      o.goal.trim(),
      _action(o).trim(),
      o.need.trim(),
      o.sourceText.trim(),
      o.fact.trim(),
    }..remove(''))
        .join('\n');

final drawerPages = <OriginalAction>[
  OriginalAction(
      '1.needs',
      '三种基本需要',
      (c, o) => pushOriginal(
          c,
          o,
          SelfDeterminationGrowthHomePage(
            initialTab: 1,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['1.1'],
      hint: '评估自主、胜任与关系需要，找出最需要支持的一项',
      usesGoal: true),
  OriginalAction(
      '1.reason',
      '我的动机与最小行动',
      (c, o) => pushOriginal(
          c,
          o,
          SelfDeterminationGrowthHomePage(
            initialTab: 2,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['1.2', '1.3'],
      hint: '区分外部要求和自愿选择，可带回最小一步',
      usesGoal: true),
  OriginalAction(
      '1.coach',
      '拖延情境教练',
      (c, o) => pushOriginal(
          c,
          o,
          SelfDeterminationGrowthHomePage(
            initialTab: 3,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['1.3'],
      hint: '已经选好目标，却迟迟不愿开始',
      usesGoal: true),
  OriginalAction(
      '1.recovery',
      '失败后重新起步',
      (c, o) => pushOriginal(
          c,
          o,
          SelfDeterminationGrowthHomePage(
            initialTab: 4,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['1.4'],
      hint: '先处理挫败感，再缩小行动',
      usesGoal: true),
  OriginalAction(
      '1.identity',
      '成长叙事',
      (c, o) => pushOriginal(
          c,
          o,
          SelfDeterminationGrowthHomePage(
            initialTab: 5,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['1.2'],
      hint: '记录我愿意成为谁',
      usesGoal: true),
  OriginalAction(
      '2.event',
      '人际事件教练',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryActionCoachHomePage(
            initialTab: 1,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['2.2', '2.3'],
      hint: '补充对方的请求、自己的感受和真实需要',
      usesGoal: true),
  OriginalAction(
      '2.responsibility',
      '双方责任地图',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryActionCoachHomePage(
            initialTab: 2,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['2.1'],
      hint: '分清自己的责任和可以选择提供的帮助',
      usesGoal: true),
  OriginalAction(
      '2.script',
      '表达与后果',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryActionCoachHomePage(
            initialTab: 3,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['2.2'],
      hint: '选择拒绝、协商或退出的说法',
      usesGoal: true),
  OriginalAction(
      '2.support',
      '角色与支持',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryActionCoachHomePage(
            initialTab: 4,
            initialGoal: o.goal,
            initialInput: _input(o),
          )),
      keys: const ['2.3'],
      hint: '确认由谁提供支持以及何时求助',
      usesGoal: true),
  OriginalAction(
      '3.rehearse',
      '预演对方反应',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块六补充：对方反应预演训练器',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.1'],
      hint: '已有说法，先演练被质疑或被拒绝时的回应',
      usesGoal: true),
  OriginalAction(
      '3.script',
      '生成边界话术',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块四：边界话术生成器',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.1'],
      hint: '还没想好第一句话时，比较温和、坚定等表达',
      usesGoal: true),
  OriginalAction(
      '3.board',
      '执行提醒与行动看板',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块五补充：执行提醒与行动看板',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.2'],
      hint: '跟踪已经安排的边界行动',
      usesGoal: true),
  OriginalAction(
      '3.plan',
      '安排表达与后果',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块五：行动与后果跟踪',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.2'],
      hint: '设定何时说以及对方不接受时怎么做',
      usesGoal: true),
  OriginalAction(
      '3.guilt',
      '内疚处理',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块六：不适感与内疚管理',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.3'],
      hint: '分开拒绝之后发生的事实和自己的解释',
      usesGoal: true),
  OriginalAction(
      '3.review',
      '表达后复盘',
      (c, o) => pushOriginal(
          c,
          o,
          BoundaryPracticeHomePage(
              initialSection: '模块七补充：每日边界复盘打卡',
              initialInput: _input(o),
              initialAction: _action(o))),
      keys: const ['3.4'],
      hint: '核对承诺、边界和实际结果',
      usesGoal: true),
  OriginalAction(
      '4.rewrite',
      '打碎旧标准与书写新榜',
      (c, o) => pushOriginal(
          c,
          o,
          NewTabletsHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['4.1', '4.2'],
      hint: '识别自己的判断依据，写下想验证的新标准',
      usesGoal: true),
  OriginalAction(
      '4.promise',
      '新增与兑现自主承诺',
      (c, o) => pushOriginal(
          c,
          o,
          NewTabletsHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['4.3'],
      hint: '把新标准变成愿意兑现、有周期的承诺',
      usesGoal: true),
  OriginalAction(
      '4.repair',
      '罪感转责任',
      (c, o) => pushOriginal(
          c,
          o,
          NewTabletsHomePage(
            initialTab: 6,
            initialInput: _input(o),
          )),
      keys: const ['4.3'],
      hint: '违约后先找到可修复的部分',
      usesGoal: true),
  OriginalAction(
      '4.create',
      '记录创造输出',
      (c, o) => pushOriginal(
          c,
          o,
          NewTabletsHomePage(
            initialTab: 7,
            initialInput: _input(o),
          )),
      keys: const ['4.4'],
      hint: '已经有作品或决定，把它关联到新的标准',
      usesGoal: true),
  OriginalAction(
      '5.analyse',
      '适应方式分析',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['5.1'],
      hint: '从一件具体压力事件开始，辨认适应方式',
      usesGoal: true),
  OriginalAction(
      '5.reality',
      '防御与现实',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['5.1'],
      hint: '区分客观事实和保护自己的解释',
      usesGoal: true),
  OriginalAction(
      '5.conflict',
      '冲突转化',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['5.1', '5.2'],
      hint: '找出冲突中可以改变的回应',
      usesGoal: true),
  OriginalAction(
      '5.relationship',
      '关系修复记录',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['5.2'],
      hint: '记录信任、亲密、支持与边界',
      usesGoal: true),
  OriginalAction(
      '5.balance',
      '四维平衡记录',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['5.3'],
      hint: '对照工作、关系、玩乐与身体负荷',
      usesGoal: true),
  OriginalAction(
      '5.review',
      '复盘与安全',
      (c, o) => pushOriginal(
          c,
          o,
          AdaptationCompassHomePage(
            initialTab: 8,
            initialInput: _input(o),
          )),
      keys: const ['5.4'],
      hint: '核对近期行动与适应变化',
      usesGoal: true),
  OriginalAction(
      '6.protect',
      '保护机制与代价',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['6.1'],
      hint: '分析一次具体反应在保护什么',
      usesGoal: true),
  OriginalAction(
      '6.practice',
      '成熟替代训练',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['6.2'],
      hint: '练习更合适的防御与表达',
      usesGoal: true),
  OriginalAction(
      '6.action',
      '跟进替代动作',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['6.2'],
      hint: '查看实施状态并记录实际效果',
      usesGoal: true),
  OriginalAction(
      '6.library',
      '防御库',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['6.1'],
      hint: '比较不同保护机制和常见误区',
      usesGoal: true),
  OriginalAction(
      '6.relationship',
      '关系中的防御',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['6.1'],
      hint: '当问题发生在亲密互动时，关注关系模式',
      usesGoal: true),
  OriginalAction(
      '6.report',
      '防御趋势与报告',
      (c, o) => pushOriginal(
          c,
          o,
          DefenseCompassHomePage(
            initialTab: 8,
            initialInput: _input(o),
          )),
      keys: const ['6.3'],
      hint: '结合过去多次记录回看变化',
      usesGoal: true),
  OriginalAction(
      '7.reality',
      '事件与解释拆分',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'reality_lens', initialInput: _input(o))),
      keys: const ['7.1'],
      hint: '把事实、主观解释和忽略的信息分开',
      usesGoal: true),
  OriginalAction(
      '7.resources',
      '重写问题，发现资源',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'question_reframing', initialInput: _input(o))),
      keys: const ['7.2'],
      hint: '从卡住的问题里找出可用支持与机会',
      usesGoal: true),
  OriginalAction(
      '7.change',
      '改变实验室',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'change_lab', initialInput: _input(o))),
      keys: const ['7.3'],
      hint: '把想改变的模式转为可验证的实验',
      usesGoal: true),
  OriginalAction(
      '7.first',
      '行为优先练习',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'behavior_first', initialInput: _input(o))),
      keys: const ['7.3', '7.4'],
      hint: '动力不足时，设计一个能开始的动作',
      usesGoal: true),
  OriginalAction(
      '7.emotion',
      '处理情绪',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'emotional_processing',
              initialInput: _input(o))),
      keys: const ['7.2'],
      hint: '先容纳事件带来的感受，暂缓制定计划',
      usesGoal: true),
  OriginalAction(
      '7.belief',
      '检验信念与反应',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsWorkbenchPage(
              initialSceneType: 'abc_change', initialInput: _input(o))),
      keys: const ['7.1'],
      hint: '检查事件、信念、情绪和行为的联系',
      usesGoal: true),
  OriginalAction(
      '7.experiment',
      '长期实验与打卡',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsHomePage(
            initialTab: 6,
            initialInput: _input(o),
          )),
      keys: const ['7.3'],
      hint: '在既有实验中记录连续实践',
      usesGoal: true),
  OriginalAction(
      '7.evidence',
      '行动卡与证据',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticPositivityOsHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['7.4'],
      hint: '根据已有训练卡记录行动证据',
      usesGoal: true),
  OriginalAction('8.wizard', '填写愿望、障碍与如果就预案', (c, o) => _woop(c, o),
      keys: const ['8.1', '8.2'],
      hint: '把当前目标、验收标准和第一步带入可编辑的行动卡',
      usesGoal: true),
  OriginalAction(
      '8.map',
      '愿望地图',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionWishMapPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.1'],
      hint: '定位已经建立的愿望与障碍',
      usesGoal: false),
  OriginalAction(
      '8.plan',
      '如果就预案库',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionPlanLibraryPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.2'],
      hint: '已有行动卡时，选择并调整预案',
      usesGoal: false),
  OriginalAction(
      '8.simulate',
      '触发模拟器',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionTriggerSimulatorPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.2', '8.3'],
      hint: '预演障碍出现时是否能执行预案',
      usesGoal: false),
  OriginalAction(
      '8.daily',
      '今日执行与打卡',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionDailyCockpitPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.3'],
      hint: '记录今天的预案是否执行',
      usesGoal: false),
  OriginalAction(
      '8.review',
      '愿望与障碍复盘',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionReviewCenterPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.4'],
      hint: '比较预期障碍和实际阻力，修正预案',
      usesGoal: false),
  OriginalAction(
      '8.radar',
      '重复障碍雷达',
      (c, o) => pushOriginal(
          c,
          o,
          WoopActionObstacleRadarPage(
              onOpenCard: (card) =>
                  pushOriginal(c, o, WoopActionCardDetailPage(card: card)))),
      keys: const ['8.5'],
      hint: '多次失败时，检查高频阻碍',
      usesGoal: false),
  OriginalAction(
      '9.goals',
      '目标地图',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['9.1'],
      hint: '梳理表层愿望和深层动机',
      usesGoal: true),
  OriginalAction(
      '9.plan',
      '执行意图与计划状态',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['9.2', '9.4'],
      hint: '设定触发条件、行动、备选方案和状态',
      usesGoal: true),
  OriginalAction(
      '9.emotion',
      '情绪资源记录',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['9.3'],
      hint: '记录受阻目标、情绪信号与恢复动作',
      usesGoal: true),
  OriginalAction(
      '9.review',
      '执行回顾',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 7,
            initialInput: _input(o),
          )),
      keys: const ['9.5'],
      hint: '查看落差、原因和下一次应对',
      usesGoal: true),
  OriginalAction(
      '9.tool',
      '选择行动心理工具',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['9.6'],
      hint: '反复受阻时根据问题选择训练',
      usesGoal: true),
  OriginalAction(
      '9.life',
      '目标冲突与取舍',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 6,
            initialInput: _input(o),
          )),
      keys: const ['9.1'],
      hint: '多个目标冲突时决定主次',
      usesGoal: true),
  OriginalAction(
      '9.coach',
      '行动心理教练',
      (c, o) => pushOriginal(
          c,
          o,
          ActionMindHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['9.1', '9.6'],
      hint: '从具体情境生成目标和实施计划',
      usesGoal: true),
  OriginalAction(
      '10.check',
      '心理灵活性教练',
      (c, o) => pushOriginal(
          c,
          o,
          ActCompassHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['10.1'],
      hint: '识别困扰中卡住的心理过程',
      usesGoal: true),
  OriginalAction(
      '10.practice',
      '当下练习',
      (c, o) => pushOriginal(
          c,
          o,
          ActCompassHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['10.2'],
      hint: '接纳感受、松开念头或把注意力带回当下',
      usesGoal: true),
  OriginalAction(
      '10.experiment',
      '价值行动实验',
      (c, o) => pushOriginal(
          c,
          o,
          ActCompassHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['10.3'],
      hint: '在不适仍存在时尝试一个有价值的动作',
      usesGoal: true),
  OriginalAction(
      '10.values',
      '价值罗盘',
      (c, o) => pushOriginal(
          c,
          o,
          ActCompassHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['10.3'],
      hint: '先选想靠近的价值方向',
      usesGoal: true),
  OriginalAction(
      '10.review',
      '承诺行动复盘',
      (c, o) => pushOriginal(
          c,
          o,
          ActCompassHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['10.4'],
      hint: '观察经历、价值与下一次行动',
      usesGoal: true),
  OriginalAction(
      '11.values',
      '价值地图',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['11.1'],
      hint: '辨认两难处境中各自珍视的价值',
      usesGoal: true),
  OriginalAction(
      '11.capture',
      '保存矛盾情境',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 0,
            initialInput: _input(o),
          )),
      keys: const ['11.2'],
      hint: '把既想行动又想退缩的情境写清楚',
      usesGoal: true),
  OriginalAction(
      '11.diagnose',
      '四型矛盾诊断',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 1,
            initialInput: _input(o),
          )),
      keys: const ['11.2'],
      hint: '判断冲突的性质',
      usesGoal: true),
  OriginalAction(
      '11.voices',
      '内在委员会',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['11.1', '11.5'],
      hint: '听清想前进与想保护自己的声音',
      usesGoal: true),
  OriginalAction(
      '11.experiment',
      '小规模行动实验',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 6,
            initialInput: _input(o),
          )),
      keys: const ['11.3'],
      hint: '暂不做最终决定，先试一次',
      usesGoal: true),
  OriginalAction(
      '11.review',
      '回看选择',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 7,
            initialInput: _input(o),
          )),
      keys: const ['11.4'],
      hint: '复盘试探结果和仍有顾虑的部分',
      usesGoal: true),
  OriginalAction(
      '11.social',
      '社会影响与旧标准',
      (c, o) => pushOriginal(
          c,
          o,
          SecondThoughtHomePage(
            initialTab: 8,
            initialInput: _input(o),
          )),
      keys: const ['11.5'],
      hint: '核对顾虑来自自身需要还是外部要求',
      usesGoal: true),
  OriginalAction(
      '12.reasons',
      '改变语言',
      (c, o) => pushOriginal(
          c,
          o,
          MiGrowthHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['12.1'],
      hint: '辨认自己想改变的理由和保留意见',
      usesGoal: true),
  OriginalAction(
      '12.focus',
      '焦点地图',
      (c, o) => pushOriginal(
          c,
          o,
          MiGrowthHomePage(
            initialTab: 2,
            initialInput: _input(o),
          )),
      keys: const ['12.2'],
      hint: '选择最愿意处理的问题，判断是否准备好行动',
      usesGoal: true),
  OriginalAction(
      '12.steps',
      '小步行动',
      (c, o) => pushOriginal(
          c,
          o,
          MiGrowthHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['12.3'],
      hint: '约定时间、地点、时长和备选方案',
      usesGoal: true),
  OriginalAction(
      '12.review',
      '实践回访',
      (c, o) => pushOriginal(
          c,
          o,
          MiGrowthHomePage(
            initialTab: 5,
            initialInput: _input(o),
          )),
      keys: const ['12.4'],
      hint: '记录做到了什么、卡在哪里和如何调整',
      usesGoal: true),
  OriginalAction(
      '12.report',
      '成长报告',
      (c, o) => pushOriginal(
          c,
          o,
          MiGrowthHomePage(
            initialTab: 6,
            initialInput: _input(o),
          )),
      keys: const ['12.4'],
      hint: '从多次回访里寻找有效的改变条件',
      usesGoal: true),
  OriginalAction(
      '13.case',
      '建立卓越实验',
      (c, o) => pushOriginal(
          c,
          o,
          SustainableExcellenceHomePage(
              initialTask: '建立卓越实验', initialInput: _input(o))),
      keys: const ['13.1'],
      hint: '把已有目标或待办整理成可追踪案例',
      usesGoal: true),
  OriginalAction(
      '13.check',
      '完美主义检查',
      (c, o) => pushOriginal(
          c,
          o,
          SustainableExcellenceHomePage(
              initialTask: '完美主义检查', initialInput: _input(o))),
      keys: const ['13.2'],
      hint: '选择案例，检查哪些标准会阻止开始',
      usesGoal: true),
  OriginalAction(
      '13.process',
      '过程重构',
      (c, o) => pushOriginal(
          c,
          o,
          SustainableExcellenceHomePage(
              initialTask: '过程重构', initialInput: _input(o))),
      keys: const ['13.3'],
      hint: '重新设计过程中的反馈与掌控感',
      usesGoal: true),
  OriginalAction(
      '13.recovery',
      '恢复计划',
      (c, o) => pushOriginal(
          c,
          o,
          SustainableExcellenceHomePage(
              initialTask: '恢复计划', initialInput: _input(o))),
      keys: const ['13.4'],
      hint: '查看恢复节律并记录实际恢复',
      usesGoal: true),
  OriginalAction(
      '13.experiment',
      '行动实验与待办',
      (c, o) => pushOriginal(
          c,
          o,
          SustainableExcellenceHomePage(
              initialTask: '行动实验与待办', initialInput: _input(o))),
      keys: const ['13.5'],
      hint: '选择具体实验，执行或确认写入待办',
      usesGoal: true),
  OriginalAction(
      '13.review',
      '卓越实验周复盘',
      (c, o) =>
          pushOriginal(c, o, const SustainableReviewPage(reviewType: 'weekly')),
      keys: const ['13.4'],
      hint: '从一周实验中总结恢复和执行节律',
      usesGoal: false),
  OriginalAction(
      '14.forecast',
      '失败免疫实验室',
      (c, o) =>
          pushOriginal(c, o, FailureImmunityLabPage(extraContext: _input(o))),
      keys: const ['14.1', '14.4'],
      hint: '对照事前预测、实际结果与恢复经历',
      usesGoal: true),
  OriginalAction(
      '14.environment',
      '清理环境干扰',
      (c, o) =>
          pushOriginal(c, o, EnvironmentWallPage(extraContext: _input(o))),
      keys: const ['14.2'],
      hint: '记录诱因、清理动作和替代提示',
      usesGoal: true),
  OriginalAction(
      '14.process',
      '过程行动计划',
      (c, o) => pushOriginal(
          c,
          o,
          ProcessActionPlannerPage(
              initialGoal: o.goal, extraContext: _input(o))),
      keys: const ['14.1'],
      hint: '设置五分钟行动和接下来的三个步骤',
      usesGoal: true),
  OriginalAction(
      '14.today',
      '今天的一件事',
      (c, o) =>
          pushOriginal(c, o, RotTodayOneThingPage(initialText: _input(o))),
      keys: const ['14.1'],
      hint: '把当前困难缩成今天一个可执行动作',
      usesGoal: true),
  OriginalAction(
      '14.evidence',
      '行动后的证据',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismTrainingHomePage(
            initialTab: 3,
            initialInput: _input(o),
          )),
      keys: const ['14.3'],
      hint: '查看完成情况和记录的行动证据',
      usesGoal: true),
  OriginalAction(
      '14.weekly',
      '恢复与趋势周报',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismTrainingHomePage(
            initialTab: 4,
            initialInput: _input(o),
          )),
      keys: const ['14.4'],
      hint: '通过过去一周记录观察恢复进展',
      usesGoal: true),
  OriginalAction(
      '15.reframe',
      '重构期待',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismHomePage(
              initialTask: '重构期待', initialInput: _input(o))),
      keys: const ['15.1'],
      hint: '对照旧信念、资源、风险和可控因素',
      usesGoal: true),
  OriginalAction(
      '15.done',
      '行动日志',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismHomePage(
              initialTask: '行动日志', initialInput: _input(o))),
      keys: const ['15.2'],
      hint: '选择挑战后记录真实完成证据',
      usesGoal: true),
  OriginalAction(
      '15.blocked',
      '记录受阻',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismHomePage(
              initialTask: '记录受阻', initialInput: _input(o))),
      keys: const ['15.2'],
      hint: '选择未完成的挑战，记录阻碍',
      usesGoal: true),
  OriginalAction(
      '15.review',
      '失败复盘',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismHomePage(
              initialTask: '失败复盘', initialInput: _input(o))),
      keys: const ['15.3'],
      hint: '检查失败解释并决定下一次怎样调整',
      usesGoal: true),
  OriginalAction(
      '15.baseline',
      '记录基线',
      (c, o) => pushOriginal(
          c,
          o,
          RealisticOptimismHomePage(
              initialTask: '记录基线', initialInput: _input(o))),
      keys: const ['15.4'],
      hint: '记录今日情绪与行动基线',
      usesGoal: false),
  OriginalAction(
      '16.evidence',
      '证据账本',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 4,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: '')),
      keys: const ['16.1'],
      hint: '关联实际行动和想坚持的价值',
      usesGoal: true),
  OriginalAction(
      '16.radar',
      '失调雷达',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 1,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: '')),
      keys: const ['16.2'],
      hint: '比较自己重视的事和真实行为',
      usesGoal: true),
  OriginalAction(
      '16.check',
      '诚实校验',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 6,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: '')),
      keys: const ['16.3'],
      hint: '区分合理解释和需要核对的事实',
      usesGoal: true),
  OriginalAction(
      '16.identity',
      '身份冲突重构',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 2,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: 'identity_conflict')),
      keys: const ['16.4'],
      hint: '对照原来的自我叙述和新行动',
      usesGoal: true),
  OriginalAction(
      '16.protect',
      '心理功能分析',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 2,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: 'psychological_function')),
      keys: const ['16.5'],
      hint: '先理解冲突在保护什么，再考虑是否改变',
      usesGoal: true),
  OriginalAction(
      '17.method',
      '选择失调解决方法',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 9,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: '')),
      keys: const ['17.1'],
      hint: '从当前情境筛选方法并形成行动契约',
      usesGoal: true),
  OriginalAction(
      '17.test',
      '反态度行为实验',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 2,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: 'counter_attitudinal_experiment')),
      keys: const ['17.2'],
      hint: '用实际行为检验原来的信念',
      usesGoal: true),
  OriginalAction(
      '17.relation',
      '人际平衡分析',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 2,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: 'interpersonal_balance')),
      keys: const ['17.3'],
      hint: '分开对人的态度、争议和关系边界',
      usesGoal: true),
  OriginalAction(
      '17.report',
      '一致性报告',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 7,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: '')),
      keys: const ['17.4'],
      hint: '检验使用方法后出现的变化',
      usesGoal: true),
  OriginalAction(
      '17.sunk',
      '沉没成本检验',
      (c, o) => pushOriginal(
          c,
          o,
          CognitiveConsistencyHomePage(
              initialTabIndex: 2,
              initialGoal: o.goal,
              initialContext: _input(o),
              initialScene: 'sunk_cost')),
      keys: const ['17.1'],
      hint: '检查过去的投入是否影响当前取舍',
      usesGoal: true),
  OriginalAction(
      '18.name',
      '为情境命名',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.shameNaming,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.1'],
      hint: '先描述发生了什么和身体反应',
      usesGoal: true),
  OriginalAction(
      '18.aid',
      '情绪急救',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.firstAid,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.1'],
      hint: '先安稳自己，暂时不分析责任',
      usesGoal: true),
  OriginalAction(
      '18.cycle',
      '识别回避链',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.avoidanceCycle,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.2'],
      hint: '辨认回避解决的短期问题与后来的代价',
      usesGoal: true),
  OriginalAction(
      '18.responsibility',
      '区分健康责任',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.healthyResponsibility,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.3'],
      hint: '核对需要承担与可以放下的责任',
      usesGoal: true),
  OriginalAction(
      '18.repair',
      '关系修复',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.bridgeRepair,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.3'],
      hint: '当受挫涉及关系时，确定可以尝试的修复',
      usesGoal: true),
  OriginalAction(
      '18.identity',
      '重建身份记录',
      (c, o) => pushOriginal(
          c,
          o,
          ShameTransformFlowPage(
              scene: ShameScene.identityRebuild,
              initialInput: _input(o),
              initialGoal: o.goal)),
      keys: const ['18.4'],
      hint: '用可观察的行动修订关于自己的判断',
      usesGoal: true),
  OriginalAction(
      '18.evidence',
      '身份与行动证据墙',
      (c, o) =>
          pushOriginal(c, o, ShameEvidenceWallPage(dao: ShameTransformDao())),
      keys: const ['18.4'],
      hint: '回看自己已经做过的行动证据',
      usesGoal: false),
  OriginalAction(
      '19.quotes',
      '中国传统思想名言检索',
      (c, o) => pushOriginal(
          c,
          o,
          _QuoteSearch(order: o, topic: '中国传统思想', keywords: const [
            '孔子',
            '孟子',
            '庄子',
            '老子',
            '王阳明',
            '荀子',
            '儒家',
            '道家'
          ])),
      keys: const [],
      hint: '原模块是预告页，改用已有名言库检索；按作者、主题筛选，自己决定是否引用',
      usesGoal: false),
  OriginalAction(
      '20.quotes',
      '西方哲学名言检索',
      (c, o) => pushOriginal(
          c,
          o,
          _QuoteSearch(order: o, topic: '西方哲学', keywords: const [
            '萨特',
            '叔本华',
            '尼采',
            '柏拉图',
            '亚里士多德',
            '苏格拉底',
            '斯多葛'
          ])),
      keys: const [],
      hint: '原模块是预告页，改用已有名言库检索；按作者、主题筛选，自己决定是否引用',
      usesGoal: false),
  OriginalAction(
      '21.quotes',
      '心理学名言检索',
      (c, o) => pushOriginal(
          c,
          o,
          _QuoteSearch(order: o, topic: '心理学', keywords: const [
            '沙哈尔',
            '心理学',
            '塞利格曼',
            '罗杰斯',
            '弗洛伊德',
            '阿德勒',
            '马斯洛'
          ])),
      keys: const [],
      hint: '原模块是预告页，改用已有名言库检索；按作者、主题筛选，自己决定是否引用',
      usesGoal: false),
];
Future<OriginalResult?> _woop(BuildContext context, WorkOrder order) async {
  final card = await pushOriginal(
    context,
    order,
    WoopActionManualWizardPage(
      initialWish: order.goal,
      initialOutcome: order.standard,
      initialObstacle: order.need,
      initialAction: _action(order),
    ),
  );
  if (card is! WoopActionCard) return null;
  return OriginalResult(
    recordId: card.id.toString(),
    text: [
      card.wish,
      if (card.outcome.isNotEmpty) '期望结果 ${card.outcome}',
      if (card.obstacle.isNotEmpty) '障碍 ${card.obstacle}',
      if (card.planIf.isNotEmpty && card.planThen.isNotEmpty)
        '如果${card.planIf}，就${card.planThen}',
    ].join('\n'),
    next: card.firstAction,
  );
}

// Modules 19–21 have no original feature beyond a coming-soon placeholder.
// Reference the existing local quote table without changing any quote tasks.
class _QuoteSearch extends StatefulWidget {
  const _QuoteSearch(
      {required this.order, required this.topic, required this.keywords});
  final WorkOrder order;
  final String topic;
  final List<String> keywords;
  @override
  State<_QuoteSearch> createState() => _QuoteSearchState();
}

class _QuoteSearchState extends State<_QuoteSearch> {
  final _query = TextEditingController();
  late Future<List<Map<String, Object?>>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<List<Map<String, Object?>>> _load() {
    final query = _query.text.trim();
    final words = query.isEmpty ? widget.keywords : [query];
    final fields = ['author_name', 'theme', 'source_from', 'content'];
    final terms = <String>[];
    final args = <String>[];
    for (final word in words) {
      for (final field in fields) {
        terms.add("instr(lower(coalesce($field,'')),lower(?))>0");
        args.add(word);
      }
    }
    return widget.order.db.query('quotes',
        columns: ['id', 'author_name', 'content', 'source_from'],
        where: "trim(content) <> '' AND (${terms.join(' OR ')})",
        whereArgs: args,
        orderBy: 'id DESC',
        limit: 60);
  }

  void _search(String query) {
    _query.value = TextEditingValue(
        text: query, selection: TextSelection.collapsed(offset: query.length));
    setState(() {
      _rows = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.topic} · 本地名言库')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: _query,
            onSubmitted: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
                labelText: '检索作者、主题、出处或原文',
                prefixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: '搜索',
                    onPressed: () => _search(_query.text)),
                suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: '恢复分类',
                    onPressed: () => _search('')))),
        const SizedBox(height: 12),
        Wrap(spacing: 6, children: [
          for (final word in widget.keywords)
            ChoiceChip(
                label: Text(word),
                selected: _query.text == word,
                onSelected: (v) => _search(v ? word : '')),
        ]),
        const Text('从已有名言中选择参考，返回即可跳过。每次最多显示最近 60 条。'),
        FutureBuilder<List<Map<String, Object?>>>(
            future: _rows,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (s.hasError)
                return TextButton(
                    onPressed: () => _search(_query.text),
                    child: const Text('暂时无法读取名言库，点击重试'));
              if (s.requireData.isEmpty)
                return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('本地名言库没有匹配内容，可更换关键词或直接返回。'));
              return Column(
                  children: [for (final row in s.requireData) _quote(row)]);
            }),
      ]),
    );
  }

  Widget _quote(Map<String, Object?> row) {
    final content = row['content'].toString();
    final source = [row['author_name'], row['source_from']]
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join(' · ');
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(content),
                  if (source.isNotEmpty)
                    Text(source, style: Theme.of(context).textTheme.bodySmall),
                  Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                          onPressed: () {
                            Navigator.pop(
                                context,
                                OriginalResult(
                                    text: [
                                      content,
                                      if (source.isNotEmpty) source
                                    ].join('\n'),
                                    recordId: row['id'].toString()));
                          },
                          child: const Text('带回这条参考'))),
                ])));
  }
}
