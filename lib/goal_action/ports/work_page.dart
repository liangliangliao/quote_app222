import 'package:flutter/material.dart';

import '../journey_store.dart';
import 'contract.dart';

/// One navigator result, even when an operation presents another native page.
/// Fields are local until submit and the original WebView sheet stays mounted.
class WorkPage extends StatefulWidget {
  const WorkPage(
      {super.key,
      required this.order,
      required this.task,
      required this.check,
      required this.record});
  final WorkOrder order;
  final WorkTask task;
  final Future<void> Function() check;
  final Future<Document> Function(WorkResult result) record;
  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  late final values = {for (final f in widget.task.fields) f.key: f.initial};
  final _form = GlobalKey<FormState>();
  bool pending = false;
  String? error;
  WorkResult? submitted;
  Future<void> _submit() async {
    if (pending || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      pending = true;
      error = null;
    });
    try {
      if (submitted == null) {
        await widget.check();
        if (!mounted) return;
        submitted = await widget.task
            .submit({for (final e in values.entries) e.key: e.value.trim()});
      }
      if (submitted == null) return;
      final result = await widget.record(submitted!);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      error = submitted != null
          ? '原功能已经处理，回传暂未保存。请在此重试回传。'
          : e is StateError &&
                  e.message.length < 170 &&
                  RegExp('[一-龥]').hasMatch(e.message)
              ? e.message
              : '未能取得结果。请检查填写内容、原记录和所需权限后重试。';
    } finally {
      if (mounted)
        setState(() {
          pending = false;
        });
    }
  }

  Widget _field(WorkField f) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));
    final decoration = InputDecoration(
        border: border,
        hintText: f.hint.isEmpty ? null : f.hint,
        hintMaxLines: 3,
        contentPadding: const EdgeInsets.all(14));
    String? validate(String? value) => f.required &&
            (value == null ||
                value.trim().isEmpty ||
                f.options.isNotEmpty && !f.options.containsKey(value))
        ? '请补充这一项'
        : null;
    return Padding(
        padding: const EdgeInsets.only(top: 18),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${f.label}${f.required ? '' : '（可选）'}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 7),
          if (f.options.isEmpty)
            TextFormField(
                initialValue: f.initial,
                decoration: decoration,
                minLines: f.lines.clamp(1, 8),
                maxLines: f.lines == 1 ? 1 : null,
                validator: validate,
                onChanged: (s) => values[f.key] = s)
          else
            FormField<String>(
                initialValue: f.initial,
                validator: validate,
                builder: (state) {
                  return InkWell(
                      onTap: () async {
                        final choice = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            builder: (c) =>
                                _Options(field: f, current: values[f.key]));
                        if (choice != null && state.mounted) {
                          values[f.key] = choice;
                          state.didChange(choice);
                        }
                      },
                      borderRadius: border.borderRadius,
                      child: InputDecorator(
                          decoration: decoration.copyWith(
                              errorText: state.errorText,
                              suffixIcon: const Icon(Icons.expand_more)),
                          child: Text(f.options[state.value] ?? '请选择',
                              style: TextStyle(
                                  color: f.options.containsKey(state.value)
                                      ? null
                                      : Theme.of(context).hintColor))));
                }),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order, t = widget.task, theme = Theme.of(context);
    final info = [
      if (o.stage.isNotEmpty) o.stage,
      if (o.object.isNotEmpty) o.object
    ].join(' · ');
    return PopScope<Document>(
        canPop: !pending,
        child: Scaffold(
            appBar: AppBar(title: const Text('知行 · 当前行动'), centerTitle: false),
            body: SafeArea(
                child: Column(children: [
              Expanded(
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                      child: Form(
                          key: _form,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(t.title,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                                const SizedBox(height: 15),
                                DecoratedBox(
                                    decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme.primaryContainer
                                            .withValues(alpha: .42),
                                        borderRadius:
                                            BorderRadius.circular(17)),
                                    child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(o.goal,
                                                  style: theme
                                                      .textTheme.labelLarge
                                                      ?.copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .primary)),
                                              if (info.isNotEmpty)
                                                Text(info,
                                                    style: theme
                                                        .textTheme.bodySmall),
                                              const SizedBox(height: 6),
                                              Text(o.action,
                                                  style: theme
                                                      .textTheme.titleMedium
                                                      ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700)),
                                              if (o.need.isNotEmpty)
                                                Text('待核实 · ${o.need}'),
                                              if (o.first.isNotEmpty &&
                                                  o.first != o.action)
                                                Text('第一步 · ${o.first}'),
                                              if (o.proof.isNotEmpty)
                                                Text('完成依据 · ${o.proof}'),
                                              if (o.sourceText.isNotEmpty) ...[
                                                const Divider(),
                                                Text('上一步交来',
                                                    style: theme
                                                        .textTheme.labelLarge),
                                                Text(o.sourceText)
                                              ],
                                            ]))),
                                const SizedBox(height: 16),
                                Text(t.description,
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(height: 1.55)),
                                IgnorePointer(
                                    ignoring: pending || submitted != null,
                                    child: Column(
                                        children:
                                            t.fields.map(_field).toList())),
                                const SizedBox(height: 20),
                                Text('确认带回后，结果会保存在本机的知行历程。需要你另行核对才能改变行动或验收成果。',
                                    style: theme.textTheme.bodySmall),
                              ])))),
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (error != null)
                          Text(error!,
                              style: TextStyle(color: theme.colorScheme.error)),
                        FilledButton(
                            onPressed: pending ? null : _submit,
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 50)),
                            child: pending
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Text(submitted == null ? t.button : '只重试回传'))
                      ]))
            ]))));
  }
}

class _Options extends StatefulWidget {
  const _Options({required this.field, this.current});
  final WorkField field;
  final String? current;
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  String filter = '';
  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    final rows = f.options.entries
        .where((e) => e.value.toLowerCase().contains(filter))
        .toList();
    return Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: FractionallySizedBox(
            heightFactor: .84,
            child: Column(children: [
              ListTile(
                  title: Text(f.label),
                  trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context))),
              if (f.options.length > 7)
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search), hintText: '搜索选项'),
                        onChanged: (s) =>
                            setState(() => filter = s.trim().toLowerCase()))),
              if (!f.required)
                ListTile(
                    title: const Text('暂不选择'),
                    onTap: () => Navigator.pop(context, '')),
              Expanded(
                  child: rows.isEmpty
                      ? const Center(child: Text('未找到相关内容'))
                      : ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) => ListTile(
                              title: Text(rows[i].value),
                              selected: widget.current == rows[i].key,
                              trailing: widget.current == rows[i].key
                                  ? const Icon(Icons.check_circle)
                                  : null,
                              onTap: () =>
                                  Navigator.pop(context, rows[i].key))))
            ])));
  }
}
