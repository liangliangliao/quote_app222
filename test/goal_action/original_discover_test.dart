import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/originals/contract.dart';
import 'package:quote_app/goal_action/originals/discover.dart';
import 'package:quote_app/meditation_module/meditation_home_page.dart';
import 'package:quote_app/pages/discover_page.dart';
import 'package:quote_app/zhaojian/src/ui/nav.dart';
import 'package:sqflite_common/sqlite_api.dart';

class _NoDatabase extends Fake implements Database {}

void main() {
  test(
      'Every discovery module has real operations with a unique key and use case',
      () {
    final ids = <String>{};
    for (final page in discoverPages) {
      expect(ids.add(page.id), isTrue, reason: page.id);
      expect(page.hint.trim(), isNotEmpty, reason: page.id);
      expect(page.keys, isNotEmpty, reason: page.id);
      for (final key in page.keys) {
        expect(key.startsWith('${page.module}.'), isTrue, reason: page.id);
      }
    }
    for (var module = 42; module <= 63; module++) {
      final matching = discoverPages.where((page) => page.module == module);
      expect(matching.where((page) => !page.full), isNotEmpty,
          reason: '$module');
      expect(matching.length, greaterThanOrEqualTo(2), reason: '$module');
    }
  });

  test('Every registered Zhaojian destination is available in the goal system',
      () {
    for (final dest in ZDest.values.where(ZNav.isReady)) {
      final label = ZNav.info[dest]!.title;
      expect(
          discoverPages.any((page) => page.module == 53 && page.label == label),
          isTrue,
          reason: label);
    }
  });

  Future<void> launch(WidgetTester tester, String id) async {
    final entry = discoverPages.singleWhere((p) => p.id == id);
    final order = WorkOrder(
        db: _NoDatabase(),
        module: entry.module,
        goal: '通过自考',
        action: '阅读大纲第 3 页');
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () {
                      entry.open(context, order);
                    },
                    child: const Text('打开'))))));
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(OriginalScope), findsOneWidget);
  }

  testWidgets('Focus opens the real editable task, without starting a session',
      (tester) async {
    await launch(tester, '58.focus');
    expect(find.byType(VisionFocusPreparePage), findsOneWidget);
    expect(find.byType(VisionFocusSessionPage), findsNothing);
    expect(find.text('当前愿景：通过自考'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '阅读大纲第 3 页');
    await tester.enterText(find.byType(TextField), '读完目录');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('打开'), findsOneWidget);
  });

  testWidgets(
      'Sleep opens the playable practice list instead of the placeholder',
      (tester) async {
    await launch(tester, '59.sleep');
    expect(find.byType(MeditationSleepPage), findsOneWidget);
    expect(find.text('睡眠模块即将上线'), findsNothing);
  });
}
