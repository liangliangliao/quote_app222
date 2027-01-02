import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ports/contract.dart';

export '../ports/contract.dart' show WorkOrder;

typedef OriginalOpen = Future<dynamic> Function(
    BuildContext context, WorkOrder order);

/// Only compiled routes can be called by the bundled goal UI. An ID is not
/// a class name, URI or SQL expression supplied by the model.
class OriginalAction {
  const OriginalAction(this.id, this.label, this.open,
      {this.keys = const [],
      this.hint = '',
      this.usesGoal = false,
      this.full = false});
  final String id, label, hint;
  final OriginalOpen open;
  final List<String> keys;
  final bool usesGoal, full;
  int get module => int.parse(id.split('.').first);

  Map<String, dynamic> get entry => {
        'id': id,
        'label': label,
        'module': module,
        'keys': keys,
        'hint': hint,
        'usesGoal': usesGoal,
        'full': full
      };
}

/// A prerequisite (unlock, initial picker) was cancelled before entering the page.
enum OriginalGate { cancelled }

/// Optional direct return from an existing feature. It is always previewed.
class OriginalResult {
  const OriginalResult(
      {required this.text, this.next = '', this.recordId = ''});
  final String text, next, recordId;
}

Future<dynamic> pushOriginal(BuildContext c, WorkOrder o, Widget child) =>
    Navigator.of(c).push<dynamic>(MaterialPageRoute<dynamic>(
        settings: RouteSettings(name: 'zhixing/original/${o.module}'),
        builder: (_) => OriginalScope(order: o, child: child)));

/// Keep the feature's own Navigator, back gesture, keyboard, and save logic.
/// No second MaterialApp or interception of a pop from an editor.
class OriginalScope extends InheritedWidget {
  OriginalScope({super.key, required this.order, required Widget child})
      : super(child: _PageFrame(order: order, child: child));
  final WorkOrder order;
  static WorkOrder? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OriginalScope>()?.order;
  @override
  bool updateShouldNotify(OriginalScope oldWidget) => order != oldWidget.order;
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.order, required this.child});
  final WorkOrder order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = order.action.trim().isNotEmpty ? order.action : order.goal;
    if (body.isEmpty) return child;
    return Material(
        color: const Color(0xff123f40),
        child: SafeArea(
            bottom: false,
            child: Column(children: [
              InkWell(
                  key: const ValueKey('zhixing.action_context'),
                  onTap: () => showActionContext(context, order),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Row(children: [
                        const Icon(Icons.track_changes_rounded,
                            color: Color(0xff91e8cb), size: 20),
                        const SizedBox(width: 7),
                        const Text('知行',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(body,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13))),
                        const SizedBox(width: 5),
                        const Text('查看资料',
                            style: TextStyle(
                                color: Color(0xffbdf1df), fontSize: 12)),
                        const Icon(Icons.expand_more,
                            color: Colors.white, size: 18),
                      ]))),
              Expanded(
                  child: Material(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: order.collectExcerpt == null
                          ? child
                          : _ExcerptSelection(order: order, child: child)))
            ])));
  }
}

/// Extend the normal selection menu without reading the system clipboard.
/// Keep the editor open. The user can discard the excerpts on return.
class _ExcerptSelection extends StatefulWidget {
  const _ExcerptSelection({required this.order, required this.child});
  final WorkOrder order;
  final Widget child;
  @override
  State<_ExcerptSelection> createState() => _ExcerptSelectionState();
}

class _ExcerptSelectionState extends State<_ExcerptSelection> {
  String selection = '';
  @override
  Widget build(BuildContext context) => SelectionArea(
        onSelectionChanged: (content) {
          selection = content?.plainText.trim() ?? '';
        },
        contextMenuBuilder: (menu, region) =>
            AdaptiveTextSelectionToolbar.buttonItems(
                anchors: region.contextMenuAnchors,
                buttonItems: [
              ContextMenuButtonItem(
                  label: '摘录到知行',
                  onPressed: () {
                    if (selection.isNotEmpty) {
                      widget.order.collectExcerpt?.call(selection);
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                          const SnackBar(
                              content: Text('已暂存，返回知行时可选取或丢弃。'),
                              duration: Duration(seconds: 2)));
                    }
                    region.hideToolbar();
                  }),
              ...region.contextMenuButtonItems,
            ]),
        child: widget.child,
      );
}

Future<void> showActionContext(BuildContext context, WorkOrder order) async {
  final rows = {
    '目标': order.goal,
    '阶段': order.stage,
    '行动': order.action,
    '第一步': order.first,
    '必要条件': order.need,
    '完成依据': order.proof,
    '目标标准': order.standard,
    '上一步带回': order.sourceText,
    '这次观察': order.fact,
    '安排': [order.date, order.time].where((s) => s.isNotEmpty).join(' '),
  }..removeWhere((k, v) => v.trim().isEmpty);
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
          child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheet).height * .74),
              child: ListView(
                  padding: const EdgeInsets.all(18),
                  shrinkWrap: true,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('这次要解决的事',
                              style: Theme.of(sheet).textTheme.titleMedium)),
                      IconButton(
                          tooltip: '返回原功能',
                          onPressed: () => Navigator.of(sheet).pop(),
                          icon: const Icon(Icons.close))
                    ]),
                    const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('点选资料可复制。完成操作后返回知行，选择带回的结果。')),
                    if (order.collectExcerpt != null)
                      const Text(
                          '长按页面上的可选文字，选择“摘录到知行”。本次最多暂存 5 段，每段最多 600 字。返回时再选要保留的内容。'),
                    for (final r in rows.entries)
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(r.value),
                          subtitle: Text(r.key),
                          trailing: const Icon(Icons.copy_outlined, size: 19),
                          onTap: () async {
                            await Clipboard.setData(
                                ClipboardData(text: r.value));
                            if (sheet.mounted) Navigator.of(sheet).pop();
                          })
                  ]))));
}
