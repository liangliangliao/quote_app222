import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/originals/contract.dart';
import 'package:quote_app/goal_action/originals/drawer.dart';
import 'package:quote_app/woop_action_engine/woop_action_extra_pages.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  setUp(() async {
    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  test('侧栏 1 至 21 全覆盖，应用已有操作都能定位到原功能', () {
    final graph = jsonDecode(
            File('assets/goal_action/capability_graph.json').readAsStringSync())
        as Map;
    final keys = (graph['operations'] as Map)
        .keys
        .cast<String>()
        .where((k) => int.parse(k.split('.').first) <= 21);
    expect(
        drawerPages.map((p) => p.keys).expand((s) => s).toSet(), keys.toSet());
    expect(drawerPages.map((p) => p.id).toSet(), hasLength(drawerPages.length));
    expect(drawerPages.map((p) => p.module).toSet(),
        {for (var i = 1; i <= 21; i++) i});
    for (final page in drawerPages) {
      expect(page.full, isFalse, reason: page.id);
      expect(page.hint, isNotEmpty, reason: page.id);
      expect(page.keys.every((k) => k.startsWith('${page.module}.')), isTrue,
          reason: page.id);
    }
  });
  late BuildContext host;
  Future<void> mount(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 980));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      host = c;
      return const Scaffold();
    })));
  }

  Future<dynamic> open(String id) {
    final page = drawerPages.singleWhere((p) => p.id == id);
    return page.open(
        host,
        WorkOrder(
            db: db,
            module: page.module,
            goal: '备考',
            action: '做一套题',
            first: '做第一道题',
            standard: '正确率超过八成',
            need: '害怕做错'));
  }

  testWidgets('WOOP 直达手动向导，把目标、验收标准、障碍和第一步带入，取消不保存', (tester) async {
    await mount(tester);
    final pending = open('8.wizard');
    await tester.pumpAndSettle();
    final page = tester.widget<WoopActionManualWizardPage>(
        find.byType(WoopActionManualWizardPage));
    expect(page.initialWish, '备考');
    expect(page.initialOutcome, '正确率超过八成');
    expect(page.initialObstacle, '害怕做错');
    expect(page.initialAction, '做第一道题');
    expect(find.text('备考'), findsOneWidget);
    Navigator.of(host).pop();
    await tester.pumpAndSettle();
    expect(await pending, isNull);
  });
  testWidgets('动机页支持带回最小行动，进入其他功能时不沿用旧结果', (tester) async {
    await mount(tester);
    final pending = open('1.reason');
    await tester.pumpAndSettle();
    expect(find.text('备考'), findsOneWidget);
    final button = find.text('带回这项最小行动');
    await tester.scrollUntilVisible(button, 180,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
        await pending, isA<String>().having((s) => s.isNotEmpty, '最小行动', true));
    final cancel = open('1.needs');
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    Navigator.of(host).pop();
    await tester.pumpAndSettle();
    expect(await cancel, isNull);
  });
  testWidgets('思想分类只查询已有名言；切换类别和取消均不改动名言记录', (tester) async {
    await db.execute(
        'CREATE TABLE quotes(id INTEGER PRIMARY KEY,author_name TEXT,content TEXT,theme TEXT,source_from TEXT)');
    for (final row in [
      ['孔子', '测试材料甲'],
      ['萨特', '测试材料乙'],
      ['沙哈尔', '测试材料丙']
    ]) {
      await db
          .insert('quotes', {'author_name': row.first, 'content': row.last});
    }
    await mount(tester);
    for (final module in [19, 20, 21]) {
      final pending = open('$module.quotes');
      await tester.pumpAndSettle();
      final expected = ['测试材料甲', '测试材料乙', '测试材料丙'][module - 19];
      expect(find.text(expected), findsOneWidget);
      expect(find.text('带回这条参考'), findsOneWidget);
      if (module == 20) {
        Navigator.of(host).pop();
        await tester.pumpAndSettle();
        expect(await pending, isNull);
      } else {
        await tester.tap(find.text('带回这条参考'));
        await tester.pumpAndSettle();
        final result = (await pending) as OriginalResult;
        expect(result.recordId, '${module - 18}');
        expect(result.text, contains(expected));
      }
    }
    expect(await db.query('quotes'), hasLength(3));
  });
}
