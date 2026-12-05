import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/epistemic/path_design.dart';
import 'package:quote_app/epistemic/semantic_scope.dart';

const _camus = '在隆冬之中，我终于在自己内心发现了一个不可战胜的夏天。';
const _goal = PathGoal('g1', '不被击垮的内在力量', criterion: '为了在逆境中仍能行动');

SemanticScope _scope({List<dynamic> paths = const [], List<dynamic> goals = const []}) =>
    SemanticScope.parse({
      'schema_version': 6,
      'analysis_purpose': '理解名言',
      'selection_strategy': '取处境与力量',
      'material_kind': 'metaphor',
      'evidence': [
        {'id': 'e1', 'source': 'A', 'excerpt': '我终于在自己内心发现了一个不可战胜的夏天'}
      ],
      'concepts': [
        {
          'id': 'c1',
          'label': '逆境中的我',
          'definition': '身处艰难处境的人',
          'selection_reason': '原句所谈',
          'role': 'core',
          'kind': 'concept',
          'status': 'interpretation',
          'universe': '人的经历',
          'references': ['e1'],
        }
      ],
      'paths': paths,
      'goals': goals,
    }, [const ScopeSource('A', _camus)]);

Map<String, dynamic> _route(String title, List<String> labels,
        {String goalLink = '这一步让力量不再依赖外部条件', bool links = true, String layer = '认知'}) =>
    {
      'id': 'x',
      'kind': 'means',
      'title': title,
      'layer': layer,
      'start_id': 'c1',
      'steps': [
        for (final l in labels) {'label': l, 'link': links ? '有助于上一步成立后的推进' : ''}
      ],
      'goal_link': goalLink,
      'note': '依赖情绪没有崩溃，最可能败在长期疲惫',
      'status': 'interpretation',
    };

PathBatch _parse(List<dynamic> routes, {SemanticScope? current, int count = 5}) =>
    PathDesign.parse(jsonEncode({'paths': routes}),
        current: current ?? _scope(), goal: _goal, count: count);

const _cognitive = ['接受现实', '区分可控与不可控', '重新解释处境', '看见仍可选择的事', '做出一个选择', '选择带来掌控感'];
const _acting = ['把大目标拆小', '完成一件小事', '看到自己做成了', '证明自己还能行动', '更愿意做下一件', '行动成为习惯'];
const _tie = ['向人求助', '被人理解', '孤独减轻', '有人陪着走', '不必独自承担', '重新有力气'];

void main() {
  group('routes to one goal are asked for with their reasons', () {
    test('the prompt carries the goal, the count, the rules and only this goal\'s routes', () {
      final first = _parse([_route('认知路径', _cognitive)]).paths;
      final other = PathGoal('g2', '另一个目的');
      final scope = _scope().withPaths(paths: [
        ...first,
        ConceptPath('o', '别的目的的路径', 'c1', '逆境中的我',
            [const PathStep('甲', 'x'), const PathStep('乙', 'y')],
            verdict: '另一个目的', kind: 'means', goalId: other.id)
      ]);
      final text = PathDesign.prompt(
          sources: [const ScopeSource('A', _camus)], current: scope, goal: _goal, count: 6);
      expect(text, contains('条条大路通罗马'));
      expect(text, contains('不被击垮的内在力量'));
      expect(text, contains('"count":6'));
      expect(text, contains('认知路径'));
      expect(text.contains('别的目的的路径'), isFalse);
      expect(text, contains('必要条件与充分条件'));
      expect(text, contains('目的本身不能出现在中间步骤'));
    });
  });

  group('only routes that hold together are kept', () {
    test('three distinct, reasoned routes are accepted and carry the goal', () {
      final batch = _parse([
        _route('认知路径', _cognitive),
        _route('行动路径', _acting, layer: '行动'),
        _route('关系路径', _tie, layer: '关系'),
      ]);
      expect(batch.paths.length, 3);
      expect(batch.rejected, isEmpty);
      final p = batch.paths.first;
      expect(p.isMeans, isTrue);
      expect(p.verdict, '不被击垮的内在力量');
      expect(p.goalId, 'g1');
      expect(p.startId, 'c1');
      expect(p.goalLink, isNotEmpty);
      expect(p.layer, '认知');
      expect(batch.paths.map((p) => p.id).toSet().length, 3);
    });

    test('a short route, a route without reasons, or one that never ties back is refused', () {
      final batch = _parse([
        _route('太短', ['接受现实', '重新解释处境', '做出选择']),
        _route('没有理由', _acting, links: false),
        _route('没有收尾', _tie, goalLink: ''),
        _route('合格', _cognitive),
      ]);
      expect(batch.paths.map((p) => p.title).toList(), ['合格']);
      expect(batch.rejected.length, 3);
      expect(batch.rejected[0], contains('少于5步'));
      expect(batch.rejected[1], contains('衔接理由'));
      expect(batch.rejected[2], contains('为什么能达成目的'));
    });

    test('the goal cannot appear in the middle of a route', () {
      final batch = _parse([
        _route('绕回', ['接受现实', '不被击垮的内在力量', '重新解释处境', '做出选择', '掌控感'])
      ]);
      expect(batch.paths, isEmpty);
      expect(batch.rejected.single, contains('目的出现在中间步骤'));
    });

    test('a route that repeats another one is refused, even across requests', () {
      final first = _parse([_route('认知路径', _cognitive)]).paths;
      final scope = _scope().withPaths(paths: first);
      final batch = _parse([
        _route('换个名字的认知', _cognitive),
        _route('同样开头', ['接受现实', '向人求助', '被人理解', '孤独减轻', '有人陪着走']),
        _route('行动路径', _acting),
      ], current: scope);
      expect(batch.paths.map((p) => p.title).toList(), ['行动路径']);
      expect(batch.rejected.length, 2);
      expect(batch.rejected.every((r) => r.contains('重复')), isTrue);
      expect(batch.paths.single.id, 'g1:2');
    });

    test('no more than the requested number are kept, and the reader can ask for more', () {
      final many = [
        for (var i = 0; i < 8; i++)
          _route('路径$i', ['起点$i', '二$i', '三$i', '四$i', '五$i', '六$i'])
      ];
      expect(_parse(many, count: 5).paths.length, 5);
      expect(_parse(many, count: 20).paths.length, 8);
      expect(PathDesign.clampCount(0), 1);
      expect(PathDesign.clampCount(99), 12);
    });

    test('a fenced reply is read and an unreadable one is refused plainly', () {
      final fenced = '```json\n${jsonEncode({'paths': [_route('认知路径', _cognitive)]})}\n```';
      expect(PathDesign.parse(fenced, current: _scope(), goal: _goal, count: 5).paths.length, 1);
      expect(() => PathDesign.parse('不是 JSON', current: _scope(), goal: _goal, count: 5),
          throwsFormatException);
    });
  });

  group('goals and routes live with the reading and never disturb it', () {
    test('adding routes keeps the existing contrast paths exactly as they were', () {
      final contrast = {
        'id': 'p1',
        'title': '顺着力量走',
        'start_id': 'c1',
        'steps': [
          {'label': '直面逆境', 'link': '力量在逆境中显现'},
          {'label': '内心稳定', 'link': '稳定后才能继续'},
        ],
        'verdict': {'label': '善（好）', 'criterion': '相对于想好好活下去的目的'},
      };
      final scope = _scope(paths: [contrast]);
      final added = _parse([_route('认知路径', _cognitive)], current: scope).paths;
      final next = scope.withPaths(paths: [...scope.paths, ...added]);
      expect(next.paths.length, 2);
      expect(next.paths.first.id, 'p1');
      expect(next.paths.first.isMeans, isFalse);
      expect(next.paths.first.steps.map((s) => s.label).toList(), ['直面逆境', '内心稳定']);
      expect(next.concepts.length, scope.concepts.length);
      expect(next.analysisPurpose, scope.analysisPurpose);
    });

    test('goals and means routes survive the cache round trip', () {
      final first = _parse([_route('认知路径', _cognitive)]).paths;
      final scope = _scope().withPaths(paths: first, goals: [
        _goal,
        const PathGoal('g2', '行动起来', origin: 'model'),
      ]);
      final again = SemanticScope.parse(jsonDecode(jsonEncode(scope.toJson())),
          [const ScopeSource('A', _camus)]);
      expect(again.goals.map((g) => g.label).toList(), ['不被击垮的内在力量', '行动起来']);
      expect(again.goals.first.criterion, '为了在逆境中仍能行动');
      expect(again.goals.last.origin, 'model');
      expect(again.paths.single.isMeans, isTrue);
      expect(again.paths.single.goalLink, isNotEmpty);
      expect(again.paths.single.note, contains('疲惫'));
    });

    test('a goal needs a name; a repeated name is kept once', () {
      final v = _scope(goals: [
        {'id': 'a', 'label': '善（好）'},
        {'id': 'b', 'label': '善（好）'},
        {'id': 'c', 'label': ''},
      ]);
      expect(v.goals.length, 1);
      expect(v.issues.length, 1);
    });
  });
}
