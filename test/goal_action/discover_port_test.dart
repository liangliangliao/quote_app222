import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/beautiful_enemy/beautiful_enemy.dart';
import 'package:quote_app/failure_module/tal/tal_ledger.dart';
import 'package:quote_app/failure_module/fp_dao.dart';
import 'package:quote_app/goal_action/ports/contract.dart';
import 'package:quote_app/kindling/src/data/kindling_dao.dart';
import 'package:quote_app/goal_action/ports/discover.dart';
import 'package:quote_app/zhaojian/src/data/zhaojian_dao.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
  });
  tearDown(() => db.close());
  Future<WorkTask> open(int id,
          {String operation = '',
          WorkResult? previous,
          BuildContext? context}) async =>
      (await discoverTask(WorkOrder(
        db: db,
        context: context,
        module: id,
        goal: '通过自考',
        action: '打开考试大纲',
        first: '查找大纲网址',
        standard: '拿到成绩',
        need: '报名条件不足',
        proof: '记录报名时间',
        linkId: 'case-$id',
        operation: operation,
        previous: previous,
      )))!;

  test('20 个能力打开时不扫描私密记录、不建立业务表、不发起网络或写入', () async {
    final titles = <String>{};
    for (int id = 42; id <= 63; id++) {
      if (id == 49 || id == 51) continue;
      final task = await open(id);
      titles.add(task.title);
      expect(task.fields.map((e) => e.key).toSet().length, task.fields.length);
      for (final f in task.fields) {
        if (f.options.isNotEmpty && f.initial.isNotEmpty)
          expect(f.options, contains(f.initial));
      }
    }
    expect(titles, hasLength(20));
    expect(
        await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"),
        isEmpty);
  });

  test('复盘落到同一张 Tal 卡，原模块修订后只带回该记录', () async {
    final task = await open(42);
    final result = (await task.submit({
      'plan': '打开考试大纲',
      'actual': '未找到附件',
      'lesson': '先看目录',
      'choice': 'adjust',
    }))!;
    final ledger = TalLessonLedger(dao: FpDao(openDatabase: () async => db));
    final card = await ledger.get(result.recordId);
    expect(card!.lesson, '先看目录');
    await ledger.reviseLesson(result.recordId, '需先核对大纲版本');
    final updated = await (await open(42, previous: result)).submit({});
    expect(updated!.text, contains('先核对大纲版本'));
    expect(await db.query('fp_learning_card'), hasLength(1));
  });

  test('心情仅存入原模块，知行只得到本人选择的节奏', () async {
    await db.execute(
        'CREATE TABLE emotions(id INTEGER PRIMARY KEY,emotion_uid TEXT,emoji_char TEXT,emoji_name TEXT,emoji_tags TEXT,behavior TEXT,trigger_event TEXT,thought TEXT,type TEXT,inserted_at TEXT)');
    final result = (await (await open(43))
        .submit({'behavior': '私人经历', 'emoji': '0', 'pace': 'rest'}))!;
    final row = (await db.query('emotions')).single;
    expect(row['behavior'], '私人经历');
    expect(row['emoji_name'], '自信');
    expect(result.kind, 'recovery');
    expect(jsonEncode(result.toJson()), isNot(contains('私人经历')));
    expect(jsonEncode(result.toJson()), isNot(contains('自信')));
  });

  test('证据成长区分仍在观察、未启动和不可撤回的高风险尝试', () async {
    final task = await open(46);
    Future<String> decision(String status, String safe) async {
      final r = (await task.submit({
        'prediction': '有附件',
        'actual': '公告未发',
        'status': status,
        'safe': safe
      }))!;
      return r.data['decision'];
    }

    expect(await decision('OBSERVING', 'yes'), 'OBSERVE');
    expect(await decision('NOT_DONE', 'yes'), 'ADJUST');
    expect(await decision('supported', 'no'), 'EXIT');
  });

  test('信念实验检查把握程度并在困难时缩小行动', () async {
    final task = await open(47);
    const fields = {
      'action': '学完第一章',
      'thought': '我永远做不到',
      'min': '看第一行',
      'backup': '先找到课本',
      'difficulty': '8',
      'chance': '10'
    };
    expect((await task.submit(fields))!.next, '看第一行');
    expect((await task.submit({...fields, 'chance': '80'}))!.next, '学完第一章');
    await expectLater(
        task.submit({...fields, 'chance': '120'}), throwsStateError);
  });

  test('向己和知行树生成原生知识库候选，不更改旧目标', () async {
    final mentor = await open(48);
    final small = (await mentor.submit({'task': '阅读考试大纲', 'mode': 'shrink'}))!;
    final alternative =
        (await mentor.submit({'task': '阅读考试大纲', 'mode': 'alternative'}))!;
    expect(small.next, isNotEmpty);
    expect(small.next, isNot(alternative.next));
    final branch = await open(54);
    final result = (await branch.submit({
      'task': small.next,
      'event': '不知道怎样查',
      'blocker': 'how',
      'load': 'lower',
      'minutes': '5'
    }))!;
    expect(result.data['source'], isNotEmpty);
    expect(result.next, isNotEmpty);
  });

  test('自愿承诺写入真实承诺簿，取消或兑现后不重建', () async {
    final task = await open(52);
    final result = (await task.submit({'promise': '核对科目', 'due': ''}))!;
    final dao = EnemyDao(db);
    final key = int.parse(result.recordId);
    expect((await dao.commitment(key))!.text, '核对科目');
    await dao.setCommitmentStatus(key, 'done');
    final refreshed = await (await open(52, previous: result)).submit({});
    expect(refreshed!.data['state'], 'done');
    expect(await dao.commitments(), hasLength(1));
  });

  test('照见封存不假设结果，揭晓后才有复盘', () async {
    final task = await open(53);
    final result = (await task.submit({
      'question': '是否现在查',
      'a': '现在查',
      'b': '明天查',
      'prediction': 'a',
      'weight': '3'
    }))!;
    final dao = ZhaojianDao(db);
    expect(result.data['revealed'], false);
    final d = (await dao.findDecision(int.parse(result.recordId)))!;
    d.actual = 'b';
    d.actualAt = DateTime.now();
    await dao.updateDecision(d);
    final read =
        await (await open(53, previous: result, operation: '53.2')).submit({});
    expect(read!.kind, 'review');
    expect(read.text, contains('与预期不同'));
    expect(await dao.allDecisions(), hasLength(1));
  });

  testWidgets('火种只带回选择的一句话，拒绝时无结果', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    final task = await open(50, context: context);
    var pending = task.submit({'memory': '私人动机。先做一题。'});
    await tester.pumpAndSettle();
    await tester.tap(find.text('先做一题'));
    await tester.pumpAndSettle();
    expect((await pending)!.text, '先做一题');
    pending = task.submit({'memory': '私人动机。'});
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消，不带回'));
    await tester.pumpAndSettle();
    expect(await pending, isNull);
  });

  testWidgets('用户未确认时不向系统提交语音闹钟', (tester) async {
    const channel = MethodChannel('com.example.quote_app/voice_alarm');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    final alarm = await open(60, context: context);
    final pending =
        alarm.submit({'mode': 'daily', 'time': '08:30', 'text': '时间到了'});
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消，不带回'));
    await tester.pumpAndSettle();
    expect(await pending, isNull);
    expect(calls, isEmpty);
  });

  test('所有原页面专有操作按子任务分派，打开时不读私密内容或直接执行', () async {
    const operations = {
      '43.3': '当时情境',
      '44.2': '私密关联',
      '44.3': '个人叙述',
      '45.6': '经历',
      '50.3': '回访',
      '50.4': '释放',
      '54.6': '资料',
      '55.2': '测量质量',
      '56.1': '幸福课行动',
      '56.2': '练习计划',
      '56.3': '比较复验',
      '57.1': '指定量表',
      '57.2': '本地计分',
      '57.3': '历史',
      '58.6': '专注的时长',
      '60.5': '取消',
      '61.1': '音乐',
      '61.2': '音乐',
      '61.3': '停止',
      '62.1': '已保存',
      '62.2': '生成影片',
      '62.3': '收藏',
      '63.1': '天文图像',
      '63.2': '地球图像',
      '63.3': '媒体详情',
    };
    for (final e in operations.entries) {
      final task =
          await open(int.parse(e.key.split('.').first), operation: e.key);
      expect(task.title, contains(e.value), reason: e.key);
    }
    expect(
        await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"),
        isEmpty);
    expect(
        await discoverTask(WorkOrder(
            module: 50, operation: '45.6', goal: '复习', action: '看大纲', db: db)),
        isNull);
    await expectLater(
        (await open(58, operation: '58.6')).submit({}), throwsStateError);
    await expectLater(
        (await open(60, operation: '60.5')).submit({}), throwsStateError);
  });

  test('语音仅继承从语音模块明确带回的短句', () async {
    Future<String> initial(int id) async {
      final work = await discoverTask(WorkOrder(
          db: db,
          module: 60,
          action: '本人私事',
          goal: '我的目标',
          sourceData: const {'line': '出发了'},
          sourceModule: id));
      return work!.fields.singleWhere((f) => f.key == 'text').initial;
    }

    expect(await initial(38), '出发了');
    expect(await initial(43), isNot('出发了'));
  });

  test('已释放火种不会再次出现在回访或可选经历中', () async {
    final dao = KindlingDao(db);
    await dao.ensureSchema();
    final id = await dao.insertItem(title: '不再关联的经历');
    await dao.releaseItem(id, reason: '本人已放下');
    for (final op in ['45.6', '50.3', '50.4']) {
      final task = await open(op == '45.6' ? 45 : 50, operation: op);
      await expectLater(
          task.submit({}),
          throwsA(isA<StateError>()
              .having((e) => e.message, '无记录提示', contains('没有'))));
    }
  });

  testWidgets('电影解读须单独确认，用户可在原生发送前撤销', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    final task = await open(62, operation: '62.2', context: context);
    final pending = task.submit({'film': '影片标题'});
    await tester.pumpAndSettle();
    expect(find.textContaining('影片标题'), findsOneWidget);
    expect(find.textContaining('打开考试大纲'), findsNothing);
    await tester.tap(find.text('取消，不带回'));
    await tester.pumpAndSettle();
    expect(await pending, isNull);
  });

  testWidgets('质量面板仅显示选定测量，离开后只返回节奏', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    final task = await open(55, operation: '55.2', context: context);
    final pending = task.submit({});
    await tester.pumpAndSettle();
    expect(find.text('测量与信号质量'), findsOneWidget);
    expect(find.textContaining('Fitbit'), findsNothing);
    expect(find.text('开始测量'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('缩小下一步'));
    await tester.pumpAndSettle();
    final result = await pending;
    expect(result!.text, '缩小下一步');
    expect(result.data, isEmpty);
    expect(result.kind, 'recovery');
  });
}
