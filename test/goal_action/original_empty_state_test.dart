import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/data/db.dart';
import 'package:quote_app/goal_action/originals/registry.dart';
import 'package:quote_app/goal_action/originals/contract.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// No previous setup through the drawer is necessary. Use the real host schema.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory folder;
  late Database db;
  setUpAll(() async {
    folder = await Directory.systemTemp.createTemp('original-pages-');
    databaseFactory = databaseFactoryFfiNoIsolate;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => folder.path);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('native.scheduler'), (_) async => null);
    db = await AppDatabase.instance();
  });
  tearDownAll(() async {
    await db.close();
    await folder.delete(recursive: true);
  });

  for (final id in [
    '12.reasons',
    '12.focus',
    '26.stats',
    '32.quick',
    '41.topics',
    '42.revise',
    '42.verify',
    '44.write',
    '44.books',
    '57.assess',
    '57.history',
    '48.replace'
  ]) {
    testWidgets('First visit from one study goal: $id', (tester) async {
      await binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => binding.setSurfaceSize(null));
      late BuildContext host;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
        host = c;
        return const Scaffold();
      })));
      final page = originalIndex[id]!;
      page.open(
          host,
          WorkOrder(
              module: page.module,
              linkId: 'test-link',
              db: db,
              goal: '会计自考',
              action: '核对报名条件',
              first: '查看考试简章',
              standard: '领取毕业证'));
      for (final ms in [1, 250, 260, 400, 50]) {
        await tester.pump(Duration(milliseconds: ms));
      }
      if (id == '32.quick') {
        for (int i = 0;
            i < 35 &&
                find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
            i++) {
          await tester.runAsync(() async =>
              Future<void>.delayed(const Duration(milliseconds: 80)));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();
        expect(
            await db.query('fp_task',
                where: 'task_id=?', whereArgs: ['TASK_QUICK_3P']),
            isNotEmpty);
        expect(find.textContaining('练习不存在'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(OriginalScope), findsOneWidget);
      if (id == '12.focus') expect(find.text('价值连接'), findsWidgets);
      if (id == '44.write') expect(find.text('新增日记本'), findsOneWidget);
      if (id.startsWith('57.'))
        expect(find.textContaining('选择量表模板'), findsOneWidget);
      if (id.startsWith('42.'))
        expect(find.textContaining('先记录一次经历'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
    });
  }
  testWidgets('A cancelled diary PIN cannot open a notebook or a return editor',
      (tester) async {
    await AppDatabase.ensureDiaryColumns();
    final key = await db.insert('configs', {'diary_pin': '1573'});
    addTearDown(() => db.delete('configs', where: 'id=?', whereArgs: [key]));
    late BuildContext host;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      host = c;
      return const Scaffold();
    })));
    final result = originalIndex['44.write']!.open(
        host, WorkOrder(module: 44, db: db, goal: '测试目标', action: '测试行动'));
    await tester.pumpAndSettle();
    expect(find.text('输入日记 PIN'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(await result, OriginalGate.cancelled);
    expect(find.byType(OriginalScope), findsNothing);
  });
}
