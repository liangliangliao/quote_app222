import 'package:flutter/material.dart';
import '../failure_module/tal/tal_models.dart';
import '../failure_module/tal/tal_ui.dart';
import '../will_mirror/domain/model.dart';
import '../will_mirror/domain/workbench_projection.dart';
import '../will_mirror/integration/runtime.dart';
import 'journey_store.dart';

/// Show reasons in a native picker. Other cases and vault contents are never
/// sent into the WebView. Redacted, unselected or superseded motives stay out.
Future<Document?> mirrorChoice(BuildContext context) async {
  final controller = await MirrorRuntime.acquire();
  try {
    if (!context.mounted) return null;
    final choices = <Document>[];
    for (final file in controller.files) {
      for (final route in file.current(NodeKind.route)) {
        if (route.flag('redacted') || route.id != file.selectedRouteId)
          continue;
        final reasons = RouteReasons.forRoute(file, route);
        String selected(List<MirrorNode> group) => group
            .where((m) =>
                file.selectedMotiveIds.contains(m.id) && !m.flag('redacted'))
            .map((m) => m.text('summary'))
            .where((s) => s.isNotEmpty)
            .join('、');
        choices.add({
          'name': route.text('title'),
          'yes': selected(reasons.support),
          'no': selected(reasons.opposition),
          'condition': route.text('verify'),
          'first': route.text('firstStep')
        });
      }
    }
    return await showDialog<Document>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('从意志之镜选一条路线'),
                content: SizedBox(
                    width: 440,
                    child: ListView(shrinkWrap: true, children: [
                      const Text(
                          '只显示已选择的路线与动机。点击后可在知行修改。确认后采用的内容会另存至本机知行记录，不再受意志之镜原密钥保护。'),
                      if (choices.isEmpty)
                        const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Text('暂无已选路线。可在意志之镜先完成一次取舍。')),
                      for (final c in choices)
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(c['name']),
                            subtitle: Text([
                              if (c['yes'] != '') '支持 · ${c['yes']}',
                              if (c['no'] != '') '顾虑 · ${c['no']}',
                              if (c['condition'] != '')
                                '需核实 · ${c['condition']}',
                              if (c['first'] != '') '第一步 · ${c['first']}'
                            ].join('\n')),
                            onTap: () => Navigator.pop(ctx, c))
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('取消'))
                ]));
  } finally {
    await MirrorRuntime.release(controller);
  }
}

Future<Document?> reviewWithTal(BuildContext context, Document args) async {
  final record = await Navigator.of(context).push<TalRecord>(MaterialPageRoute(
      builder: (ctx) => Scaffold(
          appBar: AppBar(title: const Text('复盘这次行动')),
          body: SafeArea(
              child: SingleChildScrollView(
                  child: TalReflectionPanel(
                      source: 'goal_action',
                      eventId: 'goal_action:${args['id']}',
                      subjectKey: 'goal_action:${args['goal']}',
                      initialPlan: args['expected'] as String,
                      initialObserved: args['observed'] as String,
                      onSaved: (r) async {
                        if (ctx.mounted) Navigator.pop(ctx, r);
                      }))))));
  if (record == null) return null;
  final trial = record.currentTrial;
  return {
    'event': record.eventId,
    'choice': record.choice.name,
    'lesson': record.reflection['lessons'] ?? '',
    if (trial != null && trial.evidence.isEmpty) ...{
      'trial': trial.id,
      'change': trial.action,
      'when': trial.trigger,
      'test': trial.check
    }
  };
}

Future<void> sendTalResult(Document args) async {
  final key = args['event'] as String;
  if (!key.startsWith('goal_action:')) throw ArgumentError();
  await TalEnvironment.instance.ledger.appendOutcome(key,
      trialId: args['trial'] as String,
      evidenceId: 'goal_action:${args['id']}',
      actionDone: true,
      outcome: args['effect'] as String,
      observation: args['fact'] as String);
}
