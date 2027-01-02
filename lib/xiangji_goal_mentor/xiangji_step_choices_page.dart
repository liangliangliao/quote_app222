import 'package:flutter/material.dart';
import 'xiangji_engine.dart';
import 'xiangji_knowledge_repository.dart';
import 'xiangji_models.dart';

/// Compare actual engine output without changing whichever unrelated goal
/// happens to be active in the mentor.
Future<Map<String, XiangjiDailyStep>> mentorStepChoices(String task) async {
  final engine = XiangjiGoalMentorEngine();
  final catalog = await XiangjiKnowledgeRepository().load();
  final first = engine.buildDraft(task, catalog).step;
  return {
    'first': first,
    'shrink': engine.shrinkStep(first),
    'alternative': engine.alternativeStep(
        XiangjiGoal.fromJoinedRow({'original_text': task}), first),
  };
}

class XiangjiStepChoicesPage extends StatefulWidget {
  const XiangjiStepChoicesPage(
      {super.key, required this.task, required this.preferred});
  final String task, preferred;
  @override
  State<XiangjiStepChoicesPage> createState() => _StepChoicesState();
}

class _StepChoicesState extends State<XiangjiStepChoicesPage> {
  late final task = TextEditingController(text: widget.task);
  late Future<Map<String, XiangjiDailyStep>>? entries =
      widget.task.trim().isEmpty ? null : mentorStepChoices(widget.task);
  @override
  void dispose() {
    task.dispose();
    super.dispose();
  }

  void refresh() {
    final value = task.text.trim();
    setState(() => entries = value.isEmpty ? null : mentorStepChoices(value));
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    const labels = {
      'first': '按原方向起步',
      'shrink': '降低启动难度',
      'alternative': '换个方法，先消除疑问'
    };
    final order = [
      widget.preferred,
      ...labels.keys.where((key) => key != widget.preferred)
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('向己 · 比较下一步')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: task,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: '这次要推进的事', border: OutlineInputBorder()),
            onChanged: (_) {
              if (entries != null) setState(() => entries = null);
            }),
        const SizedBox(height: 10),
        const Text('比较三种做法。选中的内容可以带回知行，导师里已有的目标和步骤会保留。'),
        if (entries == null)
          FilledButton(onPressed: refresh, child: const Text('比较下一步'))
        else
          FutureBuilder<Map<String, XiangjiDailyStep>>(
              future: entries,
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return TextButton(
                      onPressed: refresh, child: const Text('暂时无法读取导师资料，重试'));
                if (snapshot.connectionState != ConnectionState.done ||
                    !snapshot.hasData) return const LinearProgressIndicator();
                return Column(children: [
                  for (final key in order)
                    if (snapshot.data!.containsKey(key))
                      _card(labels[key]!, snapshot.data![key]!),
                ]);
              }),
      ])),
    );
  }

  Widget _card(String title, XiangjiDailyStep step) => Card(
      margin: const EdgeInsets.only(top: 14),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 6),
            Text(step.actionText,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(step.triggerContext),
            Text('最低标准　${step.minimumDone}'),
            Text('完成依据　${step.evidenceRule}'),
            Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                    onPressed: () => Navigator.pop(context, step),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('选这一步带回'))),
          ])));
}
