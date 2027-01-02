import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'contract.dart';
import '../../beautiful_enemy_host/enemy_host_page.dart';
import '../../belief_lab/belief_concepts_page.dart';
import '../../belief_lab/belief_diagnose_page.dart';
import '../../belief_lab/belief_episode_list_page.dart';
import '../../belief_lab/belief_mentor_home_page.dart';
import '../../belief_lab/belief_mission_list_page.dart';
import '../../belief_lab/belief_segments_library_page.dart';
import '../../belief_lab/belief_stats_page.dart';
import '../../data/scale_dao.dart';
import '../../diary/diary_dao.dart';
import '../../diary/entry_editor_page.dart';
import '../../diary/mood_trend_page.dart';
import '../../diary/notebook_list_page.dart';
import '../../evidence_growth/evidence_growth_dao.dart';
import '../../evidence_growth/evidence_growth_action_prediction_page.dart';
import '../../evidence_growth/evidence_growth_home_page.dart';
import '../../evidence_growth/evidence_growth_reminder_page.dart';
import '../../evidence_growth/evidence_growth_sync_page.dart';
import '../../failure_module/tal/tal_ui.dart';
import '../../health_diet/pages/health_diet_home_page.dart';
import '../../kindling/kindling.dart';
import '../../kindling_host/kindling_ai_oracle.dart';
import '../../kindling_host/kindling_host_reminder.dart';
import '../../meditation_module/meditation_home_page.dart';
import '../../mental_health_checkup/mental_health_checkup_page.dart';
import '../../pages/change_self_help_page.dart';
import '../../pages/change_self_help_report_page.dart';
import '../../pages/discover_page.dart';
import '../../pages/global_music_page.dart';
import '../../pages/mood_history_detail_page.dart';
import '../../pages/movie_favorites_page.dart';
import '../../pages/movie_ranking_page.dart';
import '../../pages/scale_center_page.dart';
import '../../pages/scale_detail_page.dart';
import '../../pages/scale_history_page.dart';
import '../../pages/space_explorer_page.dart';
import '../../pages/sport_detail_page.dart';
import '../../pages/touch_mystify_wallpaper_page.dart';
import '../../pages/vision_hook_history_page.dart';
import '../../pages/vision_reflection_history_page.dart';
import '../../pages/vision_thought_history_page.dart';
import '../../self_os/self_os_home_page.dart';
import '../../voice_alarm/voice_alarm_page.dart';
import '../../voice_alarm/wakeup_history_page.dart';
import '../../will_mirror/presentation/module_page.dart';
import '../../xiangji_future_strategist/xiangji_campaign_action_pages.dart';
import '../../xiangji_future_strategist/xiangji_database.dart';
import '../../xiangji_future_strategist/xiangji_guidance_pages.dart';
import '../../xiangji_future_strategist/xiangji_insight_pages.dart';
import '../../xiangji_future_strategist/xiangji_knowledge_pages.dart';
import '../../xiangji_future_strategist/xiangji_problem_pages.dart';
import '../../xiangji_future_strategist/xiangji_repository.dart';
import '../../xiangji_future_strategist/xiangji_strategist_conversation.dart';
import '../../xiangji_goal_mentor/xiangji_goal_mentor_page.dart';
import '../../xiangji_goal_mentor/xiangji_models.dart' show XiangjiDailyStep;
import '../../xiangji_goal_mentor/xiangji_step_choices_page.dart';
import '../../zhixing_tree/zhixing_tree_home_page.dart';
import '../../zhaojian_host/zhaojian_host_page.dart';

Future<OriginalResult?> _chooseStep(
    BuildContext c, WorkOrder o, String mode) async {
  final task = o.fromSource('change').isNotEmpty
      ? o.fromSource('change')
      : o.sourceSeq != null && o.first.isNotEmpty
          ? o.first
          : _action(o);
  final step = await pushOriginal(
      c, o, XiangjiStepChoicesPage(task: task, preferred: mode));
  if (step is! XiangjiDailyStep) return null;
  return OriginalResult(
      text:
          [step.triggerContext, step.minimumDone, step.evidenceRule].join('\n'),
      next: step.actionText);
}

String _action(WorkOrder o) => o.action.trim().isEmpty ? o.goal : o.action;
String _context(WorkOrder o) => [
      o.goal,
      o.action,
      o.need,
      o.sourceText,
      o.first,
      o.fact,
    ].map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().join('\n');

Future<T?> _choose<T>(BuildContext c, String heading, List<T> records,
    String Function(T row) title, String empty) async {
  if (records.isEmpty) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(empty)));
    return null;
  }
  return showDialog<T>(
      context: c,
      builder: (sheet) => SimpleDialog(
            title: Text(heading),
            children: [
              for (final row in records)
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(sheet, row),
                    child: Text(title(row),
                        maxLines: 3, overflow: TextOverflow.ellipsis)),
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(sheet),
                  child: const Text('取消')),
            ],
          ));
}

Future<dynamic> _reflect(BuildContext c, WorkOrder o,
        {String? eventId, bool firstRecord = false}) =>
    pushOriginal(
        c,
        o,
        Scaffold(
          appBar: AppBar(
              title: Text(firstRecord
                  ? '先记录一次经历，再复盘或验证'
                  : eventId == null
                      ? '记录一次经历'
                      : '继续复盘')),
          body: SafeArea(
              child: SingleChildScrollView(
                  child: Builder(
                      builder: (page) => TalReflectionPanel(
                            eventId: eventId,
                            subjectKey: o.linkId,
                            initialPlan: _action(o),
                            initialObserved: o.fact,
                            source: 'goal_action',
                            onSaved: (r) async {
                              if (page.mounted &&
                                  ModalRoute.of(page)?.isCurrent == true) {
                                Navigator.of(page).pop(OriginalResult(
                                    text: [r.plan, r.observed, r.lesson]
                                        .where((s) => s.trim().isNotEmpty)
                                        .join('\n'),
                                    next: r.currentTrial?.action ?? '',
                                    recordId: r.eventId));
                              }
                            },
                          )))),
        ));

Future<dynamic> _tal(BuildContext c, WorkOrder o, {bool edit = false}) async {
  final dao = TalEnvironment.instance.ledger.dao;
  await dao.ensureTables();
  final db = await dao.database();
  final rows = await db.query('fp_learning_card',
      columns: ['tal_event_id', 'title', 'tal_subject_key'],
      where: "tal_event_id IS NOT NULL AND tal_event_id <> ''",
      orderBy: 'ts_ms DESC');
  bool same(Map<String, Object?> row) =>
      o.linkId.isNotEmpty && row['tal_subject_key'] == o.linkId;
  if (!c.mounted) return null;
  if (rows.isEmpty) return _reflect(c, o, firstRecord: true);
  final selected = await _choose(
      c,
      '选择复盘经历',
      [
        ...rows.where(same),
        ...rows.where((row) => !same(row)),
      ],
      (row) => [if (same(row)) '本次行动', row['title'] ?? '未命名经历'].join(' · '),
      '还没有经历，请先记录一次经历。');
  if (!c.mounted || selected == null) return OriginalGate.cancelled;
  final id = selected['tal_event_id'].toString();
  return edit
      ? _reflect(c, o, eventId: id)
      : pushOriginal(c, o, TalRecordPage(eventId: id));
}

Future<dynamic> _diary(BuildContext c, WorkOrder o,
    {bool write = false}) async {
  if (!await DiscoverPage.unlockDiary(c) || !c.mounted)
    return OriginalGate.cancelled;
  final dao = DiaryDao();
  await dao.ensureSchema();
  if (!c.mounted) return null;
  if (!write) return pushOriginal(c, o, const DiaryNotebookListPage());
  final books = await dao.listNotebooks();
  if (!c.mounted) return null;
  if (books.isEmpty)
    return pushOriginal(
        c, o, const DiaryNotebookListPage(writeAfterCreate: true));
  final target = await _choose(
      c, '写入哪个日记本', books, (book) => book.name, '请先在「日记本」新建一本日记。');
  if (target == null || !c.mounted) return OriginalGate.cancelled;
  return pushOriginal(
      c, o, EntryEditorPage(notebookId: target.id, focusAtStart: true));
}

Future<dynamic> _scale(BuildContext c, WorkOrder o,
    {bool history = false}) async {
  const user = 'default_user';
  final scales = await ScaleDao().getScaleSummaries(userId: user);
  if (!c.mounted) return null;
  if (scales.isEmpty)
    return pushOriginal(c, o,
        ScaleCenterPage(importWhenEmpty: true, showHistoryFirst: history));
  final s = await _choose(
      c,
      history ? '查看哪份量表的历史' : '选择测评量表',
      scales,
      (s) => [s['name'], s['version']]
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(' · '),
      '尚无可用的测评量表。');
  if (!c.mounted || s == null) return OriginalGate.cancelled;
  return pushOriginal(
      c,
      o,
      history
          ? ScaleHistoryPage(
              scaleId: s['id'] as int,
              userId: user,
              scaleName: s['name'].toString())
          : ScaleDetailPage(scale: s, userId: user));
}

Future<dynamic> _strategist(BuildContext c, WorkOrder o,
    Widget Function(XiangjiRepository, XiangjiDao) page) async {
  final dao = XiangjiDao();
  final repo = XiangjiRepository(dao: dao);
  await repo.initialize();
  if (!c.mounted) return null;
  return pushOriginal(c, o, page(repo, dao));
}

Future<dynamic> _cases(BuildContext c, WorkOrder o) async {
  final repo = XiangjiRepository();
  await repo.initialize();
  final cases = await repo.guidedCases();
  if (!c.mounted) return null;
  final prompt = await pushOriginal(c, o, XiangjiGuidedCasesPage(cases: cases));
  if (!c.mounted || prompt is! String || prompt.trim().isEmpty) return null;
  return _ask(c, o, example: prompt);
}

Future<dynamic> _ask(BuildContext c, WorkOrder o, {String example = ''}) =>
    _strategist(
        c,
        o,
        (repo, dao) => Scaffold(
            appBar: AppBar(title: const Text('向己 · 未来军师')),
            body: SafeArea(
                child: XiangjiStrategistConversationPanel(
                    dao: dao,
                    repository: repo,
                    initialText: [example, _context(o)]
                        .where((s) => s.isNotEmpty)
                        .join('\n')))));

EvidenceGrowthDao _growth(WorkOrder o) =>
    EvidenceGrowthDao(database: () async => o.db);
Widget _kindling(WorkOrder o, String action) => KindlingEntry(
    db: o.db,
    oracle: KindlingAiOracle(),
    reminder: const KindlingHostReminder(),
    initialAction: action,
    initialTitle: action == 'write' ? o.goal : '');

final discoverPages = <OriginalAction>[
  OriginalAction('42.reflect', '记录一次经历', (c, o) => _reflect(c, o),
      keys: const ['42.1', '42.2', '42.3'],
      hint: '写下原计划和实际结果，保存后可直接带回',
      usesGoal: true),
  OriginalAction('42.revise', '继续复盘与修订', (c, o) => _tal(c, o, edit: true),
      keys: const ['42.2', '42.3', '42.5', '42.6'],
      hint: '先选已有经历，再修改观察或重新设计试验',
      usesGoal: true),
  OriginalAction('42.verify', '追加验证与修正经验', (c, o) => _tal(c, o),
      keys: const ['42.4', '42.5', '42.6'], hint: '按记录查看试验、追加结果、检验教训'),
  OriginalAction('43.history', '按时段查心事',
      (c, o) => pushOriginal(c, o, const MoodHistoryDetailPage()),
      keys: const ['43.1', '43.3'], hint: '找出行动前后的心情和具体情境'),
  OriginalAction('43.trend', '近三十天情绪分布',
      (c, o) => pushOriginal(c, o, const MoodTrendPage()),
      keys: const ['43.1', '43.2'], hint: '按情绪出现次数看一段时间的变化'),
  OriginalAction('44.write', '选本写新日记', (c, o) => _diary(c, o, write: true),
      keys: const ['44.2', '44.3'], hint: '解锁并选日记本后，直接打开编辑器写经过、加标签'),
  OriginalAction('44.books', '日记本', (c, o) => _diary(c, o),
      keys: const ['44.1', '44.2'], hint: '解锁后查看原文或建立新日记本，不自动传出正文', full: true),
  OriginalAction('45.choice', '理清眼前的选择',
      (c, o) => pushOriginal(c, o, SelfOsHomePage(initialProblem: _context(o))),
      keys: const ['45.1', '45.2'],
      hint: '把当前问题带入新案例，自行确认后开始选择',
      usesGoal: true),
  OriginalAction(
      '45.past',
      '从已做的事找线索',
      (c, o) => pushOriginal(c, o,
          SelfOsHomePage(initialProblem: _context(o), retrospective: true)),
      keys: const ['45.3', '45.6'],
      hint: '用事后的事实回看当时怎么选择',
      usesGoal: true),
  OriginalAction('45.cases', '我的案例',
      (c, o) => pushOriginal(c, o, const SelfOsHomePage(initialTab: 1)),
      keys: const ['45.2', '45.3', '45.6'], hint: '回到已有案例，补上验证与观察'),
  OriginalAction('45.principles', '我的使用说明书',
      (c, o) => pushOriginal(c, o, const SelfOsHomePage(initialTab: 2)),
      keys: const ['45.4'], hint: '从行为证据提炼适合自己的做法'),
  OriginalAction('45.routes', '人生路线',
      (c, o) => pushOriginal(c, o, const SelfOsHomePage(initialTab: 3)),
      keys: const ['45.5'], hint: '把已经验证的原则应用到新的方向'),
  OriginalAction('46.journey', '从问题开始实战',
      (c, o) => pushOriginal(c, o, EvidenceGrowthHomePage(draft: _context(o))),
      keys: const ['46.1', '46.2', '46.4', '46.5'],
      hint: '带入目标、行动与限制，在原实战表单修改后再开始',
      usesGoal: true),
  OriginalAction(
      '46.predict',
      '预测一次行动',
      (c, o) => pushOriginal(
          c,
          o,
          EvidenceGrowthActionPredictionPage(
              dao: _growth(o),
              initialAction: _action(o),
              initialNotes: o.need)),
      keys: const ['46.3', '46.6'],
      hint: '先记录这次行动，再判断条件和成功概率',
      usesGoal: true),
  OriginalAction('46.review', '实战复盘',
      (c, o) => pushOriginal(c, o, const EvidenceGrowthHomePage(initialTab: 1)),
      keys: const ['46.6', '46.7', '46.8'], hint: '找出已有尝试的预期与结果的差异'),
  OriginalAction('46.learn', '学习与应用',
      (c, o) => pushOriginal(c, o, const EvidenceGrowthHomePage(initialTab: 2)),
      keys: const ['46.4', '46.8'], hint: '对照知识节点，换一种方法再试'),
  OriginalAction('46.evidence', '我的证据',
      (c, o) => pushOriginal(c, o, const EvidenceGrowthHomePage(initialTab: 3)),
      keys: const ['46.9', '46.10'], hint: '检查实践积累的证据是否支持结论'),
  OriginalAction('46.remind', '实战提醒',
      (c, o) => pushOriginal(c, o, EvidenceGrowthReminderPage(dao: _growth(o))),
      keys: const ['46.5', '46.9'], hint: '安排回访，避免试验后忘记验证'),
  OriginalAction('46.sync', '实战数据同步',
      (c, o) => pushOriginal(c, o, EvidenceGrowthSyncPage(dao: _growth(o))),
      keys: const ['46.7'], hint: '管理证据成长里的同步任务'),
  OriginalAction('47.mentor', '信念导师',
      (c, o) => pushOriginal(c, o, const BeliefMentorHomePage(initialTab: 1)),
      keys: const ['47.1', '47.5'], hint: '有个念头拿不准时，先与导师梳理'),
  OriginalAction('47.beliefs', '我的信念',
      (c, o) => pushOriginal(c, o, const BeliefMentorHomePage(initialTab: 2)),
      keys: const ['47.1', '47.4'], hint: '检查当前判断及其可信程度'),
  OriginalAction('47.evidence', '信念证据',
      (c, o) => pushOriginal(c, o, const BeliefMentorHomePage(initialTab: 3)),
      keys: const ['47.3', '47.4'], hint: '核对经历能否支持或反驳原信念'),
  OriginalAction('47.mission', '实验任务',
      (c, o) => pushOriginal(c, o, const BeliefMissionListPage()),
      keys: const ['47.2'], hint: '按任务查看要验证的具体行动'),
  OriginalAction('47.episodes', '信念事件',
      (c, o) => pushOriginal(c, o, const BeliefEpisodeListPage()),
      keys: const ['47.3'], hint: '按事件查当时的想法、情境和行动'),
  OriginalAction('47.diagnose', '信念自查',
      (c, o) => pushOriginal(c, o, const BeliefDiagnosePage()),
      keys: const ['47.1', '47.5'], hint: '检查最需要验证的判断'),
  OriginalAction('47.library', '参考资料片段',
      (c, o) => pushOriginal(c, o, const BeliefSegmentsLibraryPage()),
      keys: const ['47.3'], hint: '从原文中找不同视角，自行决定是否采纳'),
  OriginalAction(
      '47.stats', '信念统计', (c, o) => pushOriginal(c, o, const BeliefStatsPage()),
      keys: const ['47.4'], hint: '观察信念实践的长期变化'),
  OriginalAction('47.concepts', '概念与练习模板',
      (c, o) => pushOriginal(c, o, const BeliefConceptsPage()),
      keys: const ['47.2'], hint: '从一个概念选择可做的练习'),
  OriginalAction(
      '48.draft',
      '目标草稿与路线设计',
      (c, o) => pushOriginal(
          c,
          o,
          XiangjiGoalMentorPage(
              initialGoal: o.goal,
              initialOutcome: o.standard,
              initialObstacle: o.need)),
      keys: const ['48.1', '48.2', '48.3', '48.4'],
      hint: '把目标、标准与障碍带入可编辑草稿，确认后才保存',
      usesGoal: true),
  OriginalAction('48.goals', '目标管理与切换',
      (c, o) => pushOriginal(c, o, const XiangjiGoalMentorPage(initialTab: 1)),
      keys: const ['48.1', '48.2', '48.10'], hint: '查看已有目标，调整或换方向'),
  OriginalAction('48.library', '导师书库',
      (c, o) => pushOriginal(c, o, const XiangjiGoalMentorPage(initialTab: 2)),
      keys: const ['48.3'], hint: '查看导师的资料来源，自行选择采用哪种方法'),
  OriginalAction(
      '48.shrink', '缩小一步，保留完成依据', (c, o) => _chooseStep(c, o, 'shrink'),
      keys: const ['48.5'], usesGoal: true, hint: '只是难以启动时，降低这一次行动的最低标准'),
  OriginalAction(
      '48.replace', '比较并改换下一步', (c, o) => _chooseStep(c, o, 'alternative'),
      keys: const ['48.6', '48.10'],
      usesGoal: true,
      hint: '当前路径走不通时，比较原路线、缩小一步和澄清问题'),
  OriginalAction('48.today', '今天的一步与反馈',
      (c, o) => pushOriginal(c, o, const XiangjiGoalMentorPage()),
      keys: const ['48.4', '48.5', '48.6', '48.7', '48.8', '48.9'],
      hint: '针对导师中的当前目标缩小行动、反馈和复盘',
      full: true),
  OriginalAction('48.profile', '偏好和个人档案',
      (c, o) => pushOriginal(c, o, const XiangjiGoalMentorPage(initialTab: 3)),
      keys: const ['48.3', '48.8', '48.9'], hint: '查看自己的支持偏好与已积累记录'),
  OriginalAction('49.ask', '向军师提出具体问题', (c, o) => _ask(c, o),
      keys: const ['49.1', '49.2', '49.4', '49.5'],
      hint: '带入当前条件和观察，修改后自行提交问题',
      usesGoal: true),
  OriginalAction('49.cases', '对比示范案例', (c, o) => _cases(c, o),
      keys: const ['49.3', '49.4'], hint: '选案例后把提问方式带回本次问题', usesGoal: true),
  OriginalAction(
      '49.problems',
      '问题工作区',
      (c, o) => _strategist(
          c, o, (r, d) => XiangjiProblemListPage(dao: d, repository: r)),
      keys: const ['49.1', '49.2', '49.4', '49.5', '49.8'],
      hint: '选择一个已有问题，继续验证假设和比较策略'),
  OriginalAction(
      '49.campaigns',
      '战役与策略',
      (c, o) => _strategist(
          c, o, (r, d) => XiangjiCampaignListPage(dao: d, repository: r)),
      keys: const ['49.4', '49.5', '49.9'],
      hint: '查看较长周期的战役，修正或替换原策略'),
  OriginalAction(
      '49.actions',
      '行动与现实反馈',
      (c, o) => _strategist(
          c, o, (r, d) => XiangjiActionListPage(dao: d, repository: r)),
      keys: const ['49.6', '49.7', '49.9', '49.10', '49.11'],
      hint: '从待执行行动进入反馈、修正或待办关联'),
  OriginalAction(
      '49.hypothesis',
      '认知与假设',
      (c, o) => _strategist(
          c, o, (r, d) => XiangjiEpistemicWorldPage(dao: d, repository: r)),
      keys: const ['49.2', '49.8'],
      hint: '核对掌握的证据与仍未核实的假设'),
  OriginalAction('49.history', '决策历史',
      (c, o) => _strategist(c, o, (r, d) => XiangjiHistoryPage(dao: d)),
      keys: const ['49.7', '49.8', '49.11'], hint: '查看以往推理和结果'),
  OriginalAction('49.library', '知识中心',
      (c, o) => _strategist(c, o, (r, d) => XiangjiKnowledgeCenterPage(dao: d)),
      keys: const ['49.3', '49.4'], hint: '查找能辅助判断的参考资料'),
  OriginalAction('49.trace', '检索轨迹',
      (c, o) => _strategist(c, o, (r, d) => XiangjiRetrievalTracePage(dao: d)),
      keys: const ['49.2', '49.3'], hint: '核查推理采用的资料来源'),
  OriginalAction(
      '50.write', '写下一颗火种', (c, o) => pushOriginal(c, o, _kindling(o, 'write')),
      keys: const ['50.1', '50.2'], hint: '用自己的目标检验是否真的想做', usesGoal: true),
  OriginalAction('50.recall', '回忆想做的事',
      (c, o) => pushOriginal(c, o, _kindling(o, 'recall')),
      keys: const ['50.1'], hint: '方向不清楚时，用多轮提问唤起曾经的兴趣'),
  OriginalAction(
      '50.burn', '选择一次尝试', (c, o) => pushOriginal(c, o, _kindling(o, 'burn')),
      keys: const ['50.2', '50.3'], hint: '选择愿意在现实里尝试的火种'),
  OriginalAction('50.released', '回看放下的事',
      (c, o) => pushOriginal(c, o, _kindling(o, 'released')),
      keys: const ['50.4'], hint: '找回或重新审视已放下的愿望'),
  OriginalAction(
      '51.motive',
      '新课题与动机比较',
      (c, o) =>
          pushOriginal(c, o, WillMirrorModulePage(initialInput: _context(o))),
      keys: const ['51.1', '51.2', '51.3'],
      hint: '把当前困惑带入课题，比较动机后自己决定',
      usesGoal: true),
  OriginalAction(
      '51.past',
      '回看已经发生的事',
      (c, o) => pushOriginal(c, o,
          WillMirrorModulePage(initialInput: _context(o), retrospective: true)),
      keys: const ['51.4', '51.5', '51.6', '51.7'],
      hint: '从行动的实际经过出发，检查预测和反证',
      usesGoal: true),
  OriginalAction('51.profile', '逐渐认识的我',
      (c, o) => pushOriginal(c, o, const WillMirrorModulePage(initialTab: 1)),
      keys: const ['51.4', '51.5'], hint: '对比多个课题的证据，判断哪些认识需要修正'),
  OriginalAction('52.growth', '成长档案',
      (c, o) => pushOriginal(c, o, const EnemyHostPage(initialTab: 1)),
      keys: const ['52.1', '52.4'], hint: '根据弱点与障碍安排改进行动'),
  OriginalAction('52.commitment', '立字据',
      (c, o) => pushOriginal(c, o, const EnemyHostPage(initialTab: 2)),
      keys: const ['52.1', '52.4'], hint: '把自己认可的行动变成有期限的承诺'),
  OriginalAction('52.dossier', '案卷与申诉',
      (c, o) => pushOriginal(c, o, const EnemyHostPage(initialTab: 3)),
      keys: const ['52.2', '52.3'], hint: '检查质疑依据，保留拒绝和申诉的权利'),
  OriginalAction('52.lessons', '教训',
      (c, o) => pushOriginal(c, o, const EnemyHostPage(initialTab: 4)),
      keys: const ['52.5'], hint: '复查重复出现的问题和教训'),
  OriginalAction('52.status', '自检',
      (c, o) => pushOriginal(c, o, const EnemyHostPage(initialTab: 5)),
      keys: const ['52.5'], hint: '查看证据来源与模块运行状态'),
  OriginalAction(
      '53.decide',
      '决策',
      (c, o) => pushOriginal(
          c, o, ZhaojianHostPage(destination: 'decide', question: _context(o))),
      keys: const ['53.1'],
      hint: '补全动机 · 天平 · 一致度 · 封存预测',
      usesGoal: true),
  OriginalAction(
      '53.belief',
      '信念检验',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'belief')),
      keys: const ['53.3'],
      hint: '远期汇票：这个信念兑付得了吗'),
  OriginalAction(
      '53.pending',
      '未开的牌',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'pending')),
      keys: const ['53.2'],
      hint: '现场速查 · 开牌 · 自知分'),
  OriginalAction('53.log', '行为记录',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'log')),
      keys: const ['53.2', '53.4'], hint: '做了什么 · 事后反应 · 身体信号'),
  OriginalAction(
      '53.knowact',
      '知行',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'knowAct')),
      keys: const ['53.4'],
      hint: '愿望 → 决意 → 行动，哪里掉下去'),
  OriginalAction(
      '53.regret',
      '回望',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'regret')),
      keys: const ['53.4'],
      hint: '悔恨诊断 · 手段与欲求是否一致'),
  OriginalAction(
      '53.engine',
      '改变引擎',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'engine')),
      keys: const ['53.4'],
      hint: '目标 → 分诊 → 三处设计 → 最小动作'),
  OriginalAction(
      '53.plans',
      '计划与复盘',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'plans')),
      keys: const ['53.4'],
      hint: '带着修正再来一轮'),
  OriginalAction('53.rope', '绳子',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'rope')),
      keys: const ['53.4'], hint: '预先承诺：把现场的硬撑前置'),
  OriginalAction('53.wall', '小墙与假设行动',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'wall')),
      keys: const ['53.3', '53.4'], hint: '小而可逆的行为实验'),
  OriginalAction(
      '53.accept',
      '接受',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'accept')),
      keys: const ['53.4'],
      hint: '控制圈：哪些该改，哪些该放下'),
  OriginalAction('53.cog', '认知重构',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'cog')),
      keys: const ['53.3'], hint: '揪出 → 查证 → 体验 → 重设'),
  OriginalAction('53.self', '自画像',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'self')),
      keys: const ['53.3'], hint: '三层性格 · 核心与展开 · 获得性格'),
  OriginalAction(
      '53.evidence',
      '证据',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'evidence')),
      keys: const ['53.3'],
      hint: '行为考古 · 他人观察 · 自述线索'),
  OriginalAction(
      '53.hypothesis',
      '主线与假设',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'hypothesis')),
      keys: const ['53.3', '53.5'],
      hint: '字母拼成词：支持与反驳'),
  OriginalAction(
      '53.analysis',
      'AI 分析',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'analysis')),
      keys: const ['53.5'],
      hint: '证据分级加权，暂定假设'),
  OriginalAction(
      '53.style',
      '决策方式',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'style')),
      keys: const ['53.1'],
      hint: '你实际是怎样做决定的'),
  OriginalAction(
      '53.shift',
      '变化',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'shift')),
      keys: const ['53.3'],
      hint: '什么真正改变过我'),
  OriginalAction(
      '53.signature',
      '签名',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'signature')),
      keys: const ['53.3'],
      hint: '如果—那么：被行为反复支持的模式'),
  OriginalAction('53.map', '原理',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'map')),
      keys: const ['53.3'], hint: '思想地图：每个理论接在哪里'),
  OriginalAction('53.goal', '目标链',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'goal')),
      keys: const ['53.1'], hint: '为什么链追到底，配一个画面'),
  OriginalAction('53.line', '一条线',
      (c, o) => pushOriginal(c, o, const ZhaojianHostPage(destination: 'line')),
      keys: const ['53.3'], hint: '选定与舍弃 · 接力 · 羡慕日志'),
  OriginalAction(
      '53.probe',
      '探测',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'probe')),
      keys: const ['53.5'],
      hint: '小探测，收敛到一条线'),
  OriginalAction(
      '53.forgo',
      '放弃拆分器',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'forgo')),
      keys: const ['53.1'],
      hint: '暂时放弃实验：预测 vs 实际'),
  OriginalAction(
      '53.growth',
      '成长回顾',
      (c, o) =>
          pushOriginal(c, o, const ZhaojianHostPage(destination: 'growth')),
      keys: const ['53.4'],
      hint: '命中率 · 谁胜出 · 自由感 · 想象深度'),
  OriginalAction('54.practice', '为目标选一种练习',
      (c, o) => pushOriginal(c, o, ZhixingTreeHomePage(initialGoal: o.goal)),
      keys: const ['54.1', '54.3', '54.4', '54.6'],
      hint: '已有目标时带入行动表单，匹配今天做得了的练习',
      usesGoal: true),
  OriginalAction('54.tools', '思想工具',
      (c, o) => pushOriginal(c, o, const ZhixingTreeHomePage(initialTab: 1)),
      keys: const ['54.2', '54.3', '54.7'], hint: '找到与问题对应的原理和课程练习'),
  OriginalAction('54.growth', '成长记录',
      (c, o) => pushOriginal(c, o, const ZhixingTreeHomePage(initialTab: 2)),
      keys: const ['54.5', '54.9'], hint: '查看实践记录和知行变化'),
  OriginalAction('54.mentor', '导师视角',
      (c, o) => pushOriginal(c, o, const ZhixingTreeHomePage(initialTab: 3)),
      keys: const ['54.8'], hint: '对照不同导师观点再决定是否采用'),
  OriginalAction('54.more', '更多练习与资料',
      (c, o) => pushOriginal(c, o, const ZhixingTreeHomePage(initialTab: 4)),
      keys: const ['54.6', '54.7'], hint: '查找树内其他工具和资料'),
  OriginalAction('55.self', '自助评估',
      (c, o) => pushOriginal(c, o, const ChangeSelfHelpPage()),
      keys: const ['55.1', '55.3'], hint: '综合主观感受与可选测量，决定是否调整行动强度', full: true),
  OriginalAction('55.quality', '测量质量检查',
      (c, o) => pushOriginal(c, o, const ChangeSelfHelpPage(qualityOnly: true)),
      keys: const ['55.2'], hint: '仅检查测量质量，不做完整自助评估'),
  OriginalAction('55.report', '自助报告',
      (c, o) => pushOriginal(c, o, const ChangeSelfHelpReportPage()),
      keys: const ['55.1', '55.3'], hint: '查现有记录和变化，再决定如何支持自己'),
  OriginalAction(
      '56.report',
      '查看体检报告',
      (c, o) =>
          pushOriginal(c, o, const MentalHealthCheckupPage(initialTab: 1)),
      keys: const ['56.1'],
      hint: '先看已有报告，再决定是否进行练习'),
  OriginalAction(
      '56.practice',
      '课程行动',
      (c, o) =>
          pushOriginal(c, o, const MentalHealthCheckupPage(initialTab: 2)),
      keys: const ['56.1', '56.2'],
      hint: '选择一项合适的行为练习'),
  OriginalAction(
      '56.retest',
      '复验',
      (c, o) =>
          pushOriginal(c, o, const MentalHealthCheckupPage(initialTab: 3)),
      keys: const ['56.3'],
      hint: '检查练习后的变化'),
  OriginalAction(
      '56.records',
      '体检档案',
      (c, o) =>
          pushOriginal(c, o, const MentalHealthCheckupPage(initialTab: 4)),
      keys: const ['56.3'],
      hint: '对比历次记录'),
  OriginalAction('57.assess', '选择量表并测评', (c, o) => _scale(c, o),
      keys: const ['57.1', '57.2'], hint: '先选具体量表，再进入答题和计分页面'),
  OriginalAction(
      '57.history', '查看某份量表的历史', (c, o) => _scale(c, o, history: true),
      keys: const ['57.3'], hint: '先选量表，再对比已有测评记录'),
  OriginalAction(
      '58.vision',
      '记录核心愿景',
      (c, o) => pushOriginal(
          c, o, VisionGoalPage(initialSection: "goal", initialGoal: o.goal)),
      keys: const ['58.1'],
      hint: '首次打开带入目标标题；已有愿景会保留',
      usesGoal: true),
  OriginalAction(
      '58.woop',
      '愿望、障碍与预案',
      (c, o) => pushOriginal(
          c,
          o,
          VisionGoalPage(
              initialSection: "woop",
              initialGoal: o.goal,
              initialPlan: _action(o))),
      keys: const ['58.2'],
      hint: '直接定位到愿景里的 WOOP 表单，已有预案保留',
      usesGoal: true),
  OriginalAction(
      '58.trigger',
      '情境触发规则',
      (c, o) =>
          pushOriginal(c, o, const VisionGoalPage(initialSection: "trigger")),
      keys: const ['58.3', '58.4'],
      hint: '在现有愿景中配置时间、地点等行动提示'),
  OriginalAction(
      '58.focus',
      '准备一次专注',
      (c, o) => pushOriginal(
          c,
          o,
          VisionFocusPreparePage(
              goal: {"title": o.goal}, initialTask: _action(o))),
      keys: const ['58.5'],
      hint: '带入任务，修改时长后自己决定是否开始计时',
      usesGoal: true),
  OriginalAction(
      '58.stats',
      '查看行动统计',
      (c, o) =>
          pushOriginal(c, o, const VisionGoalPage(initialSection: "stats")),
      keys: const ['58.6'],
      hint: '查看已有愿景的活跃天数和专注时间'),
  OriginalAction('58.hooks', '未完成事项',
      (c, o) => pushOriginal(c, o, const VisionHookHistoryPage()),
      keys: const ['58.3', '58.6'], hint: '查看上次专注留下的下一步'),
  OriginalAction('58.thought', '想法历史',
      (c, o) => pushOriginal(c, o, const VisionThoughtHistoryPage()),
      keys: const ['58.2', '58.7'], hint: '查找曾经记录的想法与启发'),
  OriginalAction('58.reflect', '反思记录',
      (c, o) => pushOriginal(c, o, const VisionReflectionHistoryPage()),
      keys: const ['58.7'], hint: '查过去的行动与反思'),
  OriginalAction(
      '59.sport', '运动练习', (c, o) => pushOriginal(c, o, const SportDetailPage()),
      keys: const ['59.1'], hint: '想活动身体时查看运动方案'),
  OriginalAction('59.meditate', '冥想练习',
      (c, o) => pushOriginal(c, o, const MeditationPracticeLibraryPage()),
      keys: const ['59.2'], hint: '行动前想安静片刻，选择一种冥想'),
  OriginalAction('59.touch', '触摸放松',
      (c, o) => pushOriginal(c, o, const TouchMystifyWallpaperPage()),
      keys: const ['59.2'], hint: '通过触摸短暂转移注意力'),
  OriginalAction('59.sleep', '睡前放松',
      (c, o) => pushOriginal(c, o, const MeditationSleepPage()),
      keys: const ['59.3'], hint: '关注休息和恢复'),
  OriginalAction('59.diet', '健康饮食',
      (c, o) => pushOriginal(c, o, const HealthDietHomePage()),
      keys: const ['59.4'], hint: '查看饮食相关工具'),
  OriginalAction('60.add', '新增语音闹钟',
      (c, o) => pushOriginal(c, o, const VoiceAlarmPage(openAdd: true)),
      keys: const ['60.1', '60.2', '60.3'], hint: '直接打开新增面板，确认时间与重复频率后才排期'),
  OriginalAction('60.night', '晚间语音提醒',
      (c, o) => pushOriginal(c, o, const VoiceAlarmPage(night: true)),
      keys: const ['60.1', '60.2', '60.5'], hint: '调整晚间提醒内容、排期或取消'),
  OriginalAction(
      '60.history',
      '唤醒记录',
      (c, o) => pushOriginal(
          c,
          o,
          const WakeupHistoryPage(
              channel: MethodChannel("com.example.quote_app/voice_alarm"))),
      keys: const ['60.4'],
      hint: '查看唤醒后保存的记录'),
  OriginalAction('61.open', '开放音乐播放器',
      (c, o) => pushOriginal(c, o, const GlobalMusicPage(openMusic: true)),
      keys: const ['61.1', '61.2', '61.3'], hint: '选择、播放或停止可后台播放的开放音乐'),
  OriginalAction('61.video', '视频音乐搜索',
      (c, o) => pushOriginal(c, o, const GlobalMusicPage()),
      keys: const ['61.1', '61.2', '61.3'],
      hint: '使用可见的原视频播放器，需自行点击播放',
      full: true),
  OriginalAction('62.rated', 'Top Rated',
      (c, o) => pushOriginal(c, o, const MovieRankingPage(initialTab: 1)),
      keys: const ['62.1', '62.2'], hint: '从Top Rated选片，再打开详情查看或分析'),
  OriginalAction('62.hot', '热门电影',
      (c, o) => pushOriginal(c, o, const MovieRankingPage(initialTab: 2)),
      keys: const ['62.1', '62.2'], hint: '从热门电影选片，再打开详情查看或分析'),
  OriginalAction('62.now', '正在上映',
      (c, o) => pushOriginal(c, o, const MovieRankingPage(initialTab: 3)),
      keys: const ['62.1', '62.2'], hint: '从正在上映选片，再打开详情查看或分析'),
  OriginalAction('62.china', '中国榜',
      (c, o) => pushOriginal(c, o, const MovieRankingPage(initialTab: 4)),
      keys: const ['62.1', '62.2'], hint: '从中国榜选片，再打开详情查看或分析'),
  OriginalAction('62.upcoming', '即将上映',
      (c, o) => pushOriginal(c, o, const MovieRankingPage(initialTab: 5)),
      keys: const ['62.1', '62.2'], hint: '从即将上映选片，再打开详情查看或分析'),
  OriginalAction('62.favorites', '已收藏电影',
      (c, o) => pushOriginal(c, o, const MovieFavoritesPage()),
      keys: const ['62.3'], hint: '查找已经收藏的影片'),
  OriginalAction('63.apod', '每日天文图',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 1)),
      keys: const ['63.1'], hint: '查看当日天文图片及说明'),
  OriginalAction('63.search', '图像搜索',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 2)),
      keys: const ['63.1', '63.3'], hint: '按关键词搜索天文图像'),
  OriginalAction('63.probes', '探测器照片',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 3)),
      keys: const ['63.1', '63.3'], hint: '按任务和探测器查看图像'),
  OriginalAction('63.mars', '火星照片',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 4)),
      keys: const ['63.1', '63.3'], hint: '浏览火星探测成果'),
  OriginalAction('63.epic', 'EPIC 地球',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 5)),
      keys: const ['63.2'], hint: '从太空看地球整体'),
  OriginalAction('63.earth', '地球影像',
      (c, o) => pushOriginal(c, o, const SpaceExplorerPage(initialTab: 6)),
      keys: const ['63.2', '63.3'], hint: '按区域查找地球影像'),
];
