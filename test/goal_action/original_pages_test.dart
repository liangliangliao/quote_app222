import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/external_data/todo_goal_pages.dart';
import 'package:quote_app/goal_action/capability_advice.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/goal_action/originals/changes.dart';
import 'package:quote_app/goal_action/originals/registry.dart';
import 'package:quote_app/goal_action/ports/exchange.dart';
import 'package:quote_app/goal_action/ports/conditions.dart';
import 'package:quote_app/goal_action/ports/contract.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  late Exchange ex;
  late JourneyStore store;
  late Document root;
  late int rev;
  const q = {
    'goal': 'g',
    'action': 'a',
    'name': '核对报名条件',
    'rev': 1,
    'objectId': 'exam'
  };
  setUp(() async {
    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    store = JourneyStore(() async => db);
    ex = Exchange(db);
    rev = (await store.read()).$1;
    root = {
      'id': 'g',
      'schema': 1,
      'feedback': [],
      'goals': [
        {
          'id': 'g',
          'title': '会计自考',
          'rev': 1,
          'status': 'active',
          'at': 0,
          'steps': [
            {'name': '确认资格'}
          ],
          'events': [],
          'fulfil': {'objectId': 'exam'},
          'standard': '领取毕业证',
          'act': {
            'id': 'a',
            'name': '核对报名条件',
            'need': '本期可报名',
            'first': '查看考试简章',
            'proof': '简章上的日期'
          }
        }
      ]
    };
    rev = await store.save(rev, root);
  });
  tearDown(() async {
    await db.close();
  });
  test(
      'The complete mobile directory is compiled and covers every legacy operation',
      () async {
    final catalog = await CapabilityAdviceCatalog.load();
    final ids = originalPages.map((p) => p.id).toSet();
    expect(ids, hasLength(originalPages.length));
    expect(
        ids.every((id) => RegExp(r'^[1-9]\d?\.[A-Za-z0-9_.-]+$').hasMatch(id)),
        isTrue);
    expect(originalPages.map((p) => p.module).toSet(),
        {for (int i = 1; i <= 63; i++) i});
    final keys = originalPages.expand((p) => p.keys).toSet();
    expect(keys, {
      ...catalog.operations.keys.where((id) => !id.startsWith('64.')),
      '37.tree'
    });
    expect(jsonDecode(jsonEncode(originalEntries)), hasLength(ids.length));
    const dump = String.fromEnvironment('EXPORT_ORIGINALS');
    if (dump.isNotEmpty)
      File(dump).writeAsStringSync(jsonEncode(originalEntries));
  });
  test('AI can choose a registered subpage only within its available operation',
      () async {
    final catalog = await CapabilityAdviceCatalog.load();
    final directory =
        CapabilityAdviceCatalog.originalDirectory(originalEntries);
    expect(directory, contains('37.tree 37.tree 问题树'));
    expect(directory, contains('48.replace'));
    final selection = <String, dynamic>{
      'operationId': '37.tree',
      'pageId': '37.tree',
      'phase': 'current',
      'condition': '有必要前提',
      'problem': '报考条件不明',
      'difference': '先查本地前提',
      'reason': '未确认',
      'next': '查看简章'
    };
    List<Document> read(String page, List<String> allowed) =>
        catalog.parseRecommendations([
          {...selection, 'pageId': page}
        ], allowed: allowed, pages: originalEntries);
    expect(read('37.tree', ['37.tree']).single['pageId'], '37.tree');
    expect(
        read('37.search', ['37.tree']).single.containsKey('pageId'), isFalse);
    expect(
        read('48.replace', ['37.tree']).single.containsKey('pageId'), isFalse);
    expect(read('https://invalid', ['37.tree']).single.containsKey('pageId'),
        isFalse);
    expect(read('37.tree', ['37.1']), isEmpty);
  });
  test(
      'Only this module’s changed local fields are proposed; old and private data stay out',
      () async {
    await db.execute(
        'CREATE TABLE action_mind_plans(id INTEGER PRIMARY KEY, "trigger" TEXT, action TEXT, minimum_action TEXT, private_json TEXT)');
    await db.insert('action_mind_plans', {'id': 1, 'action': '之前保存的计划'});
    final before = await OriginalChanges.capture(db, 9);
    expect((await OriginalChanges.capture(db, 9)).since(before), isEmpty);
    await db.insert('action_mind_plans', {
      'id': 2,
      'action': '读简章',
      'minimum_action': '打开官网',
      'private_json': '敏感正文'
    });
    final now = await OriginalChanges.capture(db, 9);
    final change = now.since(before).single;
    expect(change.recordId, 'action_mind_plans:2');
    expect(change.text, '读简章');
    expect(change.next, '打开官网');
    await db.update('action_mind_plans', {'action': '读考试时间表'}, where: 'id=2');
    expect((await OriginalChanges.capture(db, 9)).since(now).single.text,
        '读考试时间表');
    expect((await OriginalChanges.capture(db, 44)).since(before), isEmpty);
  });
  test(
      'Specialist continuation ignores unrelated native summaries. Explicit forwarding remains scoped.',
      () async {
    final msg = <String, dynamic>{...q, 'module': 42};
    final order = await ex.prepare(msg, original: true);
    final work = await ex.record(msg, order, '选取经历',
        const WorkResult(text: '核对过报名时间', data: {'original': '42.reflect'}));
    expect((await ex.prepare({...msg, 'operation': '42.2'})).previous, isNull);
    expect(
        (await ex.prepare({...q, 'module': 35, 'source': work['id']},
                original: true))
            .sourceText,
        '核对过报名时间');
    await expectLater(
        ex.prepare({...q, 'module': 35, 'source': work['id'], 'name': '另一项'},
            original: true),
        throwsStateError);
    await expectLater(
        ex.prepare({...msg, 'operation': '42.original'}), throwsArgumentError);
  });
  late BuildContext host;
  Future<void> mount(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      host = context;
      return const Scaffold();
    })));
  }

  Future<void> tap(WidgetTester tester, String title) async {
    final button = find.text(title).first;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'From the native tree, hand off exactly one node to the strategist. Returning alone never records completion.',
      (tester) async {
    await mount(tester);
    final first = openOriginal(host, ex, {...q, 'page': '37.tree'}, () => true);
    await tester.pumpAndSettle();
    expect(find.byType(TodoGoalDetailPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, '仅返回知行');
    expect(await first, isNull);
    expect(await ex.inbox(q), isEmpty);
    final pending =
        openOriginal(host, ex, {...q, 'page': '37.tree'}, () => true);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('prerequisite.where')), '本省考试院');
    await tap(tester, '保存并查看问题树');
    await tap(tester, '带回知行');
    expect(await ex.inbox(q), isEmpty);
    await tap(tester, '确认带回当前行动');
    final received = (await pending)!;
    expect(received['operation'], '37.tree');
    expect(received['data']['need'], '本期可报名');
    expect(received['data']['proof'], '简章上的日期');
    expect(received['data']['original'], '37.tree');
    final next =
        await ex.prepare({...q, 'module': 49, 'source': received['id']});
    expect(next.need, '本期可报名');
    expect(next.sourceId, received['recordId']);
    expect(
        (await conditionsTask(next))!.fields.any((f) => f.initial == '本期可报名'),
        isTrue);
    final saved = (await store.read()).$2!;
    expect(saved['goals'].first['status'], 'active');
    expect(saved['goals'].first['events'], isEmpty);
  });
  testWidgets(
      'Native text return is previewed and cancels cleanly without a new receipt',
      (tester) async {
    await mount(tester);
    final first =
        openOriginal(host, ex, {...q, 'page': '1.reason'}, () => true);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('带回这项最小行动'), 180,
        scrollable: find.byType(Scrollable).first);
    await tap(tester, '带回这项最小行动');
    expect(find.text('确认带回当前行动'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isNotEmpty);
    await tap(tester, '仅返回知行');
    expect(await first, isNull);
    expect(await ex.inbox(q), isEmpty);
  });
}
