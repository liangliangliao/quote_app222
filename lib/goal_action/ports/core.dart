import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../behavior_tracking/behavior_tracking_dao.dart';
import '../../behavior_tracking/behavior_tracking_models.dart';
import '../../movie_role_lab/movie_role_lab_subtitle_dao.dart';
import '../../self_worth_ai/self_worth_ai_engine.dart';
import '../../will_mirror/domain/model.dart';
import '../../will_mirror/integration/runtime.dart';
import '../../will_mirror/presentation/sheets.dart';
import '../field_links.dart';
import '../journey_store.dart';
import '../practice_links.dart';
import 'contract.dart';
import 'voice.dart';

Future<WorkTask?> coreTask(WorkOrder o) async {
  switch (o.module) {
    case 8:
    case 9:
      return _plan(o);
    case 19:
    case 20:
    case 21:
      return _knowledge(o);
    case 22:
    case 40:
      return _observe(o);
    case 38:
      return voiceTask(o);
    case 39:
      return _role(o);
    case 41:
      return _worth(o);
    case 51:
      return _mirror(o);
    default:
      return null;
  }
}

Future<WorkTask> _plan(WorkOrder o) async {
  final card = o.module == 8;
  final key = card ? 'card' : 'plan';
  final label = card ? 'WOOP 行动卡' : '行动心理计划';
  Future<Document> call([Document? write]) async {
    final r = await fieldLinks({...o.binding, 'op': 'inspect', ...?write},
        database: o.db);
    if (r == null || r['conflict'] != null)
      throw StateError(r?['conflict'] ?? '当前行动已有变化，请重新核对。');
    return r;
  }

  final r = await call();
  final existing = r[key];
  final feedback = (r['feedback'] as List)
      .cast<Document>()
      .where((e) => (e['source'] as String).startsWith(card ? 'WOOP' : '行动心理'))
      .toList();
  final cue =
      (r['cue'] as String).isNotEmpty && (r['response'] as String).isNotEmpty;
  if (existing == null) {
    if ((r['removed'] as List).contains(key) ||
        (r['different'] as List).contains(key))
      throw StateError('原来的记录已移除或有改动。请核对原记录，或另行安排一次行动。');
    if (r['publish'] != true) throw StateError('请先核实行动前提和时间，解除阻碍后再生成$label。');
    if (card && !cue) {
      return WorkTask(
          title: 'WOOP · 给障碍配一个行动',
          description: '选择什么时候触发、到时做什么。带回并采用后，可以再确认写入 WOOP 行动卡。',
          fields: [
            WorkField('when', '如果遇到什么情况', initial: o.sourceData['when'] ?? ''),
            WorkField('step', '那么我先做什么', initial: o.first)
          ],
          submit: (v) async => WorkResult(
              kind: 'cue',
              text: '如果${v['when']}，就${v['step']}',
              next: v['step']!,
              data: {'when': v['when'], 'response': v['step']}));
    }
    if (!cue && (card || r['trigger'] == ''))
      throw StateError('请先在当前行动中设置「如果…就…」预案或行动时间。');
  }
  return WorkTask(
      title: existing == null ? '生成$label' : '核对$label #$existing',
      description: [
        if (cue) '如果${r['cue']}，就${r['response']}',
        if (!card && r['trigger'] != '') '行动时间 · ${r['trigger']}',
        if (existing == null)
          '将上面的安排写入本机$label。'
        else
          '原记录 · ${r['${key}Active'] == true ? '进行中' : r['completed'] == true ? '已标记完成' : '非活动'}。原页状态不会替代验收。',
      ].join('\n'),
      fields: [
        if (feedback.isNotEmpty)
          WorkField('choice', '选择要带回的复盘或日志', required: false, options: {
            for (final e in feedback)
              e['key']: '${e['source']} · ${e['text']} ${e['change']}'
          }),
      ],
      button: existing == null ? '保存到$label并带回' : '带回所选结果',
      writes: existing == null,
      submit: (v) async {
        final now = await call();
        if (now['token'] != r['token']) throw StateError('计划有更新，请重新打开。');
        final after = existing != null
            ? now
            : await call({
                'op': 'publish',
                'token': r['token'],
                'confirm': true,
                key: true
              });
        final id = after[key];
        if (id == null) throw StateError('原计划没有保存成功。');
        final selected =
            feedback.where((e) => e['key'] == v['choice']).firstOrNull;
        return WorkResult(
            recordId: '$id',
            kind: selected == null ? 'insight' : 'review',
            text: [
              '$label #$id',
              if (selected != null)
                '${selected['source']} · ${selected['text']}'
              else if (after['completed'] == true)
                '原计划已标记完成，结果待核实'
              else if (cue)
                '如果${r['cue']}，就${r['response']}'
              else
                '${o.action} · ${r['trigger']}'
            ].join('\n'),
            next: selected?['change'] ?? '',
            data: {
              'key': selected?['key'] ?? '',
              'active': after['${key}Active']
            });
      });
}

Future<WorkTask> _knowledge(WorkOrder o) async {
  final books = switch (o.module) {
    19 => ['yangming', 'laozi'],
    20 => ['william_james', 'nietzsche', 'frankl', 'dewey'],
    _ => [
        'harvard_positive_psychology',
        'bandura',
        'gollwitzer',
        'oettingen',
        'self_determination',
        'act'
      ]
  };
  final library = jsonDecode(await rootBundle.loadString(
      'assets/zhixing_tree/knowledge_systems_v2_0.json')) as Document;
  final options = <String, String>{};
  for (final s in (library['systems'] as List)
      .cast<Document>()
      .where((s) => books.contains(s['systemId']))) {
    for (final idea
        in (s['coreIdeas'] as List).cast<String>().take(3).indexed) {
      options['${s['systemId']}:${idea.$1}'] = '${s['thinker']} · ${idea.$2}';
    }
  }
  return WorkTask(
      title: const {
        19: '中国思想 · 从一件事练习',
        20: '西方思想 · 比较选择',
        21: '心理学 · 做一个小实验'
      }[o.module]!,
      description: '按本次选择查阅知行树知识库。内容为方法转述，可直接退出。不会改变你的长期参考偏好。',
      fields: [
        WorkField('idea', '选一个想试的观点', options: options),
        WorkField('step', '我愿意尝试的动作', initial: o.first, required: false),
        WorkField('signal', '怎样看出这条建议有没有用', initial: o.proof, required: false)
      ],
      submit: (v) async => WorkResult(
              text: [
                options[v['idea']]!,
                if ((v['signal'] ?? '').isNotEmpty) '核对 · ${v['signal']}'
              ].join('\n'),
              next: v['step'] ?? '',
              data: {
                'system': v['idea'],
                'version': library['knowledge_version']
              }));
}

Future<WorkTask> _observe(WorkOrder o) async {
  final focus = o.operation == '22.3', own = o.module == 40;
  final dao = BehaviorTrackingDao(database: () async => o.db);
  Future<List<Document>> choices() async => focus
      ? [
          for (final r in await dao.recent(limit: 160))
            if (r.source == 'pomodoro_event_bus')
              {
                'key': 'record-${r.id}-${r.createdAtMs}',
                'text': '${r.title} · ${r.shortTermResult}',
                'at': r.createdAtMs
              }
        ]
      : await nativeObservations(o.db, o.module);
  final rows = await choices();
  final role = focus
      ? '专注时段'
      : own
          ? '自我证据'
          : '行为观察';
  if (focus && rows.isEmpty) throw StateError('暂无已结束的番茄钟记录，可先完成一次专注。');
  return WorkTask(
      title: '$role · 对照本次行动',
      description: own
          ? '只提取选中卡片里的行为。标签和分数不会带回。'
          : focus
              ? '只带回所选专注时段，不推断行动完成。'
              : '可从行为观察选一条，或记录刚才真正做过的事。新建会保存到行为观察。',
      fields: [
        if (rows.isNotEmpty)
          WorkField('choice', '选择记录', options: {
            if (!own && !focus) 'new': '记录刚做过的行为',
            for (final r in rows)
              r['key']:
                  '${DateTime.fromMillisecondsSinceEpoch(r['at']).toString().substring(0, 10)} · ${r['text']}'
          }),
        if (!focus && !own) ...[
          WorkField('did', '新增时填写 · 实际做过的事',
              initial: o.action, required: rows.isEmpty),
          WorkField('observed', '新增时填写 · 实际结果',
              initial: o.fact, required: rows.isEmpty)
        ],
        if (own && rows.isEmpty)
          const WorkField('observed', '暂无历史卡片，写一项亲眼观察到的行为（仅留在知行）'),
        const WorkField('note', '这条记录能说明什么，不能说明什么', required: false)
      ],
      button: own || focus ? '带回观察' : '确认所选记录并带回',
      writes: !own && !focus,
      submit: (v) async {
        final selected = v['choice'] ?? 'new';
        final note = v['note'] ?? '';
        if (selected != 'new') {
          final item =
              (await choices()).where((r) => r['key'] == selected).firstOrNull;
          if (item == null ||
              item['text'] !=
                  rows.singleWhere((r) => r['key'] == selected)['text'])
            throw StateError('原记录已有变化，请重新选取。');
          return WorkResult(
              kind: 'fact',
              recordId: selected,
              text: item['text'],
              data: {'note': note, 'at': item['at']});
        }
        final obs = v['observed'] ?? '', did = v['did'] ?? '';
        if (obs.isEmpty || (!own && did.isEmpty))
          throw StateError('请填写发生过的动作和实际结果。');
        if (own)
          return WorkResult(kind: 'fact', text: obs, data: {'note': note});
        final text = '$did · $obs';
        if (o.previous?.text == text && o.previous?.data['new'] == true)
          return o.previous!;
        final row = BehaviorTrackingRecord.blank(primaryLayer: '行为层面').copyWith(
            category: '知行',
            title: o.action,
            behavior: did,
            outcome: obs,
            source: 'zhixing');
        final id = await dao.save(row);
        return WorkResult(
            kind: 'fact',
            recordId: '$id',
            text: text,
            data: {'new': true, 'note': note, 'prior': did, 'observed': obs});
      });
}

Future<WorkTask> _role(WorkOrder o) async {
  await MovieRoleLabSubtitleDao().ensureTables(o.db);
  final rows = await o.db.rawQuery(
      '''SELECT e.id, e.title, e.summary, s.movie_title FROM movie_role_lab_episodes e
      LEFT JOIN movie_role_lab_subtitles s ON e.movie_id=s.movie_id ORDER BY e.created_at_ms DESC LIMIT 120''');
  final options = {
    'own': '自己设定情境',
    for (final r in rows)
      '${r['id']}':
          '${r['movie_title'] ?? ''} · ${r['title'] ?? ''} ${r['summary'] ?? ''}'
  };
  return WorkTask(
      title: '电影角色实验 · 排练一次对话',
      description: '可参考本机已拆解的电影场景。排练中的回答不能代表他人的真实反应。',
      fields: [
        WorkField('episode', '场景', options: options, initial: 'own'),
        WorkField('scene', '我准备面对的情况',
            initial: o.need.isEmpty ? o.action : o.need),
        const WorkField('reaction', '设想对方会说什么'),
        WorkField('reply', '我愿意怎样回应', initial: o.first)
      ],
      submit: (v) async => WorkResult(
          kind: 'cue',
          text: '${v['scene']}\n假设对方说「${v['reaction']}」',
          next: v['reply']!,
          recordId: v['episode'] == 'own' ? '' : v['episode']!,
          data: {'when': v['reaction'], 'response': v['reply']}));
}

WorkTask _worth(WorkOrder o) {
  final options = SelfWorthProductRegistry.features;
  return WorkTask(
      title: '真实自尊 · 选择一项练习',
      description: '原模块在本机生成行动卡，只带回你选择的练习建议。',
      fields: [
        WorkField('event', '这次发生的事',
            initial: o.fact.isEmpty ? o.action : o.fact),
        WorkField('practice', '选择练习',
            options: {for (final f in options) f.id: f.title})
      ],
      submit: (v) async {
        final f = options.singleWhere((e) => e.id == v['practice']);
        final r = const SelfWorthAiEngine()
            .runFeature(feature: f, userInput: v['event']!);
        return WorkResult(
            kind: 'recovery',
            text: '${f.title} · ${r.valueReframe}\n${r.reviewQuestions.last}',
            next: r.action,
            data: {'practice': f.id});
      });
}

WorkTask _mirror(WorkOrder o) {
  final retract = o.operation == '51.7';
  return WorkTask(
      title: retract ? '意志之镜 · 核对与撤回依据' : '意志之镜 · 核对已选路线',
      description: retract
          ? '选择一条依据，由意志之镜显示依赖范围并确认。仅返回撤回状态。此前已明确复制到知行的记录单独保留。'
          : '只带回你亲自点选的路线、动机和条件。复制后保存在本机知行历程中，不再受意志之镜原密钥保护。',
      button: retract ? '选取要核对的依据' : '选择路线并带回',
      writes: retract,
      fields: const [],
      submit: (_) async {
        final ctx = o.context;
        if (ctx == null || !ctx.mounted) return null;
        if (!retract) {
          final m = await mirrorChoice(ctx);
          if (m == null) return null;
          return WorkResult(
              kind: 'plan',
              text: [
                m['name'],
                if (m['yes'] != '') '支持 · ${m['yes']}',
                if (m['no'] != '') '顾虑 · ${m['no']}'
              ].join('\n'),
              next: m['first'],
              data: {'need': m['condition']});
        }
        final controller = await MirrorRuntime.acquire();
        try {
          if (!ctx.mounted) return null;
          final nodes = [
            for (final file in controller.files)
              ...file
                  .current(NodeKind.evidence)
                  .where((n) => !n.flag('redacted'))
          ];
          if (nodes.isEmpty) throw StateError('意志之镜暂无可选依据。');
          final node = await showDialog<MirrorNode>(
              context: ctx,
              builder: (c) =>
                  SimpleDialog(title: const Text('选择依据'), children: [
                    for (final n in nodes)
                      SimpleDialogOption(
                          onPressed: () => Navigator.pop(c, n),
                          child: Text([
                            n.text('title'),
                            n.text('summary'),
                            n.text('content'),
                            n.id
                          ].firstWhere((s) => s.isNotEmpty)))
                  ]));
          if (node == null || !ctx.mounted) return null;
          await showNodeDetails(ctx, controller, node);
          if (controller.resolve(node.id)?.usable == true) return null;
          return const WorkResult(text: '意志之镜中选中的依据已撤回，后续请重新核对选择。');
        } finally {
          await MirrorRuntime.release(controller);
        }
      });
}
