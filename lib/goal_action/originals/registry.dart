import 'package:flutter/material.dart';
import '../journey_store.dart';
import '../ports/contract.dart' show WorkResult;
import '../ports/exchange.dart';
import '../ports/conditions.dart';
import 'changes.dart';
import 'contract.dart';
import 'drawer.dart';
import 'course.dart';
import 'discover.dart';

final originalPages = List<OriginalAction>.unmodifiable(
    [...drawerPages, ...coursePages, ...discoverPages]);
final originalIndex = Map<String, OriginalAction>.unmodifiable(
    {for (final p in originalPages) p.id: p});
final originalEntries =
    originalPages.map((p) => p.entry).toList(growable: false);

Future<Document?> openOriginal(BuildContext context, Exchange exchange,
    Document message, bool Function() current) async {
  final page = originalIndex[message['page']];
  if (page == null) throw StateError('没有找到对应的原功能，请刷新后重试。');
  if (!current()) return null;
  if (message['standalone'] == true) {
    if (message['source'] != null || message['goal'] != null)
      throw StateError('独立打开时不能传入其他目标的资料。');
    await page.open(
        context,
        WorkOrder(
            db: exchange.db,
            context: context,
            module: page.module,
            goal: '',
            action: ''));
    return null;
  }
  final query = <String, dynamic>{
    for (final key in ['goal', 'rev', 'objectId', 'action', 'name', 'source'])
      key: message[key],
    'module': page.module,
  };
  final excerpts = <String>{};
  final order = await exchange.prepare(query,
      context: context,
      original: true,
      collectExcerpt: const {
        24,
        37,
        38,
        43,
        44,
        50,
        55,
        56,
        57,
        59,
        60,
        61,
        62,
        63
      }.contains(page.module)
          ? null
          : (value) {
              final excerpt =
                  String.fromCharCodes(value.trim().runes.take(600));
              if (excerpt.isNotEmpty) {
                if (excerpts.length >= 5) excerpts.remove(excerpts.first);
                excerpts.add(excerpt);
              }
            });
  final tree = page.id == '37.tree';
  // Tree records must come from the currently linked tree, never from a
  // concurrent sync or a neighbouring goal edited during this visit.
  final before = page.module == 37
      ? null
      : await OriginalChanges.capture(exchange.db, page.module);
  if (!context.mounted || !current()) return null;
  final returned = await page.open(context, order);
  if (returned == OriginalGate.cancelled) return null;
  // These three tools explicitly pop an answer. Do not accept filenames,
  // tokens or arbitrary strings returned by unrelated native routes.
  final raw = returned is String && const {1, 2, 3}.contains(page.module)
      ? OriginalResult(text: returned, next: page.module == 1 ? returned : '')
      : returned;
  if (!context.mounted || !current()) return null;
  await exchange.check(query, order);
  final changes = before == null
      ? const <OriginalResult>[]
      : (await OriginalChanges.capture(exchange.db, page.module)).since(before);
  final selected = tree && raw is OriginalResult
      ? await originalCondition(order, raw.recordId)
      : null;
  final options = [
    if (selected != null)
      OriginalResult(
          text: selected.text, next: selected.next, recordId: selected.recordId)
    else if (raw is OriginalResult && raw.text.trim().isNotEmpty)
      raw,
    for (final excerpt in excerpts.toList().reversed)
      OriginalResult(text: excerpt),
    for (final row in changes)
      if (raw is! OriginalResult || raw.recordId != row.recordId) row,
  ];
  if (!context.mounted || !current()) return null;
  final value = await showModalBottomSheet<WorkResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => _ReturnSheet(
          page: page,
          order: order,
          options: options,
          direct: raw is OriginalResult && raw.text.trim().isNotEmpty));
  if (value == null || !current()) return null;
  await exchange.check(query, order);
  if (selected != null &&
      value.recordId == selected.recordId &&
      value.text == selected.text) {
    final latest = await originalCondition(order, selected.recordId);
    if (latest == null ||
        latest.data['updatedAt'] != selected.data['updatedAt'] ||
        latest.text != selected.text ||
        latest.next != selected.next) {
      throw StateError('这个前提已修改，请重新选择最新节点。');
    }
    final linked = await exchange.prepare(query);
    await exchange.check(query, order);
    return exchange.record(
        query,
        linked,
        page.label,
        WorkResult(
          text: value.text,
          next: value.next,
          recordId: selected.recordId,
          kind: 'condition',
          data: {...selected.data, ...value.data},
        ));
  }
  return exchange.record(query, order, page.label, value);
}

class _ReturnSheet extends StatefulWidget {
  const _ReturnSheet(
      {required this.page,
      required this.order,
      required this.options,
      required this.direct});
  final bool direct;
  final OriginalAction page;
  final WorkOrder order;
  final List<OriginalResult> options;
  @override
  State<_ReturnSheet> createState() => _ReturnState();
}

class _ReturnState extends State<_ReturnSheet> {
  final text = TextEditingController(), next = TextEditingController();
  OriginalResult? selection;
  bool editing = false;
  @override
  void initState() {
    super.initState();
    if (widget.direct) {
      selection = widget.options.first;
      text.text = selection!.text;
      next.text = selection!.next;
      editing = true;
    }
  }

  @override
  void dispose() {
    text.dispose();
    next.dispose();
    super.dispose();
  }

  void choose(OriginalResult? row) {
    setState(() {
      selection = row;
      text.text = row?.text ?? '';
      next.text = row?.next ?? '';
      editing = true;
    });
  }

  void save() {
    final summary = text.text.trim(), action = next.text.trim();
    if (summary.isEmpty && action.isEmpty) return;
    Navigator.of(context).pop(WorkResult(
      text: summary.isEmpty ? action : summary,
      next: action,
      recordId: selection?.recordId ?? '',
      kind: action.isEmpty ? 'insight' : 'plan',
      data: {
        'original': widget.page.id,
        'selected': selection != null,
        if (selection != null)
          'edited': summary != selection!.text || action != selection!.next
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final opts = widget.options;
    final button = TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('仅返回知行'));
    return SafeArea(
        child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.page.label,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                          '带回到「${widget.order.action.isEmpty ? widget.order.goal : widget.order.action}」？'),
                      const SizedBox(height: 12),
                      if (!editing) ...[
                        if (opts.isNotEmpty) ...[
                          const Text('请选择要带回的摘录或本机记录。请核实这些变化是否与当前行动有关。'),
                          for (final row in opts)
                            ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(row.text,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis),
                                subtitle: row.next.isEmpty
                                    ? null
                                    : Text(row.next,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => choose(row)),
                        ] else
                          const Text('没有检测到可直接带回的记录。原功能里的保存不受影响。'),
                        const SizedBox(height: 10),
                        OutlinedButton(
                            onPressed: () => choose(null),
                            child: const Text('自己记一句或提出下一步')),
                        button,
                      ] else ...[
                        TextField(
                            controller: text,
                            minLines: 2,
                            maxLines: 5,
                            maxLength: 600,
                            decoration:
                                const InputDecoration(labelText: '要带回的内容'),
                            onChanged: (_) => setState(() {})),
                        TextField(
                            controller: next,
                            minLines: 1,
                            maxLines: 3,
                            maxLength: 240,
                            decoration: const InputDecoration(
                                labelText: '可选的下一步（确认后才会改计划）'),
                            onChanged: (_) => setState(() {})),
                        const Text('只带回以上文字，不会自动标记完成，也不会改动原记录。'),
                        const SizedBox(height: 10),
                        FilledButton(
                            onPressed: text.text.trim().isEmpty &&
                                    next.text.trim().isEmpty
                                ? null
                                : save,
                            child: const Text('确认带回当前行动')),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                  onPressed: () =>
                                      setState(() => editing = false),
                                  child: const Text('重新选择')),
                              button
                            ]),
                      ]
                    ]))));
  }
}
