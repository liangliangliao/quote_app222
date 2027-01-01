import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/evidence_growth/evidence_growth_jev.dart';
import 'package:quote_app/goal_action/journey_services.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/services/unified_ai_service.dart';

class _Model extends Fake implements UnifiedAiService {
  int calls = 0;
  Document answer = {};
  String system = '';
  @override
  Future<String> generateText(
      {required String prompt,
      required String purpose,
      String? systemPrompt,
      int maxTokens = 1800,
      bool expectJson = false,
      String? forcedProvider,
      String? forcedModel,
      double? temperature}) async {
    calls++;
    system = systemPrompt!;
    expect(expectJson, isTrue);
    return jsonEncode(answer);
  }
}

class _NoJudge extends Fake implements EvidenceGrowthJev {}

Document _recommendation(String op, String phase, [String other = '']) => {
      'operationId': op,
      'alternativeId': other,
      'phase': phase,
      'problem': '不清楚报考条件',
      'condition': '尚未确认是否可参加',
      'reason': '需要找到实际依据',
      'difference': '列出条件或核对已有预测',
      'next': '查通知'
    };

Document _route(String method, String op) => {
      'name': method,
      'why': '适合本次报考',
      'cost': '一次查询',
      'operationId': op,
      'operationReason': '用$method补足资料',
      'milestones': [
        {
          'name': '核对前提',
          'action': '查报考时间',
          'first': '打开考试院网站',
          'proof': '找出截止日',
          'need': '考试所在地区',
          'fallback': '查不到就询问考试院',
          'cmd': 'should not forward'
        },
        {
          'name': '确认报考资格',
          'action': method,
          'first': '列出两个问题',
          'proof': '记下答复',
          'need': '',
          'fallback': '未获回复就约定回看时间'
        }
      ]
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Model ai;
  late JourneyServices services;
  setUp(() {
    ai = _Model()
      ..answer = {
        'analysis': '两种方式',
        'nextQuestion': '你在哪个省报名？',
        'recommendations': [
          _recommendation('37.tree', 'current', '49.2'),
          _recommendation('48.6', 'possible')
        ],
        'routes': [_route('询问招生办', '37.tree'), _route('比对公告', '49.2')]
      };
    services = JourneyServices.withProviders(
        ai, _NoJudge(), () async => throw StateError('not enabled'));
  });

  test(
      'The route and the whole stage sequence stay paired, even with a shared first action',
      () async {
    final plan =
        await services.advise('报考', false, allowed: ['37.tree', '49.2']);
    expect(ai.calls, 1);
    expect(plan['nextQuestion'], '你在哪个省报名？');
    final rows = plan['routes'] as List<Document>;
    expect(rows.map((r) => r['operationId']), ['37.tree', '49.2']);
    expect(rows.last['operationReason'], '用比对公告补足资料');
    expect(rows.first['items'], ['核对前提', '确认报考资格']);
    expect(rows.first['first'], '查报考时间');
    expect(rows.first['hint'], '打开考试院网站');
    expect(rows.first['proof'], '找出截止日');
    expect(rows.first['need'], '考试所在地区');
    expect(rows.first['fallback'], '查不到就询问考试院');
    expect(rows.last['milestones'][1]['action'], '比对公告');
    expect(rows.last['milestones'][1]['fallback'], '未获回复就约定回看时间');
    expect(jsonEncode(rows), isNot(contains('should not forward')));
    final format = jsonDecode(ai.system.split('\n').last);
    expect(format['routes'][0]['milestones'], isList);
    expect(format['recommendations'][0]['phase'], 'current');
    ai.answer = {'decision': '等候回复', 'recommendations': []};
    await services.guide('已报名', allowed: []);
    expect(ai.calls, 2);
    expect(jsonDecode(ai.system.split('\n').last)['recommendations'], isList);
  });

  test(
      'A route cannot turn an unknown, blocked or future operation into a current entry',
      () async {
    ai.answer['routes'] = [
      _route('当前', '37.tree'),
      _route('未开放的备选', '49.2'),
      _route('将来可能', '48.6'),
      _route('伪造入口', 'cmd:delete')
    ];
    final plan =
        await services.advise('报考', false, allowed: ['37.tree', '48.6']);
    final rows = plan['routes'] as List<Document>;
    expect(rows.map((r) => r['operationId']), ['37.tree', '', '', '']);
    expect(rows.skip(1).every((r) => r['operationReason'] == ''), isTrue);
  });

  test(
      'Ambiguous milestone numbering, missing evidence and renamed duplicates are rejected',
      () async {
    final r = _route('比对公告', '37.tree');
    void invalid() {
      expect(
          () => JourneyServices.parseAdvice(jsonEncode({
                'routes': [r]
              })),
          throwsFormatException);
    }

    r['milestones'][0]['name'] = '报考\n  核对前提';
    final cleaned = JourneyServices.parseAdvice(jsonEncode({
      'routes': [r]
    }));
    expect(cleaned['routes'].single['items'], ['报考 核对前提', '确认报考资格']);
    r['milestones'][0]['name'] = '核对前提';
    r['items'] = ['确认报考资格', '核对前提'];
    invalid();
    r['items'] = ['核对前提'];
    invalid();
    r.remove('items');
    r['milestones'][1]['name'] = '核对前提';
    invalid();
    r['milestones'][1]['name'] = '确认报考资格';
    r['milestones'][1]['proof'] = '';
    invalid();
    ai.answer['routes'] = [
      _route('同一做法', '37.tree'),
      _route('同一做法', '49.2')..['name'] = '另一个标题'
    ];
    await expectLater(services.advise('报考', false), throwsFormatException);
  });

  test(
      'Clarification without a safe plan asks once, discards recommendations, and sends nothing to JEV',
      () async {
    ai.answer['routes'] = [];
    final p = await services.advise('报考', false, judgeCapabilities: true);
    expect(p['nextQuestion'], '你在哪个省报名？');
    expect(p['routes'], isEmpty);
    expect(p['recommendations'], isEmpty);
    expect(ai.calls, 1);
    ai.answer['nextQuestion'] = ' ';
    await expectLater(services.advise('报考', false), throwsFormatException);
    ai.answer['nextQuestion'] = '真的有问题？';
    ai.answer['routes'] = [{}];
    await expectLater(services.advise('报考', false), throwsFormatException);
  });
}
