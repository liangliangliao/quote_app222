part of 'growth.dart';

// Use native serializers for every course. Their existing action lists live
// in notify_config. Append inside a transaction to avoid dropping concurrent
// edits. Deliberately bypass GoalSettingDao.saveAction's remote upload.
const _courseKeys = {
  27: 'goal_setting_module_actions_v1',
  28: 'happiness_module_actions_v1',
  29: 'stress_module_actions_v1',
  30: 'positive_psych_module_actions_v1',
  31: 'yangming_actions_v1',
};
typedef _Row = Map<String, dynamic>;

Future<List<_Row>> _courseItems(DatabaseExecutor db, String key) async {
  final rows = await db.query('notify_config',
      columns: ['value'], where: 'key=?', whereArgs: [key]);
  final raw = rows.firstOrNull?['value'] as String?;
  if (raw == null || raw.isEmpty) return [];
  return (jsonDecode(raw) as List).cast<_Row>();
}

Future<WorkTask> _course(WorkOrder o) async {
  final key = _courseKeys[o.module]!;
  final previous = o.previous;
  if (previous != null && previous.recordId.isNotEmpty) {
    final row = (await _courseItems(o.db, key))
        .where((r) => r['id'] == previous.recordId)
        .firstOrNull;
    if (row == null) throw StateError('原课程的这项练习已删除，请先核对原记录。');
    final status = const {
          'todo': '待开始',
          'doing': '进行中',
          'done': '已记录完成',
          'partial': '部分完成',
          'failed': '受阻',
          'skipped': '跳过'
        }[row['status']] ??
        '待核实';
    final fact = (row['factLog'] ?? row['fact'] ?? '').toString();
    final adjustment =
        (row['nextStepNote'] ?? row['nextStepSuggestion'] ?? '').toString();
    return WorkTask(
        title: '核对原课程练习',
        description:
            '${row['title'] ?? row['taskTitle']} · $status。只带回你选择的部分，原记录不变。',
        fields: [
          WorkField('pick', '选取要带回的信息', initial: 'status', options: {
            'status': '仅练习状态',
            if (fact.isNotEmpty) 'fact': '练习记录 · $fact',
            if (adjustment.isNotEmpty) 'adjust': '后续建议 · $adjustment'
          })
        ],
        submit: (v) async {
          final now = (await _courseItems(o.db, key))
              .where((r) => r['id'] == previous.recordId)
              .firstOrNull;
          if (jsonEncode(now) != jsonEncode(row))
            throw StateError('原记录已有变化，请重新核对。');
          return WorkResult(
              kind: v['pick'] == 'fact' ? 'fact' : 'review',
              recordId: previous.recordId,
              text: v['pick'] == 'fact' ? fact : '原课程练习 · $status。行动成果仍需核实。',
              next: v['pick'] == 'adjust' ? adjustment : '',
              data: {'status': row['status']});
        });
  }
  final options = switch (o.module) {
    27 => {for (final s in goalSettingSegments) s.id: s.title},
    28 => {for (final u in happinessUnits) u.id: u.title},
    29 => {for (final u in stressUnits) u.id: u.title},
    30 => {for (final s in positivePsychSegments) s.id: s.title},
    _ => {
        for (final u in yangmingLessons)
          u.id: '${u.title} · ${u.problemTypes.join('、')}'
      },
  };
  return WorkTask(
      title: const {
        27: '目标设定 · 澄清成果',
        28: '幸福课 · 情境练习',
        29: '压力与恢复 · 调整负荷',
        30: '积极心理 · 核对解释',
        31: '知行书院 · 迁移练习'
      }[o.module]!,
      description: '自选课程练习。只在你选择保存时，将目标、动作和核对标准写入原课程的本机待办。练习完成和目标达成分别判断。',
      writes: true,
      fields: [
        WorkField('unit', '本次想借用的课程内容', options: options),
        if (o.module == 28)
          const WorkField('level', '这次的投入',
              initial: 'easy',
              options: {'easy': '轻量', 'standard': '标准', 'stretch': '挑战'}),
        WorkField(
            'attempt',
            const {
              27: '我希望看到的具体成果',
              28: '本次想练习的情境',
              29: '目前感到压力的事情',
              30: '我想重新核对的判断',
              31: '道理明白，实际难在哪里？'
            }[o.module]!,
            initial: switch (o.module) {
              27 => o.standard,
              29 || 31 => o.need,
              30 => o.fact,
              _ => o.action
            }),
        WorkField('check', '想核对的信号',
            initial: o.proof.isEmpty ? o.standard : o.proof),
        const WorkField('save', '记录去向',
            initial: 'no', options: {'no': '仅带回知行', 'yes': '在原课中同时建立本机练习'}),
      ],
      submit: (v) async {
        final (row, result) = _courseAction(o, v);
        if (v['save'] != 'yes') return result;
        await o.db.transaction((txn) async {
          final items = await _courseItems(txn, key);
          if (items.any((e) => e['id'] == row['id'])) return;
          items.insert(0, row);
          await txn.insert(
              'notify_config', {'key': key, 'value': jsonEncode(items)},
              conflictAlgorithm: ConflictAlgorithm.replace);
        });
        return WorkResult(
            text: result.text,
            kind: result.kind,
            next: result.next,
            data: result.data,
            recordId: row['id']);
      });
}

(_Row, WorkResult) _courseAction(WorkOrder o, _Values v) {
  final unit = v['unit']!, attempt = v['attempt']!, check = v['check']!;
  final id = 'ga_${sha256.convert(utf8.encode(jsonEncode([
        o.linkId,
        o.module,
        unit,
        attempt,
        check,
        v['level']
      ])))}';
  final ms = DateTime.now().millisecondsSinceEpoch,
      title = '${o.goal} · ${o.action}';
  final hint = '${_step(o)}';
  const source = 'user_custom';
  late final _Row row;
  late final String first, why;
  switch (o.module) {
    case 27:
      final s = goalSettingSegments.firstWhere((e) => e.id == unit);
      why = '${s.title} · ${s.reflectionQuestion}';
      first = s.howSteps.firstOrNull ?? s.defaultActionBody;
      row = GoalSettingAction(
              id: id,
              segmentId: s.id,
              segmentTitle: s.title,
              source: source,
              title: title,
              body: '$attempt\n${s.defaultActionBody}',
              steps: s.howSteps,
              level: 'easy',
              successCriteria: check,
              fallbackAction: hint,
              reviewQuestion: s.reflectionQuestion,
              createdAt: ms)
          .toJson();
    case 28:
      final u = happinessUnits.firstWhere((e) => e.id == unit);
      final plan = actionPlanFor(u, v['level']!);
      why = '${u.title} · ${plan.recordFocus}';
      first = plan.steps.firstOrNull ?? plan.fallbackAction;
      row = HappinessAction(
              id: id,
              unitId: u.id,
              unitTitle: u.title,
              source: source,
              title: title,
              body: '$attempt\n${plan.intro}',
              difficulty: v['level']!,
              duration: '自定',
              successCriteria: check,
              fallbackAction: plan.fallbackAction,
              reviewQuestion: u.reflectionQuestion,
              createdAt: ms,
              steps: plan.steps,
              stepMarks: List.filled(plan.steps.length, false))
          .toJson();
    case 29:
      final u = stressUnits.firstWhere((e) => e.id == unit);
      why = '${u.title} · ${u.reflectionQuestion}';
      first = u.howSteps.firstOrNull ?? u.defaultActionBody;
      row = StressAction(
              id: id,
              unitId: u.id,
              unitTitle: u.title,
              source: source,
              title: title,
              body: '$attempt\n${u.defaultActionBody}',
              difficulty: 'easy',
              duration: '自定',
              successCriteria: check,
              fallbackAction: '暂停，等恢复后重新评估。',
              reviewQuestion: u.reflectionQuestion,
              createdAt: ms,
              steps: u.howSteps,
              stepMarks: List.filled(u.howSteps.length, false))
          .toJson();
    case 30:
      final s = positivePsychSegments.firstWhere((e) => e.id == unit);
      why = '${s.title} · ${s.reflectionQuestion}';
      first = s.howSteps.firstOrNull ?? s.defaultActionBody;
      row = PositivePsychAction(
              id: id,
              segmentId: s.id,
              segmentTitle: s.title,
              source: source,
              title: title,
              body: '$attempt\n${s.defaultActionBody}',
              steps: s.howSteps,
              level: 'easy',
              successCriteria: check,
              fallbackAction: hint,
              reviewQuestion: s.reflectionQuestion,
              createdAt: ms)
          .toJson();
    default:
      final l = yangmingLessons.firstWhere((e) => e.id == unit);
      why = '${l.title} · ${l.missionTitle}';
      first = l.actionPlans.firstOrNull ?? l.missionSetup;
      row = YangmingDao()
          .createAction(
              lessonId: l.id,
              lessonTitle: l.title,
              taskTitle: title,
              instruction: '$attempt\n$first\n核对 · $check',
              source: 'manual',
              reviewQuestion: l.reviewPrompts.firstOrNull ?? check)
          .copyWith(id: id)
          .toJson();
  }
  return (
    row,
    WorkResult(
        kind: o.module == 29 ? 'recovery' : 'first',
        text: '$why\n本次核对 · $check',
        next: '针对「$attempt」$first',
        data: {'unit': unit})
  );
}

WorkTask _moodChanges(WorkOrder o) => WorkTask(
      title: '只看自选时段的情绪变化',
      description: '只在本机展示日期与心情，不读取信念、事件或日记。关闭时可自选节奏，回传仅保留所选节奏。',
      fields: [
        const WorkField('days', '查看时段',
            options: {'1': '今天', '7': '最近七天', '30': '最近三十天'})
      ],
      button: '查看变化并选择节奏',
      submit: (v) async {
        final now = DateTime.now(), days = int.parse(v['days']!);
        final start = DateTime(now.year, now.month, now.day - days + 1)
            .toString()
            .substring(0, 10);
        final list = await o.db.query('emotions',
            columns: ['inserted_at', 'emoji_name', 'emoji_char'],
            where: 'inserted_at >= ? AND inserted_at <= ?',
            whereArgs: [start, now.toString()],
            orderBy: 'inserted_at DESC');
        if (list.isEmpty) throw StateError('所选时段暂无记录。你可以改选时段或在当下心情里记录。');
        final ctx = o.context;
        if (ctx == null || !ctx.mounted) return null;
        final pace = await showDialog<String>(
            context: ctx,
            builder: (c) => AlertDialog(
                    title: const Text('我的心情变化'),
                    content: SizedBox(
                        width: 400,
                        child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: list.length,
                            itemBuilder: (_, i) {
                              final r = list[i];
                              return ListTile(
                                  title: Text(
                                      '${r['emoji_char']} ${r['emoji_name']}'),
                                  subtitle: Text(r['inserted_at'].toString()));
                            })),
                    actions: [
                      for (final p in ['先恢复', '降低负荷', '维持原安排'])
                        TextButton(
                            onPressed: () => Navigator.pop(c, p),
                            child: Text(p))
                    ]));
        return pace == null
            ? null
            : WorkResult(kind: 'recovery', text: '我选择的节奏 · $pace');
      },
    );

Future<WorkTask> _perfection(WorkOrder o) async {
  final seed = jsonDecode(await rootBundle.loadString(
      'assets/failure_module/seed_failure_perfection.json')) as _Row;
  final options = {
    for (final t in (seed['tasks'] as List).cast<_Row>().map(FpTask.fromMap))
      t.taskId: t
  };
  return WorkTask(
      title: '失败与完美主义 · 选择练习',
      writes: true,
      description: '选一个适合本次受挫的练习。保存学习卡时只记入你总结的经验与练习标题，不自动记为已做。',
      fields: [
        WorkField('task', '想试的练习', options: {
          for (final t in options.values)
            t.taskId: '${t.title} · ${t.durationMin}分钟\n${t.description}'
        }),
        WorkField('lesson', '想保留的一条经验', initial: o.fact, required: false),
        const WorkField('save', '记录去向',
            initial: 'no',
            options: {'no': '只带回练习建议', 'yes': '另存一张学习卡到失败与完美主义'}),
      ],
      submit: (v) async {
        final task = options[v['task']]!;
        if (v['save'] == 'yes' && (v['lesson'] ?? '').isEmpty)
          throw StateError('请写下这一次实际学到的经验。');
        final result = WorkResult(
            kind: 'review',
            text: [
              task.title,
              if (task.steps.length > 1) task.steps.skip(1).join('\n'),
              if ((v['lesson'] ?? '').isNotEmpty) '经验 · ${v['lesson']}'
            ].join('\n'),
            next: task.steps.firstOrNull ?? task.description,
            data: {'task': task.taskId});
        return _returnRecord(
            o,
            v,
            result,
            () => FpDao(openDatabase: () async => o.db).addLearningCard(
                title: task.title,
                body: v['lesson']!,
                tags: ['知行', task.conceptId]));
      });
}

WorkTask _testBelief(WorkOrder o) {
  final options = {for (final t in beliefActionTemplates) t.id: t};
  return WorkTask(
      title: '信念工坊 · 微实验拆步',
      writes: true,
      description: '选择真实行动模板，带回最小动作与核对信号。可以在信念工坊留下进行中的练习，不会写成已完成。',
      fields: [
        WorkField('belief', '我想核对的信念',
            initial: o.need.isNotEmpty ? o.need : o.sourceText),
        WorkField('template', '选择模板', options: {
          for (final t in options.values)
            t.id: '${t.title} · ${t.operationalDefinition}'
        }),
        WorkField('check', '如何观察效果', initial: o.proof),
        _save
      ],
      submit: (v) async {
        final t = options[v['template']]!;
        final steps = buildBeliefActionStepsFromTemplate(
            template: t, conceptTitle: v['belief']!);
        final stepsToTry =
            steps.expand((s) => s.choices).map((e) => e.text).toList();
        final result = WorkResult(
            kind: 'plan',
            text: '待验证 · ${v['belief']}\n${t.title}\n观察 · ${v['check']}',
            next: stepsToTry.firstOrNull ?? t.operationalDefinition,
            data: {
              'template': t.id,
              'criteria': t.successCriteria,
              'prediction': v['belief'],
              'check': v['check'],
              'change': stepsToTry.firstOrNull ?? t.operationalDefinition,
            });
        return _returnRecord(o, v, result, () async {
          final id =
              'actionrun:${t.id}:${DateTime.now().microsecondsSinceEpoch}';
          await BeliefDao(database: o.db)
              .upsertProgress(id, status: 1, payload: {
            'title': '行动模板 · ${t.title}',
            'subtitle': '${o.action} · ${v['belief']}',
            'conceptId': t.conceptId,
            'templateId': t.id,
            'template': t.toJson(),
            'idx': 0,
            'ans': {},
            'signal': v['check']
          });
          return id;
        });
      });
}

Future<WorkTask> _changeSource(WorkOrder o) async {
  final exists = await o.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('cc_learning_documents','cc_learning_chapters','cc_learning_sections')");
  final sections = exists.length == 3
      ? await o.db.rawQuery(
          '''SELECT s.id,d.title AS doc,c.title AS chapter,s.title AS section
    FROM cc_learning_sections s JOIN cc_learning_chapters c ON c.id=s.chapter_id
    JOIN cc_learning_documents d ON d.id=c.document_id ORDER BY d.id DESC,c.chapter_index,s.section_index''')
      : <_Row>[];
  final choices = {
    'core': '课程总纲 · $consciousChangeCoreIdea',
    for (final s in sections)
      '${s['id']}': '${s['doc']} · ${s['chapter']} · ${s['section']}'
  };
  return WorkTask(
      title: '有意识的改变 · 选取参考',
      description: '从本机已有书目定位一个章节。只带回所选资料的标题与本人填写的做法，不复制原文、不改变阅读进度。',
      fields: [
        WorkField('source', '选取章节或课程总纲', options: choices),
        WorkField('try', '我想借此试一次什么？', initial: _step(o)),
        WorkField('check', '怎么知道改变有帮助？', initial: o.proof)
      ],
      submit: (v) async {
        final id = v['source']!;
        if (id != 'core' &&
            (await o.db.query('cc_learning_sections',
                    columns: ['id'], where: 'id=?', whereArgs: [id]))
                .isEmpty) throw StateError('该章节已被删除，请重新选取。');
        return WorkResult(
            kind: 'plan',
            text:
                '参考 · ${id == 'core' ? '有意识的改变课程总纲' : choices[id]}\n核对 · ${v['check']}',
            next: v['try']!,
            recordId: id == 'core' ? '' : id);
      });
}

WorkTask _changeExercise(WorkOrder o) {
  final tasks = {
    for (final c in ChangeLabSeed.concepts)
      for (final t in c.tasks) t.id: (c, t)
  };
  final transfer = ReviewTransfer(o);
  final canPlan = transfer.canPlan;
  final reviewed = const {42, 46}.contains(o.sourceModule);
  final fact = reviewed ? o.fromSource('observed') : o.fact;
  final prior = o.fromSource('prior');
  final check =
      o.sourceModule == 46 ? o.fromSource('prediction') : o.fromSource('check');
  return WorkTask(
      title: '改变实验室 · 找到一个可调整的条件',
      writes: canPlan,
      description: [
        if (fact.isNotEmpty) '上次观察 · $fact',
        '只改一个条件，试过以后再核对结果。',
        if (canPlan) '可把试验存回原复盘卡。保存计划不会将行动标记为完成。'
      ].join('\n'),
      fields: [
        WorkField('task', '卡点与练习', options: {
          for (final e in tasks.entries)
            e.key:
                '${e.value.$1.title} · ${e.value.$2.title}（${e.value.$2.estimatedMinutes}分钟）'
        }),
        WorkField('prior', '想调整的原做法',
            initial: prior.isNotEmpty
                ? prior
                : o.action.isNotEmpty
                    ? o.action
                    : _step(o)),
        WorkField('change', '本次只改变什么？',
            initial: reviewed
                ? o.fromSource('change')
                : o.sourceModule != 0
                    ? o.first
                    : ''),
        WorkField('check', '如何核对改变的效果',
            initial: check.isEmpty ? o.proof : check),
        if (canPlan) ...[
          WorkField('when', '何时试验',
              required: false,
              initial: [o.date, o.time].where((s) => s.isNotEmpty).join(' ')),
          const WorkField('recordTrial', '记录去向',
              initial: 'no', options: {'no': '只带回知行', 'yes': '保存为这张复盘卡的下一次试验'})
        ]
      ],
      submit: (v) async {
        final (c, t) = tasks[v['task']]!;
        final trial = v['recordTrial'] == 'yes' ? await transfer.plan(v) : null;
        return WorkResult(
            kind: 'plan',
            recordId: trial?.id ?? '',
            text:
                '${c.oneLineSummary}\n原做法 · ${v['prior']}\n练习 · ${t.instructions}\n核对 · ${v['check']}\n困难时 · ${t.fallbackHint}',
            next: v['change']!,
            data: {
              'task': t.id,
              'concept': c.id,
              'prior': v['prior'],
              'change': v['change'],
              'response': v['change'],
              'check': v['check'],
              if (canPlan) 'when': v['when'] ?? '',
              if (trial != null) ...{
                'trialId': trial.id,
                'reviewId': o.sourceId
              }
            });
      });
}

WorkTask _concept(WorkOrder o) {
  final concepts = ActionEngineRepository().listConcepts();
  final choices = {
    for (final c in concepts)
      for (final d in c.directions)
        for (final m in d.modules)
          if (m.steps.isNotEmpty) '${c.concept}/${d.id}/${m.id}': (c, d, m)
  };
  return WorkTask(
      title: '概念实践 · 形成行动链',
      writes: true,
      description: '选一条概念实践引擎里的具体路径。保存后可在原模块按步骤继续，练习中的模拟不会记为现实成果。',
      fields: [
        WorkField('path', '概念、方向与行动', options: {
          for (final e in choices.entries)
            e.key:
                '${e.value.$1.concept} · ${e.value.$2.title} · ${e.value.$3.title}'
        }),
        WorkField('context', '我要应用在哪件事上？', initial: o.action),
        WorkField('domain', '场景', initial: o.stage.isEmpty ? '日常' : o.stage),
        _save
      ],
      submit: (v) async {
        final (c, d, m) = choices[v['path']]!;
        final first = m.steps.first;
        final step = first.directInstruction?.isNotEmpty == true
            ? first.directInstruction!
            : first.text;
        final result = WorkResult(
            kind: 'plan',
            text:
                '${m.title} · ${m.realityMeaning}\n${m.steps.map((s) => s.text).join(' → ')}\n完成信号 · ${first.doneSignal ?? m.factDoneSignal}',
            next: '${v['context']} · $step',
            data: {'concept': c.concept, 'module': m.id, 'direction': d.id});
        return _returnRecord(o, v, result, () async {
          final now = DateTime.now();
          final id = 'ga_${now.microsecondsSinceEpoch}';
          await ActionEngineDao(database: o.db).savePlan(ActionPlan(
              planId: id,
              concept: c.concept,
              goal: o.goal,
              domain: v['domain']!,
              title: v['context']!,
              provider: 'builtin',
              model: '',
              transportMode: 'local',
              steps: m.steps,
              createdAt: now,
              updatedAt: now,
              sourceDirectionId: d.id,
              sourceDirectionTitle: d.title));
          return id;
        });
      });
}
