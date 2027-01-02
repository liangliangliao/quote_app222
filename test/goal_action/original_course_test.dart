import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/originals/course.dart';
import 'package:quote_app/goal_action/originals/contract.dart';
import 'package:quote_app/external_data/todo_goal_pages.dart';
import 'package:quote_app/external_data/todo_pages.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  setUp(() async {
    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  test('原生子页覆盖侧栏22到41及所有相关操作，包含特殊操作37.tree', () {
    final graph = jsonDecode(
            File('assets/goal_action/capability_graph.json').readAsStringSync())
        as Map;
    final modules = {for (int id = 22; id <= 41; id++) id};
    final keys = (graph['operations'] as Map)
        .keys
        .cast<String>()
        .where((k) => modules.contains(int.parse(k.split('.').first)))
        .toSet()
      ..add('37.tree');
    expect(coursePages.map((e) => e.id).toSet(), hasLength(coursePages.length));
    expect(coursePages.map((e) => e.module).toSet(), modules);
    expect(coursePages.expand((e) => e.keys).toSet(), keys);
    for (final module in modules) {
      expect(
          coursePages.where((e) => e.module == module && !e.full), isNotEmpty,
          reason: '$module');
    }
    for (final page in coursePages) {
      expect(page.keys, isNotEmpty, reason: page.id);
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
    final page = coursePages.singleWhere((e) => e.id == id);
    return page.open(
        host,
        WorkOrder(
            db: db,
            module: page.module,
            goal: '完成自考',
            action: '确认本期报名',
            first: '打开报名简章',
            standard: '取得毕业证',
            need: '本省本期开放报名',
            proof: '记录报名截止日期',
            linkId: 'exam-a1'));
  }

  testWidgets('问题树从空表创建第一个节点，原页修改后只带回选定节点，重进同一棵树', (tester) async {
    await mount(tester);
    final result = open('37.tree');
    await tester.pumpAndSettle();
    expect(find.byType(TodoGoalDetailPage), findsOneWidget);
    expect(find.byType(TodoGoalHomePage), findsNothing);
    expect(find.text('本省本期开放报名'), findsOneWidget);
    expect(await db.query('goal_profiles'), isEmpty);
    await tester.enterText(
        find.byKey(const ValueKey('prerequisite.where')), '省考试院官网');
    await tester.enterText(
        find.byKey(const ValueKey('prerequisite.next')), '核对报名简章的截止时间');
    await tester.tap(find.text('保存并查看问题树'));
    await tester.pumpAndSettle();
    expect(find.text('带回知行'), findsOneWidget);
    await tester.tap(find.text('带回知行'));
    await tester.pumpAndSettle();
    final returned = await result as OriginalResult;
    expect(returned.next, '核对报名简章的截止时间');
    expect(returned.recordId, 'zx_tree_exam-a1-check');
    expect(await db.query('goal_profiles'), hasLength(1));
    final next = open('37.tree');
    await tester.pumpAndSettle();
    expect(find.text('带回知行'), findsOneWidget);
    expect(find.text('保存并查看问题树'), findsNothing);
    Navigator.of(host).pop();
    await tester.pumpAndSettle();
    expect(await next, isNull);
    expect(await db.query('goal_problem_nodes'), hasLength(2));
  });

  testWidgets('To Do 查询框带入本次行动，取消不写入待办', (tester) async {
    await mount(tester);
    final result = open('37.search');
    await tester.pumpAndSettle();
    final page = tester.widget<TodoSearchPage>(find.byType(TodoSearchPage));
    expect(page.pickTitle, isTrue);
    expect(page.initialQuery, '确认本期报名');
    expect(find.byType(TextField), findsOneWidget);
    Navigator.of(host).pop();
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
}
