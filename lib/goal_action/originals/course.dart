import 'package:flutter/material.dart';

import '../../behavior_tracking/behavior_tracking_home_page.dart';
import '../../behavior_tracking/behavior_tracking_models.dart';
import '../../belief_lab/belief_concepts_page.dart';
import '../../belief_lab/belief_diagnose_page.dart';
import '../../belief_lab/belief_episode_list_page.dart';
import '../../belief_lab/belief_mission_list_page.dart';
import '../../belief_lab/belief_stats_page.dart';
import '../../change_lab/ui/change_lab_shell_page.dart';
import '../../concept_engine/action_engine/pages/action_engine_home_page.dart';
import '../../concept_engine/action_engine/pages/action_growth_page.dart';
import '../../concept_engine/cabins/training_growth_archive_page.dart';
import '../../concept_engine/cabins/training_hub_page.dart';
import '../../concept_engine/concept_engine_session_page.dart';
import '../../concept_engine/concept_engine_world_page.dart';
import '../../conscious_change/conscious_change_home_page.dart';
import '../../conscious_change/interactive_image/interactive_image_home_page.dart';
import '../../conscious_change/remote_ebook_download_page.dart';
import '../../external_data/change_path_page.dart';
import '../../external_data/james_will_training_complete_page.dart';
import '../../external_data/james_will_training_page.dart';
import '../../external_data/james_will_training_stage3_page.dart';
import '../../external_data/onenote_pages.dart';
import '../../external_data/todo_goal_dao.dart';
import '../../external_data/todo_goal_models.dart';
import '../../external_data/todo_goal_pages.dart';
import '../../external_data/todo_pages.dart';
import '../../failure_module/fp_dao.dart';
import '../../failure_module/pages/fp_concepts_page.dart';
import '../../failure_module/pages/fp_journal_page.dart';
import '../../failure_module/pages/fp_learn_page.dart';
import '../../failure_module/pages/fp_practice_page.dart';
import '../../failure_module/pages/fp_practice_runner_page.dart';
import '../../goal_module/goal_action_history_page.dart';
import '../../goal_module/goal_concepts_page.dart';
import '../../goal_module/goal_review_center_page.dart';
import '../../goal_module/goal_stats_page.dart';
import '../../goal_module/goal_study_progress_page.dart';
import '../../goal_module/goal_virtual_world_page.dart';
import '../../goal_module/goal_workshop_page.dart';
import '../../goal_setting_module/goal_setting_module_home_page.dart';
import '../../happiness_module/happiness_module_home_page.dart';
import '../../life_note_module/life_note_home_page.dart';
import '../../movie_role_lab/movie_role_lab_home_page.dart';
import '../../movie_role_lab/movie_role_lab_models.dart';
import '../../movie_role_lab/movie_role_lab_role_page.dart';
import '../../movie_role_lab/movie_role_lab_search_history_page.dart';
import '../../movie_role_lab/movie_role_lab_settings_page.dart';
import '../../positive_psych_module/positive_psych_module_home_page.dart';
import '../../self_evidence/self_evidence_home_page.dart';
import '../../self_worth_ai/self_worth_ai_home_page.dart';
import '../../semantic_consistency/semantic_consistency_page.dart';
import '../../semantic_consistency/semantic_consistency_settings_page.dart';
import '../../stress_module/stress_module_home_page.dart';
import '../../voice_lab/tts_audio_library_page.dart';
import '../../voice_lab/voice_clone_page.dart';
import '../../voice_lab/voice_lab_home_page.dart';
import '../../will_module/will_module_home_page.dart';
import '../../yangming_module/yangming_module_home_page.dart';
import '../ports/conditions.dart';
import 'contract.dart';

String _step(WorkOrder o) => o.action.trim().isNotEmpty ? o.action : o.goal;
String _problem(WorkOrder o) => o.sourceText.trim().isNotEmpty
    ? o.sourceText
    : o.need.trim().isNotEmpty
        ? o.need
        : _step(o);
String _event(WorkOrder o) => o.fact.trim().isNotEmpty ? o.fact : _step(o);

Future<dynamic> _observation(BuildContext c, WorkOrder o) async {
  final saved = await pushOriginal(
      c, o, BehaviorObservationNotificationFormPage(initialTitle: _step(o)));
  if (saved is! BehaviorTrackingRecord) return null;
  final report = [saved.behavior, saved.outcome]
      .where((s) => s.trim().isNotEmpty)
      .join(' · ');
  return OriginalResult(
      text: report.isEmpty ? saved.title : report,
      recordId: saved.id?.toString() ?? '');
}

Future<dynamic> _tree(BuildContext c, WorkOrder o) async {
  if (o.linkId.trim().isEmpty || o.goal.trim().isEmpty)
    throw StateError('请先选定要核查的目标。');
  final dao = TodoGoalDao(database: () async => o.db);
  final entry = TodoGoalTreeEntry(
      title: o.goal,
      action: _step(o),
      need: o.need,
      first: o.first,
      proof: o.proof,
      save: (values) async {
        // Use the same transactional writer and stable IDs as the condition check.
        final task = await conditionsTask(WorkOrder(
            db: o.db,
            module: 37,
            goal: o.goal,
            action: o.action,
            operation: '37.tree',
            linkId: o.linkId,
            standard: o.standard,
            date: o.date,
            time: o.time,
            sourceId: o.sourceId,
            sourceModule: o.sourceModule,
            sourceData: o.sourceData));
        if (task == null) throw StateError('未找到当前行动的核查入口。');
        await task.submit({...values, 'pick': 'new'});
      });
  final node = await pushOriginal(
      c,
      o,
      TodoGoalDetailPage(
          goalId: 'zx_tree_${o.linkId}', treeEntry: entry, goalDao: dao));
  if (node is! TodoGoalProblemNode) return null;
  return OriginalResult(
      text: [
        node.title,
        if (node.completionNote.trim().isNotEmpty) node.completionNote
      ].join(' · '),
      next: node.displayAction,
      recordId: node.nodeId);
}

Future<dynamic> _pickNote(BuildContext c, WorkOrder o) async {
  final page = await pushOriginal(c, o, const OneNoteSyncPage(pickTitle: true));
  if (page is! (String, String)) return null;
  return OriginalResult(recordId: page.$1, text: page.$2);
}

Future<dynamic> _todo(BuildContext c, WorkOrder o) async {
  final task = await pushOriginal(
      c, o, TodoSearchPage(initialQuery: _step(o), pickTitle: true));
  if (task is! (String, String)) return null;
  return OriginalResult(recordId: task.$1, text: task.$2, next: task.$2);
}

Future<dynamic> _movie(BuildContext c, WorkOrder o) async {
  final movie = await pushOriginal(c, o, const MovieRoleLabSearchHistoryPage());
  if (movie is! MovieRoleLabMovie || !c.mounted) return null;
  return pushOriginal(c, o, MovieRoleLabRolePage(movie: movie));
}

// Direct navigation bypasses FailureModuleHomePage's normal first-run seed.
// Load the exact same asset before mounting any of its readers.
Future<dynamic> _failure(BuildContext context, WorkOrder order, Widget page) {
  final ready = FpDao(openDatabase: () async => order.db).seedIfNeeded();
  return pushOriginal(
      context,
      order,
      FutureBuilder<void>(
          future: ready,
          builder: (context, s) {
            if (s.hasError)
              return Scaffold(
                  appBar: AppBar(title: const Text('失败与完美主义')),
                  body: const Center(child: Text('本机练习资料未能加载，请返回后重新打开。')));
            if (s.connectionState != ConnectionState.done)
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            return page;
          }));
}

final coursePages = <OriginalAction>[
  OriginalAction('22.observe', '新建行为观察', _observation,
      keys: const ['22.2'], hint: '记下这一次发生的行为、时间和可见结果', usesGoal: true),
  OriginalAction(
      '22.presets',
      '预设记录与提醒',
      (c, o) => pushOriginal(
          c, o, const BehaviorTrackingHomePage(initialTabIndex: 1)),
      keys: const ['22.1'],
      hint: '为反复出现的行为设置记录时机'),
  OriginalAction(
      '22.layers',
      '七层观察',
      (c, o) => pushOriginal(
          c, o, const BehaviorTrackingHomePage(initialTabIndex: 2)),
      keys: const ['22.4', '22.5'],
      hint: '拆开环境、身体和具体行为的影响'),
  OriginalAction(
      '22.records',
      '查看观察记录',
      (c, o) => pushOriginal(
          c, o, const BehaviorTrackingHomePage(initialTabIndex: 3)),
      keys: const ['22.2', '22.4'],
      hint: '核对已经记录过的实际行为'),
  OriginalAction(
      '22.review',
      '复盘与统计',
      (c, o) => pushOriginal(
          c, o, const BehaviorTrackingHomePage(initialTabIndex: 4)),
      keys: const ['22.4', '22.5'],
      hint: '对照多个时段查找反复中断的位置'),
  OriginalAction(
      '22.sources',
      '外部数据源',
      (c, o) => pushOriginal(
          c, o, const BehaviorTrackingHomePage(initialTabIndex: 5)),
      keys: const ['22.3', '22.6'],
      hint: '检查外部时段来源和待导入记录'),
  OriginalAction(
      '23.compare',
      '核对行动与事实',
      (c, o) => pushOriginal(
          c, o, SemanticConsistencyPage(initialA: _step(o), initialB: o.fact)),
      keys: const ['23.2'],
      hint: '比较原计划和实际描述，检查是否说的是同一件事',
      usesGoal: true),
  OriginalAction(
      '23.title',
      '核对标题和正文',
      (c, o) => pushOriginal(
          c, o, SemanticConsistencyPage(initialA: o.goal, initialB: _step(o))),
      keys: const ['23.3'],
      hint: '检查标题是否夸大了具体行动的范围',
      usesGoal: true),
  OriginalAction('23.settings', '语义模型配置',
      (c, o) => pushOriginal(c, o, const SemanticConsistencySettingsPage()),
      keys: const ['23.1'], hint: '在比对前核对模型与重排配置'),
  OriginalAction(
      '24.experience',
      '注解这次经历',
      (c, o) =>
          pushOriginal(c, o, LifeNoteHomePage(initialExperience: _event(o))),
      keys: const ['24.1', '24.2'],
      hint: '从一次具体经历找出值得保留或质疑的解释',
      usesGoal: true),
  OriginalAction(
      '24.insight',
      '从所选材料延伸',
      (c, o) => pushOriginal(
          c,
          o,
          LifeNoteHomePage(
              initialExperience:
                  o.sourceText.isNotEmpty ? o.sourceText : o.goal)),
      keys: const ['24.3'],
      hint: '以已选片段或目标作为新的注解起点',
      usesGoal: true),
  OriginalAction('25.diagnose', '意志问题诊断',
      (c, o) => pushOriginal(c, o, const WillProblemDiagnosisPage()),
      keys: const ['25.1'], hint: '按分心、犹豫等具体问题匹配练习'),
  OriginalAction('25.tasks', '选择意志训练',
      (c, o) => pushOriginal(c, o, const WillTaskHubPage()),
      keys: const ['25.2'], hint: '根据当下阻力选择并执行训练'),
  OriginalAction(
      '25.review',
      '复盘刚才的行动',
      (c, o) =>
          pushOriginal(c, o, WillReviewCenterPage(initialTaskTitle: _step(o))),
      keys: const ['25.3'],
      hint: '对照一次尝试找出下次启动点',
      usesGoal: true),
  OriginalAction('25.roadmap', '阶段学习路线',
      (c, o) => pushOriginal(c, o, const WillStudyRoadmapPage()),
      keys: const ['25.4'], hint: '查看当前阶段和下一节'),
  OriginalAction('25.cards', '意志卡片库',
      (c, o) => pushOriginal(c, o, const WillCardLibraryPage()),
      keys: const ['25.1'], hint: '按主题查训练提示'),
  OriginalAction(
      '25.world', '意志场景练习', (c, o) => pushOriginal(c, o, const WillWorldPage()),
      keys: const ['25.2'], hint: '先在场景里试一次再回到现实行动'),
  OriginalAction(
      '26.workshop',
      '目标工坊与第一步',
      (c, o) => pushOriginal(
          c,
          o,
          GoalWorkshopPage(
              initialVision: o.goal, initialStep: _step(o), entryNote: o.goal)),
      keys: const ['26.1', '26.6'],
      hint: '新草稿预填方向和第一步，保留原有工坊草稿',
      usesGoal: true),
  OriginalAction('26.concepts', '分层行动模板',
      (c, o) => pushOriginal(c, o, const GoalConceptsPage()),
      keys: const ['26.2'], hint: '从概念选择不同难度的行动'),
  OriginalAction('26.world', '目标世界场景',
      (c, o) => pushOriginal(c, o, const GoalVirtualWorldPage()),
      keys: const ['26.3'], hint: '在模拟情境里练习应对选择'),
  OriginalAction('26.history', '行动记录',
      (c, o) => pushOriginal(c, o, const GoalActionHistoryPage()),
      keys: const ['26.4'], hint: '核对真实执行进度和反馈'),
  OriginalAction('26.review', '目标复盘中心',
      (c, o) => pushOriginal(c, o, const GoalReviewCenterPage()),
      keys: const ['26.5'], hint: '检查哪些阶段需要调整'),
  OriginalAction('26.study', '课程学习进度',
      (c, o) => pushOriginal(c, o, const GoalStudyProgressPage()),
      keys: const ['26.3'], hint: '按既有学习记录续看课程'),
  OriginalAction(
      '26.stats', '目标统计', (c, o) => pushOriginal(c, o, const GoalStatsPage()),
      keys: const ['26.5'], hint: '按记录看进展和长期变化'),
  OriginalAction(
      '27.diagnose',
      '诊断当前目标',
      (c, o) => pushOriginal(
          c,
          o,
          GoalSettingModuleHomePage(
              initialTab: 2, initialProblem: _problem(o))),
      keys: const ['27.1'],
      hint: '用当前卡点在原课中匹配解决方向',
      usesGoal: true),
  OriginalAction(
      '27.course',
      '目标设定原课',
      (c, o) =>
          pushOriginal(c, o, const GoalSettingModuleHomePage(initialTab: 1)),
      keys: const ['27.1'],
      hint: '需要核对目标条件时阅读原文'),
  OriginalAction(
      '27.actions',
      '现实行动',
      (c, o) =>
          pushOriginal(c, o, const GoalSettingModuleHomePage(initialTab: 3)),
      keys: const ['27.2'],
      hint: '选择并记录现实任务'),
  OriginalAction(
      '27.world',
      '场景训练',
      (c, o) =>
          pushOriginal(c, o, const GoalSettingModuleHomePage(initialTab: 4)),
      keys: const ['27.2'],
      hint: '在真实行动之前比较场景中的不同选择'),
  OriginalAction(
      '27.review',
      '行动复盘',
      (c, o) =>
          pushOriginal(c, o, const GoalSettingModuleHomePage(initialTab: 5)),
      keys: const ['27.3'],
      hint: '把事实和阻力转为一项修订'),
  OriginalAction(
      '28.course',
      '幸福课原文',
      (c, o) =>
          pushOriginal(c, o, const HappinessModuleHomePage(initialTab: 1)),
      keys: const ['28.1'],
      hint: '查看解释和适用条件'),
  OriginalAction(
      '28.world',
      '知行城练习',
      (c, o) =>
          pushOriginal(c, o, const HappinessModuleHomePage(initialTab: 2)),
      keys: const ['28.2'],
      hint: '在情境里尝试一个可做的小改变'),
  OriginalAction(
      '28.actions',
      '行动与复盘',
      (c, o) =>
          pushOriginal(c, o, const HappinessModuleHomePage(initialTab: 3)),
      keys: const ['28.2', '28.3'],
      hint: '查看已经选中的任务和完成反馈'),
  OriginalAction('29.learn', '压力与恢复课程',
      (c, o) => pushOriginal(c, o, const StressModuleHomePage(initialTab: 1)),
      keys: const ['29.1'], hint: '寻找恢复方法和减量建议'),
  OriginalAction('29.world', '压力场景练习',
      (c, o) => pushOriginal(c, o, const StressModuleHomePage(initialTab: 2)),
      keys: const ['29.7'], hint: '需要预演应对方式时使用'),
  OriginalAction('29.action', '恢复行动',
      (c, o) => pushOriginal(c, o, const StressModuleHomePage(initialTab: 3)),
      keys: const ['29.2', '29.3'], hint: '执行一次减量或恢复练习并回看'),
  OriginalAction('29.insight', '压力洞察',
      (c, o) => pushOriginal(c, o, const StressModuleHomePage(initialTab: 4)),
      keys: const ['29.4', '29.5', '29.6'], hint: '回看自己的负荷和变化'),
  OriginalAction(
      '30.course',
      '积极心理学课程',
      (c, o) =>
          pushOriginal(c, o, const PositivePsychModuleHomePage(initialTab: 1)),
      keys: const ['30.1'],
      hint: '按需查看其他理解和参考出处'),
  OriginalAction(
      '30.world',
      '知行域场景',
      (c, o) =>
          pushOriginal(c, o, const PositivePsychModuleHomePage(initialTab: 2)),
      keys: const ['30.2'],
      hint: '练习另一种看待处境的方法'),
  OriginalAction(
      '30.action',
      '行动实验',
      (c, o) =>
          pushOriginal(c, o, const PositivePsychModuleHomePage(initialTab: 3)),
      keys: const ['30.3'],
      hint: '选一个可验证的行为'),
  OriginalAction(
      '30.review',
      '实验复盘',
      (c, o) =>
          pushOriginal(c, o, const PositivePsychModuleHomePage(initialTab: 4)),
      keys: const ['30.3'],
      hint: '核对实际结果和原预期'),
  OriginalAction(
      '30.growth',
      '成长记录',
      (c, o) =>
          pushOriginal(c, o, const PositivePsychModuleHomePage(initialTab: 5)),
      keys: const ['30.3'],
      hint: '回看已做过的实践'),
  OriginalAction('31.learn', '书院课程库',
      (c, o) => pushOriginal(c, o, const YangmingModuleHomePage(initialTab: 1)),
      keys: const ['31.1'], hint: '查找与问题有关的原课片段'),
  OriginalAction('31.world', '虚拟场景练习',
      (c, o) => pushOriginal(c, o, const YangmingModuleHomePage(initialTab: 2)),
      keys: const ['31.2'], hint: '先练最薄弱的一步'),
  OriginalAction('31.action', '知行行动',
      (c, o) => pushOriginal(c, o, const YangmingModuleHomePage(initialTab: 3)),
      keys: const ['31.3'], hint: '落实一次具体纠偏'),
  OriginalAction('31.review', '书院复盘',
      (c, o) => pushOriginal(c, o, const YangmingModuleHomePage(initialTab: 4)),
      keys: const ['31.4'], hint: '对照行动和判断找出偏差'),
  OriginalAction(
      '32.quick',
      '快速练习·3P',
      (c, o) =>
          _failure(c, o, const FpPracticeRunnerPage(taskId: 'TASK_QUICK_3P')),
      keys: const ['32.1', '32.2'],
      hint: '刚受挫时直接进入三维解释练习'),
  OriginalAction('32.practice', '失败应对练习库',
      (c, o) => _failure(c, o, const FpPracticePage()),
      keys: const ['32.1', '32.4'], hint: '按具体卡点选择练习'),
  OriginalAction(
      '32.journal', '失败练习日志', (c, o) => _failure(c, o, const FpJournalPage()),
      keys: const ['32.3', '32.5'], hint: '核对先前的预测和真实观察'),
  OriginalAction(
      '32.concepts',
      '完美主义概念',
      (c, o) => _failure(
          c,
          o,
          Scaffold(
              appBar: AppBar(title: const Text('完美主义概念')),
              body: const FpConceptsPage())),
      keys: const ['32.4'],
      hint: '查找拖延和完美要求背后的解释'),
  OriginalAction(
      '32.learn',
      '失败主题课程',
      (c, o) => _failure(
          c,
          o,
          Scaffold(
              appBar: AppBar(title: const Text('失败主题课程')),
              body: const FpLearnPage())),
      keys: const ['32.4'],
      hint: '从原课选择参考片段'),
  OriginalAction('33.diagnose', '信念诊断',
      (c, o) => pushOriginal(c, o, const BeliefDiagnosePage()),
      keys: const ['33.1'], hint: '找出可能限制当前行动的想法'),
  OriginalAction('33.mission', '选择信念实验',
      (c, o) => pushOriginal(c, o, const BeliefMissionListPage()),
      keys: const ['33.2'], hint: '把信念变成可检验的小任务'),
  OriginalAction('33.episode', '情境演练',
      (c, o) => pushOriginal(c, o, const BeliefEpisodeListPage()),
      keys: const ['33.3'], hint: '先练容易回避的情境'),
  OriginalAction('33.stats', '查看练习统计',
      (c, o) => pushOriginal(c, o, const BeliefStatsPage()),
      keys: const ['33.4'], hint: '区分已练习和未练习的内容'),
  OriginalAction('33.concepts', '信念概念库',
      (c, o) => pushOriginal(c, o, const BeliefConceptsPage()),
      keys: const ['33.1'], hint: '展开概念并寻找对应的行动模板'),
  OriginalAction('34.course', '课程目录与导入',
      (c, o) => pushOriginal(c, o, const ConsciousChangeLearningPage()),
      keys: const ['34.1'], hint: '导入课程或按章节继续阅读'),
  OriginalAction(
      '34.books',
      '书籍阅读与导入',
      (c, o) => pushOriginal(
          c, o, const ConsciousChangeLearningPage(openBooks: true)),
      keys: const ['34.1'],
      hint: '使用本地书籍、目录和阅读进度'),
  OriginalAction(
      '34.search',
      '定位相关课程片段',
      (c, o) => pushOriginal(
          c, o, ConsciousChangeLearningPage(initialQuery: _problem(o))),
      keys: const ['34.2'],
      hint: '用当前问题检索课程内容，可修改关键词',
      usesGoal: true),
  OriginalAction('34.remote', '远程电子书',
      (c, o) => pushOriginal(c, o, const RemoteEbookDownloadPage()),
      keys: const ['34.1'], hint: '需要新材料时按需选择书籍'),
  OriginalAction(
      '34.image',
      '互动图像与反馈预览',
      (c, o) => pushOriginal(
          c,
          o,
          InteractiveImageHomePage(
              learningPage: (_) => const ConsciousChangeLearningPage(),
              booksPage: (_) => const RemoteEbookDownloadPage())),
      keys: const ['34.3', '34.4'],
      hint: '选择作品后设置触摸反馈，预览分支'),
  OriginalAction('35.diagnose', '改变问题诊断',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(entry: 'diagnose')),
      keys: const ['35.1'], hint: '判断原做法为何难以改变'),
  OriginalAction('35.concepts', '改变概念与练习',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(initialTab: 1)),
      keys: const ['35.1'], hint: '按改变主题找到练习'),
  OriginalAction('35.tasks', '改变任务中心',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(initialTab: 2)),
      keys: const ['35.2', '35.3', '35.4'], hint: '执行、续做或调整一项改变实验'),
  OriginalAction('35.weekly', '本周改变计划',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(entry: 'weekly')),
      keys: const ['35.2', '35.4'], hint: '安排本周可观察的尝试'),
  OriginalAction('35.timeline', '成长时间线',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(entry: 'timeline')),
      keys: const ['35.3', '35.5'], hint: '检查之前的尝试和变化'),
  OriginalAction('35.coach', '改变教练',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(entry: 'coach')),
      keys: const ['35.4'], hint: '卡住时比较新的做法'),
  OriginalAction('35.mirror', '镜像世界',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(initialTab: 3)),
      keys: const ['35.4'], hint: '先模拟另一种回应'),
  OriginalAction('35.review', '改变课程复盘',
      (c, o) => pushOriginal(c, o, const ChangeLabShellPage(entry: 'review')),
      keys: const ['35.5'], hint: '复习已学内容并判断是否适用'),
  OriginalAction(
      '35.reminders',
      '提醒与跟进',
      (c, o) =>
          pushOriginal(c, o, const ChangeLabShellPage(entry: 'reminders')),
      keys: const ['35.3'],
      hint: '查看未完成的跟进项'),
  OriginalAction(
      '36.session',
      '概念拆解与行动链',
      (c, o) => pushOriginal(
          c,
          o,
          ConceptEngineSessionPage(
              initialConcept: _step(o), initialGoal: o.goal)),
      keys: const ['36.1', '36.2'],
      hint: '把目标中的抽象做法拆成具体步骤',
      usesGoal: true),
  OriginalAction('36.engine', '行动引擎',
      (c, o) => pushOriginal(c, o, const ActionEngineHomePage()),
      keys: const ['36.2'], hint: '选择已生成的行动计划并继续执行'),
  OriginalAction('36.world', '场景选择',
      (c, o) => pushOriginal(c, o, const ConceptEngineWorldPage()),
      keys: const ['36.3'], hint: '从情境进入实践'),
  OriginalAction('36.training', '专项训练舱',
      (c, o) => pushOriginal(c, o, const TrainingHubPage()),
      keys: const ['36.3', '36.4'], hint: '按需要补练某项技能'),
  OriginalAction('36.growth', '实践成长记录',
      (c, o) => pushOriginal(c, o, const ActionGrowthPage()),
      keys: const ['36.5'], hint: '检查行动记录及反馈'),
  OriginalAction('36.archive', '训练档案',
      (c, o) => pushOriginal(c, o, const TrainingGrowthArchivePage()),
      keys: const ['36.4', '36.5'], hint: '回看已完成的模拟训练'),
  OriginalAction('37.tree', '问题树·必要前提', _tree,
      keys: const ['37.tree'],
      hint: '直接查看并补充本次行动的前提，手动选择带回的节点',
      usesGoal: true),
  OriginalAction('37.picknote', 'OneNote·选取本机页面', _pickNote,
      keys: const ['37.1'], hint: '只带回选择的页面标题，不发起同步'),
  OriginalAction('37.note', 'OneNote·按名称同步',
      (c, o) => pushOriginal(c, o, const OneNoteSyncPage()),
      keys: const ['37.1'], hint: '明确笔记本或分区再发起同步'),
  OriginalAction('37.search', 'To Do·查找待办', _todo,
      keys: const ['37.2', '37.11'], hint: '预填当前行动，手动查询本机待办', usesGoal: true),
  OriginalAction(
      '37.transform',
      '我的山峰·转化目标',
      (c, o) => pushOriginal(
          c,
          o,
          TodoGoalHomePage(
              initialTab: 1, initialTitle: o.goal, initialBody: _step(o))),
      keys: const ['37.2'],
      hint: '先核对已有目标，再决定是否转化',
      usesGoal: true),
  OriginalAction('37.step', '山路行动·核对步骤',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 2)),
      keys: const ['37.3', '37.12'], hint: '核对行动难度和写回选项'),
  OriginalAction(
      '37.will',
      '足下意志·行动观念',
      (c, o) => pushOriginal(
          c,
          o,
          JamesWillTrainingHomePage(
              initialGoal: o.goal, initialNote: _step(o))),
      keys: const ['37.4'],
      hint: '从本次目标生成行动观念，再决定是否开始训练',
      usesGoal: true),
  OriginalAction('37.habit', '足下意志·习惯与周报',
      (c, o) => pushOriginal(c, o, const JamesWillCompleteLandingPage()),
      keys: const ['37.4'], hint: '回看训练后的习惯和周报'),
  OriginalAction('37.experiment', '足下意志·实验与价值图',
      (c, o) => pushOriginal(c, o, const JamesWillStage3CenterPage()),
      keys: const ['37.4'], hint: '拟订七天实验并检查长期价值'),
  OriginalAction('37.abc', '改变路径·ABC日记',
      (c, o) => pushOriginal(c, o, const ChangePathPage(initialTab: 2)),
      keys: const ['37.5'], hint: '拆分事件、解释和反应'),
  OriginalAction('37.effort', '足下努力记录',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 8)),
      keys: const ['37.6'], hint: '记录实际投入与最小努力'),
  OriginalAction('37.coach', '目标教练',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 5)),
      keys: const ['37.7'], hint: '比较换资源、换时间和换路径'),
  OriginalAction('37.review', '过程复盘',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 3)),
      keys: const ['37.8'], hint: '回看行动进度与反思'),
  OriginalAction('37.failure', '失败成长',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 4)),
      keys: const ['37.8'], hint: '从一次受阻建立下一轮实验'),
  OriginalAction('37.baseline', '向上基线',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 9)),
      keys: const ['37.9'], hint: '跟踪可长期维持的最小量'),
  OriginalAction('37.meaning', '意义罗盘',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 6)),
      keys: const ['37.10'], hint: '核对目标和自己的理由'),
  OriginalAction('37.values', '价值校准',
      (c, o) => pushOriginal(c, o, const TodoGoalHomePage(initialTab: 7)),
      keys: const ['37.10'], hint: '检查当前努力与个人价值的关系'),
  OriginalAction('38.clone', '创建声音档案',
      (c, o) => pushOriginal(c, o, const VoiceClonePage()),
      keys: const ['38.1'], hint: '确认有权使用声音后再创建'),
  OriginalAction('38.speak', '试听行动短句',
      (c, o) => pushOriginal(c, o, VoiceLabHomePage(initialText: _step(o))),
      keys: const ['38.2'], hint: '先编辑要朗读的短句，再手动合成', usesGoal: true),
  OriginalAction('38.audio', '音频库',
      (c, o) => pushOriginal(c, o, const TtsAudioLibraryPage()),
      keys: const ['38.2'], hint: '重听已有音频，避免重复合成'),
  OriginalAction('38.profiles', '管理声音档案',
      (c, o) => pushOriginal(c, o, const VoiceLabHomePage(openProfiles: true)),
      keys: const ['38.3'], hint: '查看或移除本地音色引用'),
  OriginalAction('39.history', '从已选影片进入角色', _movie,
      keys: const ['39.1', '39.2', '39.3'], hint: '选取历史影片后直接进入角色和剧本选择'),
  OriginalAction('39.movies', '搜索新影片',
      (c, o) => pushOriginal(c, o, const MovieRoleLabHomePage()),
      keys: const ['39.1'], hint: '首次练习时搜索影片并选择素材', full: true),
  OriginalAction('39.settings', '角色与字幕设置',
      (c, o) => pushOriginal(c, o, const MovieRoleLabSettingsPage()),
      keys: const ['39.2'], hint: '设置角色演练所需的服务'),
  OriginalAction(
      '40.label',
      '标签诊断',
      (c, o) => pushOriginal(
          c,
          o,
          SelfEvidenceHomePage(
              initialTab: 1, initialEvent: o.fact, initialAction: _step(o))),
      keys: const ['40.1'],
      hint: '将自我标签改成能检验的判断',
      usesGoal: true),
  OriginalAction(
      '40.action',
      '行动实验室',
      (c, o) => pushOriginal(
          c,
          o,
          SelfEvidenceHomePage(
              initialTab: 2, initialEvent: o.fact, initialAction: _step(o))),
      keys: const ['40.2'],
      hint: '预填一个反证行动，手动开始',
      usesGoal: true),
  OriginalAction(
      '40.coach',
      '证据教练',
      (c, o) => pushOriginal(
          c,
          o,
          SelfEvidenceHomePage(
              initialTab: 3, initialEvent: o.fact, initialAction: _step(o))),
      keys: const ['40.3'],
      hint: '核对样本与反例',
      usesGoal: true),
  OriginalAction('40.ledger', '证据账本',
      (c, o) => pushOriginal(c, o, const SelfEvidenceHomePage(initialTab: 4)),
      keys: const ['40.2'], hint: '回看记录过的行动证据'),
  OriginalAction('40.report', '周期报告',
      (c, o) => pushOriginal(c, o, const SelfEvidenceHomePage(initialTab: 5)),
      keys: const ['40.4'], hint: '查看一段时间内的变化'),
  OriginalAction('41.training', '真实自尊训练路径',
      (c, o) => pushOriginal(c, o, const SelfWorthAiHomePage(initialTab: 5)),
      keys: const ['41.1'], hint: '选择不依赖他人评价的行动'),
  OriginalAction(
      '41.coach',
      '从这次事件开始',
      (c, o) => pushOriginal(
          c, o, SelfWorthAiHomePage(initialTab: 3, initialEvent: _event(o))),
      keys: const ['41.2'],
      hint: '编辑现实事件，分辨评价与自己的决定',
      usesGoal: true),
  OriginalAction('41.map', '自尊地图',
      (c, o) => pushOriginal(c, o, const SelfWorthAiHomePage(initialTab: 1)),
      keys: const ['41.2'], hint: '对照不同情境下的自我评价'),
  OriginalAction('41.topics', '八大模块练习',
      (c, o) => pushOriginal(c, o, const SelfWorthAiHomePage(initialTab: 2)),
      keys: const ['41.1'], hint: '按主题选择练习'),
  OriginalAction('41.evidence', '自尊证据库',
      (c, o) => pushOriginal(c, o, const SelfWorthAiHomePage(initialTab: 6)),
      keys: const ['41.3'], hint: '回看自己愿意保留的做法'),
];
