import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/evidence_growth/evidence_growth_jev.dart';
import 'package:quote_app/goal_action/capability_advice.dart';
import 'package:quote_app/goal_action/journey_services.dart';
import 'package:quote_app/goal_action/journey_store.dart';
import 'package:quote_app/services/unified_ai_service.dart';

class _Ai extends Fake implements UnifiedAiService {
  String system = '', answer = '', input = '';
  int count = 0;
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
    count++;
    expect(expectJson, isTrue);
    system = systemPrompt ?? '';
    input = prompt;
    return answer;
  }
}

class _Judge extends Fake implements EvidenceGrowthJev {
  int count = 0;
  bool fail = false;
  Document sent = {};
  @override
  Future<Document> assessForecastQuestions(
      {required Document state,
      required Document questions,
      required String apiKey,
      String model = 'jev-latest'}) async {
    count++;
    sent = state;
    if (fail) throw const FormatException();
    return {
      'status': 'JEV',
      'answers': {
        for (final id in questions.keys) id: {'score': 0.8}
      }
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Document choice(String id, {String other = '', String phase = 'current'}) => {
        'operationId': id,
        'phase': phase,
        'alternativeId': other,
        'problem': '未知能否报考',
        'condition': '资格未确认',
        'reason': '先看官方条件',
        'common': '都能核查条件',
        'difference': '列前提或检验假设',
        'next': '核对简章',
        'cmd': 'untrusted',
        'url': 'private.invalid'
      };
  final suggestions = [
    choice('48.6', phase: 'possible'),
    choice('37.tree', other: '49.2'),
    choice('37.tree'),
    choice('49.8'),
    choice('999.1'),
    choice('44.work'),
    choice('37.1', other: 'delete:x'),
  ];
  late _Ai ai;
  late _Judge judge;
  late JourneyServices services;
  setUp(() {
    ai = _Ai()
      ..answer = jsonEncode({
        'decision': '先查必要条件',
        'nextQuestion': '在哪个省报名？',
        'recommendations': suggestions
      });
    judge = _Judge();
    services = JourneyServices.withProviders(ai, judge, () async => 'fixture');
  });
  test(
      'Every registered operation and all primary ports are present in the shipped prompt',
      () async {
    final catalog = await CapabilityAdviceCatalog.load();
    final msg = catalog.prompt();
    expect(catalog.primary.length, 62);
    expect(catalog.operationFor('49.work'), isNull);
    for (final op in [
      ...catalog.operations.values,
      ...catalog.primary.values
    ]) {
      expect(msg, contains('${op["id"]} '), reason: op['id']);
      expect(msg, contains(op['title']));
      if (op['receiverOperation'] != null)
        expect(msg, contains('> ${op["receiverOperation"]}'));
    }
    expect(msg, contains('明确想做，但能预见具体阻碍'));
    expect(msg, contains('已经决定，行动临近却启动不了'));
    expect(msg.length, lessThan(31000));
    print('Full prompt characters ${msg.length}');
  });
  test(
      'LLM can compare exact eligible IDs only. JEV receives no raw response or supplied commands',
      () async {
    final r = await services.guide('报考资格未知',
        allowed: ['49.2', '37.tree'], judgeCapabilities: true);
    expect(ai.input, '报考资格未知');
    expect(ai.system, contains('只允许这些操作'));
    expect(r['nextQuestion'], '在哪个省报名？');
    expect((r['recommendations'] as List).map((x) => x['operationId']),
        ['37.tree', '48.6']);
    expect(r['recommendations'][0]['common'], '都能核查条件');
    expect(r['jev']['answers']['cap_37.tree']['score'], .8);
    expect(judge.count, 1);
    final sent = jsonEncode(judge.sent);
    expect(sent, contains('核实必要前提'));
    for (final text in ['999.1', 'untrusted', 'private.invalid', '44.work']) {
      expect(sent, isNot(contains(text)));
    }
  });
  test(
      'No JEV without opt-in. A judge failure keeps the advice and a revocation stops forwarding',
      () async {
    final r = await services.guide('在等回信', allowed: []);
    expect(r['recommendations'].single['phase'], 'possible');
    expect(judge.count, 0);
    judge.fail = true;
    final j = await services.guide('先查条件',
        allowed: ['37.tree'], judgeCapabilities: true);
    expect(j['jev']['status'], 'UNAVAILABLE');
    expect(j['decision'], '先查必要条件');
    expect(j['recommendations'][0]['alternativeId'], '');
    bool revoked = false;
    services = JourneyServices.withProviders(ai, judge, () async {
      revoked = true;
      return 'fixture';
    });
    await expectLater(
        services.guide('先查条件',
            allowed: ['37.tree'],
            judgeCapabilities: true,
            stillAllowed: () => !revoked),
        throwsStateError);
    expect(judge.count, 1);
    await expectLater(
        services.guide('已退出', stillAllowed: () => false), throwsStateError);
    expect(ai.count, 3);
  });
  test(
      'A plain question has no catalogue. Goal planning can offer two routes with a real first choice',
      () async {
    ai.answer = jsonEncode({
      'analysis': '比较两条备选',
      'routes': [
        for (final text in ['先查简章', '咨询考试院'])
          {
            'name': text,
            'why': '核对前提',
            'first': text,
            'items': [text],
            'proof': '依据',
            'cost': '时间'
          }
      ],
      'recommendations': suggestions
    });
    final plain = await services.advise('普通问题', true);
    expect(plain.containsKey('recommendations'), isFalse);
    expect(ai.system, isNot(contains('37.tree')));
    final plan =
        await services.advise('自考会计', false, allowed: ['37.tree', '49.2']);
    expect(ai.system, contains('37.tree'));
    expect(plan['routes'].length, 2);
    expect(plan['recommendations'].first['operationId'], '37.tree');
    expect(judge.count, 0);
  });
}
