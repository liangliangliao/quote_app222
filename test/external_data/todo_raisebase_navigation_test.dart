import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/external_data/todo_failure_growth_models.dart';
import 'package:quote_app/external_data/todo_goal_dao.dart';
import 'package:quote_app/external_data/todo_goal_models.dart';
import 'package:quote_app/external_data/todo_goal_pages.dart';
import 'package:quote_app/external_data/todo_models.dart';
import 'package:quote_app/external_data/todo_raisebase_models.dart';
import 'package:quote_app/external_data/todo_raisebase_page.dart';
import 'package:sqflite/sqflite.dart';

class _EmptyGoalDao extends TodoGoalDao {
  @override
  Future<void> ensureTables([Database? database]) async {}

  @override
  Future<List<TodoGoalProfile>> listGoals({int limit = 100}) async => [];

  @override
  Future<List<TodoTaskRecord>> listCandidateTasks({int limit = 80}) async => [];

  @override
  Future<List<TodoGoalActionStep>> listTodaySteps(
      {bool includeCompleted = true}) async => [];

  @override
  Future<List<TodoGoalReflection>> listReflections({int limit = 80}) async => [];

  @override
  Future<List<TodoFailureGrowthLoop>> listFailureGrowthLoops(
      {int limit = 30}) async => [];

  @override
  Future<List<TodoRaiseBaseBeliefMap>> listRaiseBaseBeliefMaps(
      {int limit = 20}) async => [];

  @override
  Future<List<TodoRaiseBaseCheckIn>> listRaiseBaseCheckIns(
      {int limit = 30}) async => [];
}

void main() {
  testWidgets('all goal tabs render and RaiseBase opens from the real home page',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: TodoGoalHomePage(goalDao: _EmptyGoalDao()),
    ));
    await tester.pumpAndSettle();

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final tabView = tester.widget<TabBarView>(find.byType(TabBarView));
    expect(tabBar.tabs, hasLength(10));
    expect(tabView.children, hasLength(10));
    expect(tabBar.controller!.length, 10);
    expect(tabBar.tabs.map((tab) => (tab as Tab).text), [
      '今日攀登', '我的山峰', '山路行动', '过程复盘', '失败成长',
      'AI教练', '意义罗盘', '价值校准', '足下努力', '向上基线',
    ]);

    final raiseBaseTab = find.text('向上基线');
    await tester.ensureVisible(raiseBaseTab);
    await tester.tap(raiseBaseTab);
    await tester.pumpAndSettle();
    expect(find.byType(TodoRaiseBasePage), findsOneWidget);
    expect(find.text('RaiseBase · 向上基线'), findsOneWidget);
    expect(find.text('今日现实乐观闭环'), findsOneWidget);

    await tester.tap(find.text('开始最小行动'));
    await tester.pumpAndSettle();
    expect(tabBar.controller!.index, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
