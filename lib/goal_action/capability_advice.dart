import 'dart:convert';
import 'package:flutter/services.dart';
import 'journey_store.dart';

/// One source of truth: the bundled, existing operation catalogue.
class CapabilityAdviceCatalog {
  CapabilityAdviceCatalog._(
      this.modules, this.operations, this.graph, this.primary);
  final Document graph;
  final List<Document> modules;
  final Map<String, Document> operations;

  // Numeric IDs remain stable. The separate map is necessary because a few
  // real native operations, e.g. the local prerequisite tree, have no numeric
  // equivalent. 49.2 already has one, so we don't create a second operation.
  final Map<String, Document> primary;
  Document? operationFor(String id) => operations[id] ?? primary[id];

  static CapabilityAdviceCatalog? _bundled;
  static Future<CapabilityAdviceCatalog> load() async => _bundled ??= parse(
      await rootBundle.loadString('assets/goal_action/pathways.js'),
      handoffSource:
          await rootBundle.loadString('assets/goal_action/handoff.js'),
      graphSource: await rootBundle
          .loadString('assets/goal_action/capability_graph.json'));

  static CapabilityAdviceCatalog parse(String source,
      {String handoffSource = '', String graphSource = ''}) {
    final moduleRows = <Document>[];
    final operations = <String, Document>{};
    final end = source.indexOf(' // Rank by an explicit difficulty');
    if (end < 0) throw const FormatException('Missing operation catalogue');
    final start = source.indexOf(' const catalogue={');
    if (start < 0 || start >= end) throw const FormatException();
    final receiverStart = source.indexOf(' const receivers={');
    final receiverEnd = source.indexOf(
        ' const returnNames=', receiverStart < 0 ? 0 : receiverStart);
    if (receiverStart < 0 || receiverEnd <= receiverStart)
      throw const FormatException('Missing receivers table');
    final receivers = <int, List>{};
    for (final m in RegExp(r'^\s*(\d+):(\[.*\]),?\s*$', multiLine: true)
        .allMatches(source.substring(receiverStart, receiverEnd))) {
      receivers[int.parse(m.group(1)!)] = jsonDecode(m.group(2)!) as List;
    }
    final dedicatedStart =
        handoffSource.indexOf('const workDedicated=new Set([');
    final dedicatedEnd =
        handoffSource.indexOf('])', dedicatedStart < 0 ? 0 : dedicatedStart);
    final dedicated = dedicatedStart < 0 || dedicatedEnd <= dedicatedStart
        ? <String>{}
        : RegExp(r"'(\d+\.\d+)'")
            .allMatches(handoffSource.substring(dedicatedStart, dedicatedEnd))
            .map((m) => m.group(1)!)
            .toSet();
    final entries = RegExp(r'^\s*(\d+):(\[.*\]),?\s*$', multiLine: true)
        .allMatches(source.substring(start, end));
    for (final m in entries) {
      final id = int.parse(m.group(1)!);
      if (moduleRows.any((row) => row['id'] == id)) {
        throw const FormatException('Duplicated module');
      }
      final row = jsonDecode(m.group(2)!) as List;
      if (row.length != 4 || row[3] is! List) continue;
      final name = row[0] as String;
      final opRows = <Document>[];
      for (final entry in (row[3] as List).indexed) {
        final r = entry.$2 as List;
        final key = '$id.${entry.$1 + 1}';
        final target = receivers[id];
        if (target == null || target.length != (row[3] as List).length)
          throw const FormatException('Incomplete operation graph');
        final receiver = target[entry.$1] as String;
        final route = id == 64
            ? 'coordinator'
            : (r[2] == 'host' || dedicated.contains(key))
                ? 'native_specialist'
                : 'local_flow';
        final op = <String, dynamic>{
          'id': key,
          'module': name,
          'title': r[0],
          'receiverModule': r[1],
          'receiverOperation': receiver,
          'route': route,
          'type': r[2],
          'output': r[3],
          'when': row[1],
          'skip': row[2]
        };
        operations[key] = op;
        opRows.add({
          'id': key,
          'action': r[0],
          'type': r[2],
          'output': r[3],
          'receiverModule': r[1],
          'receiverOperation': receiver,
          'route': route
        });
      }
      moduleRows.add({
        'id': id,
        'name': name,
        'when': row[1],
        'skip': row[2],
        'operations': opRows
      });
      if (id == 64) break;
    }
    if (operations.length != 291 || moduleRows.length != 61) {
      throw const FormatException('Incomplete bundled operation catalogue');
    }
    final returns = RegExp(r"'(goal\.[a-z]+)'\s*:")
        .allMatches(
            source.substring(receiverEnd, source.indexOf('}', receiverEnd)))
        .map((m) => m[1]!)
        .toSet();
    for (final op in operations.values) {
      final id = op['receiverOperation'] as String;
      if (!(returns.contains(id) ||
          operations.containsKey(id) &&
              id.split('.').first == op['receiverModule'].toString())) {
        throw const FormatException('Unregistered or mismatched receiver');
      }
    }
    // Reserved modules only expose their opt-in knowledge lookup, never
    // independent lesson handlers or a fabricated numerical operation.
    moduleRows.addAll([
      {'id': 19, 'name': '中国传统文化与哲学思想', 'reserved': true},
      {'id': 20, 'name': '西方文化与哲学思想', 'reserved': true},
      {'id': 21, 'name': '心理学', 'reserved': true},
    ]);
    moduleRows.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
    final graph = graphSource.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(graphSource) as Document;
    if (graph.isNotEmpty) {
      final nodes = graph['operations'] as Document;
      final modules = graph['modules'] as Document;
      if (nodes.length != operations.length ||
          !operations.keys.every(nodes.containsKey) ||
          modules.length != 63 ||
          !List.generate(63, (i) => (i + 1).toString())
              .every(modules.containsKey)) {
        throw const FormatException(
            'Capability graph and operation catalogue disagree');
      }
      for (final row in nodes.values) {
        if (row is! List ||
            row.length != 6 ||
            row[0] is! String ||
            row[1] is! List ||
            row[2] is! String ||
            row[3] is! String ||
            !(row[1] as List).every((id) => operations.containsKey(id))) {
          throw const FormatException('Invalid capability relationship');
        }
      }
    }

    final primary = <String, Document>{};
    if (handoffSource.isNotEmpty) {
      final titles =
          RegExp(r'const workTitles=\[([\s\S]*?)\]').firstMatch(handoffSource);
      final labels = RegExp("'([^']*)'")
          .allMatches(titles?.group(1) ?? '')
          .map((m) => m[1]!)
          .toList();
      if (labels.length != 64 ||
          labels.first.isNotEmpty ||
          labels.skip(1).any((v) => v.isEmpty)) {
        throw const FormatException('Incomplete primary work routes');
      }
      for (final row in moduleRows) {
        final id = row['id'] as int;
        if (id == 64 || id == 49) continue;
        final tree = id == 37;
        final key = tree ? '37.tree' : '$id.work';
        primary[key] = {
          'id': key,
          'module': row['name'],
          'title': tree ? '核实必要前提' : labels[id],
          'route': 'native_specialist',
          'when': tree ? '必要前提尚未核实' : row['when'] ?? '仅本人主动选择参考时',
          'skip': tree ? '前提已经确认，无须新建问题' : row['skip'] ?? '用户未选择知识参考',
          'output': tree ? '保存待核查前提和核查动作，核查完成和前提满足分别确认' : labels[id],
          if (tree) 'receiverOperation': '49.2',
        };
      }
    }
    return CapabilityAdviceCatalog._(moduleRows, operations, graph, primary);
  }

  // Keep the information that distinguishes operations. Grouping the graph
  // once by common input/output replaces hundreds of repeated JSON properties
  // and speculative neighbour lists. No audit paths or UI callback counts are
  // useful for model selection.
  String graphPrompt({bool detailed = true}) {
    if (graph.isEmpty) return '';
    final nodes = graph['operations'] as Document;
    final families = <String, List<String>>{};
    final definitions = <String, String>{};
    final related = <String>[];
    for (final e in nodes.entries) {
      final row = e.value as List;
      final family = row[0] as String;
      (families[family] ??= []).add(e.key);
      if (!detailed) {
        // Encode all directed similarity links once. The title, trigger and
        // delivery fields for these IDs already appear in the directory.
        related.add('${e.key}~${(row[1] as List).join(",")}');
      } else {
        related.add(
            '${e.key} ~ ${(row[1] as List).join(" ")} | ${row[4]} | ${row[5]}');
      }
      definitions[family] = '${row[2]} → ${row[3]}';
    }
    return [
      '同类对照表。下列操作共享问题或产物，需对比下方各自的具体交付，不能直接互换。',
      for (final f in families.entries)
        '${f.key} ${definitions[f.key]} | ${f.value.join(" ")}',
      if (detailed)
        ...related
      else
        '相似操作（~ 后为可比较的编号，非强制后继） ${related.join(" ")}',
    ].join('\n');
  }

  late final String _directory = _buildDirectory();

  String _buildDirectory() {
    final rows = StringBuffer('''
知行的已登记能力网络。63 个原入口及知行本体。以下为静态产品定义，禁止将示例、前提、推荐或回执预测写成用户事实。
#编号 名称 | 适用场景 | 跳过条件
操作ID 类型 名称 | 具体交付 > 候选后继ID。专=原生专项，本=知行处理，主=知行协调。goal.* 只表示回到主线或停止。后继不是强制步骤。操作ID按字符串逐字返回，禁止使用模块编号、推测ID、URL或命令。
''');
    for (final module in modules) {
      final id = module['id'];
      if (module['reserved'] == true) {
        rows.writeln('#$id ${module["name"]} | 预留，仅可按本人意愿查阅已有知行树资料');
      } else {
        rows.writeln(
            '#$id ${module["name"]} | ${module["when"]} | ${module["skip"]}');
      }
      // The prerequisite tree is local and does not depend on OneNote/To Do.
      final main = primary[id == 37 ? '37.tree' : '$id.work'];
      if (main != null) {
        rows.write('${main["id"]} 专 ${main["title"]}');
        if (id == 37) rows.write(' | 独立于待办和云服务，前提未知时记录一条核查动作 > 49.2');
        rows.writeln();
      }
      for (final op in (module['operations'] as List? ?? const [])) {
        final route = op['route'] == 'native_specialist'
            ? '专'
            : op['route'] == 'coordinator'
                ? '主'
                : '本';
        rows.writeln(
            '${op["id"]} $route ${op["action"]} | ${op["output"]} > ${op["receiverOperation"]}');
      }
    }
    rows.writeln(graphPrompt(detailed: false));
    return rows.toString();
  }

  Set<String>? _allowed(Iterable<String>? allowed) =>
      allowed?.where((id) => operationFor(id) != null).toSet();

  // Keep the stable prefix identical between checkpoints. Encode the smaller
  // side of the availability set. The parser enforces it again after inference.
  // This index contains only static labels and identifiers, never personal data.
  static String originalDirectory(List<Document> pages) {
    if (pages.isEmpty) return '';
    final lines = StringBuffer(
        '原功能索引。每行依次为页面ID、适用操作ID和页面名称。只在匹配时填 pageId，不能代替 operationId，不能拼接路由。没有合适子页面则留空。\n');
    for (final p in pages) {
      final keys = (p['keys'] as List).whereType<String>().join(',');
      if (keys.isEmpty || p['full'] == true) continue;
      lines.writeln("${p['id']} $keys ${p['label']}");
    }
    return lines.toString();
  }

  String prompt({Iterable<String>? allowed}) {
    final live = _allowed(allowed);
    String scope = '当前暂无运行状态限制，先根据用户提供的信息判断，缺少关键条件时先询问。';
    if (live != null) {
      final blocked = [...operations.keys, ...primary.keys]
          .where((id) => !live.contains(id))
          .toList();
      scope = live.isEmpty
          ? '此刻没有开放操作，请直接给出澄清、等待或现实核验建议，当前推荐留空。'
          : blocked.isEmpty
              ? '允许对目录内所有操作判断适用性。'
              : live.length <= blocked.length
                  ? '当前只允许这些操作作为当前推荐和备选：${live.join(" ")}。'
                  : '这些操作目前不可用，不能列为当前推荐或备选：${blocked.join(" ")}。';
    }
    return '''$_directory
判断顺序
1. 根据最新事实找出阻碍下一次实际交付的关键缺口。区分资格、时间、外部答复、动机、技能、启动和实际结果。若无须模块，直接建议现实行动、核验或等待，允许没有推荐。缺一条事实就会改变选择时只问一个具体问题。
2. 从完整网络找能填补该缺口的操作，按与事实的吻合程度、能带回的现实产物和执行成本排列。与能解决相近问题的操作比较共同点、各自能做到什么，点明哪条事实改变后应该改选。相同功能的主入口和子操作只选一个，优先精确子操作。禁止把上一步建议当作结果。
3. 仅按真实阶段选择。前提尚未知用 37.tree 列出事实缺口，需验证假设用 49.2，已经启动用 49.7 登记事实，有观察才用 49.8。前提明确不成立时比较 48.6 改路与 49.4 另选策略，不催原行动。条件已满足但没启动时区分 48.5 缩步、8.2 触发预案、25.work 启动练习和 9.2 执行安排。已有实际失败时 42.2 保存本次观察，35.2 改一个变量，46.7 再对照证据。已提交等回复时，等待和约定复核时机优先。
4. 需要本人意愿时区分 1 自主需要、11 矛盾动机、12 准备度、51 本人取舍。区分 2 责任、3 表达演练，29 降负荷、10 接纳练习，33 设计实验、47 核对信念、53 事前封存，22 实际行为、40 自我判断和 46 成果证据。提醒、模拟、阅读、练习不证明现实完成。
5. 尊重用户的拒绝、限制和选择。私密记录、量表、健康、日记、媒体、外部同步、思想参考仅在本人明确要求且权限允许时建议，不索取原文或代为授权。
$scope
后续预测只描述在什么条件发生时才考虑某项，禁止当成已发生困难或可立即执行的建议。''';
  }

  static String _value(Document row, String key, {int max = 500}) {
    final data = row[key];
    if (data is! String) return '';
    final trimmed = data.trim();
    if (trimmed.length <= max) return trimmed;
    return String.fromCharCodes(trimmed.runes.take(max));
  }

  /// Only typed display fields and exact operation IDs leave the parser.
  /// Check the live set independently of the model and reserve current slots
  /// before possible ones even when a provider reverses the two categories.
  List<Document> parseRecommendations(dynamic input,
      {Iterable<String>? allowed, List<Document> pages = const []}) {
    if (input is! List) return [];
    final live = _allowed(allowed);
    final output = <Document>[];
    final seen = <String>{};
    for (final phase in ['current', 'possible']) {
      for (final row in input.whereType<Document>()) {
        if (row['phase'] != phase) continue;
        final id = _value(row, 'operationId');
        if (operationFor(id) == null || seen.contains(id)) continue;
        if (phase == 'current' && live != null && !live.contains(id)) continue;
        final alt = _value(row, 'alternativeId');
        if (alt.isNotEmpty && (operationFor(alt) == null || alt == id))
          continue;
        final fields = {
          for (final key in [
            'problem',
            'condition',
            'reason',
            'difference',
            'next'
          ])
            key: _value(row, key)
        };
        if (fields.values.any((s) => s.isEmpty)) continue;
        final alternative =
            phase == 'current' && live != null && !live.contains(alt)
                ? ''
                : alt;
        final common = _value(row, 'common');
        seen.add(id);
        final pageId = _value(row, 'pageId', max: 100);
        final validPage = pageId.isNotEmpty &&
            pages.any((p) =>
                p['id'] == pageId &&
                p['full'] != true &&
                (p['keys'] as List).contains(id));
        output.add({
          'operationId': id,
          if (validPage) 'pageId': pageId,
          'alternativeId': alternative,
          'phase': phase,
          ...fields,
          if (common.isNotEmpty) 'common': common,
        });
        if (output.length == 5) return output;
      }
    }
    return output;
  }

  Document parseGuide(String raw,
      {Iterable<String>? allowed, List<Document> pages = const []}) {
    final begin = raw.indexOf('{'), end = raw.lastIndexOf('}');
    if (begin < 0 || end <= begin)
      throw const FormatException('Invalid guide response');
    final body = jsonDecode(raw.substring(begin, end + 1));
    if (body is! Document || body['recommendations'] is! List)
      throw const FormatException('Invalid guide shape');
    final decision = _value(body, 'decision', max: 1000);
    if (decision.isEmpty) throw const FormatException('Missing decision');
    final valid = parseRecommendations(body['recommendations'],
        allowed: allowed, pages: pages);
    final question = _value(body, 'nextQuestion', max: 220);
    return {
      'decision': decision,
      'recommendations': valid,
      if (question.isNotEmpty) 'nextQuestion': question
    };
  }
}
