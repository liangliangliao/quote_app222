import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/ports/growth.dart';
import 'package:quote_app/goal_action/ports/contract.dart';
import 'package:quote_app/goal_setting_module/goal_setting_models.dart'
    show GoalSettingAction;
import 'package:quote_app/happiness_module/happiness_models.dart'
    show HappinessAction;
import 'package:quote_app/stress_module/stress_models.dart' show StressAction;
import 'package:quote_app/positive_psych_module/positive_psych_models.dart'
    show PositivePsychAction;
import 'package:quote_app/yangming_module/yangming_models.dart'
    show YangmingAction;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  setUp(() async {
    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    await db.execute(
        'CREATE TABLE notify_config (key TEXT PRIMARY KEY, value TEXT)');
  });
  tearDown(() => db.close());

  Future<WorkTask> task(int id,
      {String? op,
      WorkResult? previous,
      WorkResult? source,
      BuildContext? context}) async {
    final result = await growthTask(WorkOrder(
        context: context,
        db: db,
        module: id,
        linkId: 'goal-1-act-4-${id}',
        goal: '准备考试',
        action: '复习测试设计',
        first: '打开习题册',
        fact: '答对两道题',
        standard: '通过考试',
        stage: '复习',
        proof: '完成错题集',
        need: '希望核实考试时间',
        operation: op ?? '$id.work',
        previous: previous,
        sourceModule: source == null ? 0 : 16,
        sourceId: source?.recordId ?? ''));
    expect(result, isNotNull, reason: '未匹配 $id');
    return result!;
  }

  Map<String, String> inputs(WorkTask t) => {
        for (final f in t.fields)
          f.key: f.initial.isNotEmpty
              ? f.initial
              : f.options.keys.firstOrNull ?? (f.required ? '练习一道题目' : '')
      };

  test('30 个主能力均可打开，默认本地计算，AI 需明确同意', () async {
    final ids = [
      for (int id = 1; id <= 18; id++)
        if (id != 8 && id != 9) id,
      for (int id = 23; id <= 36; id++) id
    ];
    expect(ids, hasLength(30));
    for (final id in ids) {
      final t = await task(id);
      expect(t.fields.map((e) => e.key).toSet(), hasLength(t.fields.length),
          reason: '$id');
      expect(t.fields, isNotEmpty, reason: '$id');
      if (id == 24) {
        await expectLater(
            t.submit({...inputs(t), 'consent': ''}), throwsStateError);
        continue;
      }
      final value = await t.submit(inputs(t));
      expect(value?.text, isNotEmpty, reason: '$id');
      expect(jsonDecode(jsonEncode(value!.toJson())), contains('kind'));
    }
    expect(await db.query('notify_config'), isEmpty);
  });
  test('语义精判区分排序、事实和标题，均可本地预检', () async {
    for (final k in [1, 2, 3]) {
      final t = await task(23, op: '23.$k');
      final result = await t
          .submit({...inputs(t), 'a': '报考要求', 'b': '本地培训机构\n\n报考要求详见官网'});
      expect(result!.text, contains('本机预检'));
      if (k == 1) expect(result.data['count'], 2);
    }
  });
  test('16 到 17 使用同一失调事件，重试不重复写入', () async {
    final start = await task(16);
    final args = {...inputs(start), 'cause': 'adjust', 'save': 'yes'};
    final event = (await start.submit(args))!;
    expect(event.recordId, isNotEmpty);
    expect((await (await task(16, previous: event)).submit(args))!.recordId,
        event.recordId);
    final end = await task(17, source: event);
    final result = await end.submit({...inputs(end), 'save': 'yes'});
    expect(result!.data['sessionId'], event.recordId);
    expect(await db.query('cc_sessions'), hasLength(1));
  });
  test('课程练习按原模型存储，同步更新状态，重复核对不新增', () async {
    for (final id in [27, 28, 29, 30, 31]) {
      final t = await task(id);
      final vals = {...inputs(t), 'save': 'yes'};
      final saved = (await t.submit(vals))!;
      expect(saved.recordId, isNotEmpty);
      final rows = await db.query('notify_config');
      final entry = rows.singleWhere(
          (item) => (item['value'] as String).contains(saved.recordId));
      final stored = jsonDecode(entry['value'] as String) as List;
      final row = stored.single as Map<String, dynamic>;
      final status = switch (id) {
        27 => GoalSettingAction.fromJson(row).status,
        28 => HappinessAction.fromJson(row).status,
        29 => StressAction.fromJson(row).status,
        30 => PositivePsychAction.fromJson(row).status,
        _ => YangmingAction.fromJson(row).status,
      };
      expect(status, 'todo');
      expect((await t.submit(vals))!.recordId, saved.recordId);
      row['status'] = 'done';
      row[id == 31 ? 'fact' : 'factLog'] = '来自课程的实际记录';
      await db.update('notify_config', {'value': jsonEncode(stored)},
          where: 'key=?', whereArgs: [entry['key']]);
      final verify = await task(id, previous: saved);
      final summary = await verify.submit({'pick': 'status'});
      expect(summary!.text, isNot(contains('来自课程')));
      expect(summary.data['status'], 'done');
      final fact = await verify.submit({'pick': 'fact'});
      expect(fact!.text, '来自课程的实际记录');
      expect(fact.kind, 'fact');
    }
  });
  for (final id in [4, 5, 6, 7, 10, 11, 12, 14, 15, 18, 25, 32, 33, 36]) {
    test('入口 $id 明确保存到原模块', () async {
      final t = await task(id);
      final r = await t.submit({...inputs(t), 'save': 'yes'});
      if (id != 4)
        expect(r!.recordId, isNotEmpty);
      else
        expect(r!.data['saved'], true);
    });
  }
  test('13.5 在本地创建试验与待办，重复提交返回同一任务', () async {
    final t = await task(13, op: '13.5');
    final r = (await t.submit(inputs(t)))!;
    expect(r.recordId, isNotEmpty);
    expect((await t.submit(inputs(t)))!.recordId, r.recordId);
  });
  testWidgets('29.6 仅回传自选的节奏', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (ctx) {
      context = ctx;
      return const Scaffold();
    })));
    await db.execute(
        'CREATE TABLE emotions(inserted_at TEXT,emoji_name TEXT,emoji_char TEXT)');
    await db.insert('emotions', {
      'inserted_at':
          DateTime.now().subtract(const Duration(minutes: 1)).toString(),
      'emoji_name': '只在设备显示的心情',
      'emoji_char': '!'
    });
    final t = await task(29, op: '29.6', context: context);
    final completed = t.submit({'days': '7'});
    await tester.pumpAndSettle();
    expect(find.textContaining('只在设备显示的心情'), findsOneWidget);
    await tester.tap(find.text('降低负荷'));
    await tester.pumpAndSettle();
    final r = await completed;
    expect(r!.text, contains('降低负荷'));
    expect(jsonEncode(r.toJson()), isNot(contains('只在设备显示的心情')));
  });
}
