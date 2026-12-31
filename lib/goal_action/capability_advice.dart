import 'dart:convert';
import 'package:flutter/services.dart';
import 'journey_store.dart';

/// One source of truth: the bundled, existing operation catalogue.
class CapabilityAdviceCatalog {
  CapabilityAdviceCatalog._(this.modules, this.operations, this.graph);
  final Document graph;
  final List<Document> modules;
  final Map<String, Document> operations;

  // Named existing specialist outside the numbered catalogue. 37.1 is OneNote,
  // not the problem tree; never relabel it to satisfy a recommendation.
  static const Document problemTree = {
    'id':'37.tree','module':'问题树','title':'核实必要前提',
    'route':'native_specialist','when':'当前行动的必要外部前提未知、受阻或待验证',
    'skip':'前提已满足或仅需要启动训练；等待中不可代替真实结果',
    'output':'原问题树前提记录、核查动作、实际观察和状态；未确认不算满足',
    'receiverOperation':'49.2'
  };
  Document? operationFor(String id) => id == '37.tree' ? problemTree : operations[id];


  static Future<CapabilityAdviceCatalog> load() async => parse(
      await rootBundle.loadString('assets/goal_action/pathways.js'),
      handoffSource: await rootBundle.loadString('assets/goal_action/handoff.js'),
      graphSource: await rootBundle.loadString('assets/goal_action/capability_graph.json'));

  static CapabilityAdviceCatalog parse(String source,
      {String handoffSource = '', String graphSource = ''}) {
    final moduleRows = <Document>[];
    final operations = <String, Document>{};
    final end = source.indexOf(' // Rank by an explicit difficulty');
    if (end < 0) throw const FormatException('Missing operation catalogue');
    final start = source.indexOf(' const catalogue={');
    if (start < 0 || start >= end) throw const FormatException();
    final receiverStart=source.indexOf(' const receivers={');
    final receiverEnd=source.indexOf(' const returnNames=',receiverStart<0?0:receiverStart);
    if(receiverStart<0||receiverEnd<=receiverStart)throw const FormatException('Missing receivers table');
    final receivers=<int,List>{};
    for(final m in RegExp(r'^\s*(\d+):(\[.*\]),?\s*$',multiLine:true)
        .allMatches(source.substring(receiverStart,receiverEnd))){
      receivers[int.parse(m.group(1)!)]=jsonDecode(m.group(2)!) as List;
    }
    final dedicatedStart=handoffSource.indexOf('const workDedicated=new Set([');
    final dedicatedEnd=handoffSource.indexOf('])',dedicatedStart<0?0:dedicatedStart);
    final dedicated=dedicatedStart<0||dedicatedEnd<=dedicatedStart?<String>{}:
      RegExp(r"'(\d+\.\d+)'").allMatches(handoffSource.substring(dedicatedStart,dedicatedEnd)).map((m)=>m.group(1)!).toSet();
    final entries = RegExp(r'^\s*(\d+):(\[.*\]),?\s*$', multiLine: true)
        .allMatches(source.substring(start, end));
    for (final m in entries) {
      final id = int.parse(m.group(1)!);
      // The following receivers table contains arrays of strings, not modules.
      if (moduleRows.any((row) => row['id'] == id)) continue;
      final row = jsonDecode(m.group(2)!) as List;
      if (row.length != 4 || row[3] is! List) continue;
      final name = row[0] as String;
      final opRows = <Document>[];
      for (final entry in (row[3] as List).indexed) {
        final r = entry.$2 as List;
        final key = '$id.${entry.$1 + 1}';
        final target=receivers[id];
        if(target==null||target.length!=(row[3] as List).length)throw const FormatException('Incomplete operation graph');
        final receiver=target[entry.$1] as String;
        final route=id==64?'coordinator':
            (r[2]=='host'||dedicated.contains(key))?'native_specialist':'local_flow';
        final op = <String, dynamic>{
          'id': key, 'module': name, 'title': r[0],
          'receiverModule': r[1], 'receiverOperation':receiver, 'route':route, 'type': r[2], 'output': r[3],
          'when': row[1], 'skip': row[2]
        };
        operations[key] = op;
        opRows.add({'id': key, 'action': r[0], 'type': r[2],
          'output': r[3], 'receiverModule': r[1], 'receiverOperation':receiver,'route':route});
      }
      moduleRows.add({'id': id, 'name': name, 'when': row[1],
        'skip': row[2], 'operations': opRows});
      if (id == 64) break;
    }
    if (operations.length != 291 || moduleRows.length != 61) {
      throw const FormatException('Incomplete bundled operation catalogue');
    }
    // Existing reserved entries are discoverable as placeholders only.
    moduleRows.addAll([
      {'id': 19, 'name': '中国传统文化与哲学思想', 'reserved': true},
      {'id': 20, 'name': '西方文化与哲学思想', 'reserved': true},
      {'id': 21, 'name': '心理学', 'reserved': true},
    ]);
    moduleRows.sort((a,b) => (a['id'] as int).compareTo(b['id'] as int));
    final graph=graphSource.isEmpty?<String,dynamic>{}:jsonDecode(graphSource) as Document;
    if(graph.isNotEmpty){
      final nodes=graph['operations'] as Document;
      final modules=graph['modules'] as Document;
      if(nodes.length!=operations.length||!operations.keys.every(nodes.containsKey)||
          modules.length!=63||!List.generate(63,(i)=>(i+1).toString()).every(modules.containsKey)){
        throw const FormatException('Capability graph and operation catalogue disagree');
      }
      for(final row in nodes.values){
        if(row is! List||row.length!=6||row[1] is! List||
            !(row[1] as List).every((id)=>operations.containsKey(id))){
          throw const FormatException('Invalid capability relationship');
        }
      }
    }
    return CapabilityAdviceCatalog._(moduleRows, operations,graph);
  }

  /// Full ranked search scope plus explicit similarity edges. Repeated inputs
  /// and outputs are factored by family to keep the prompt practical.
  String graphPrompt(){
    if(graph.isEmpty)return '';
    final nodes=graph['operations'] as Document;
    final families=<String,Document>{};
    for(final e in nodes.entries){
      final row=e.value as List;
      final family=families.putIfAbsent(row[0] as String,()=>{'input':row[2],'output':row[3],'members':<String,Document>{}});
      final specific=(row[4] as String).split('本操作专属触发：').last;
      (family['members'] as Map<String,Document>)[e.key]={
        'similar':row[1],'specific':specific,'implementation':row[5]};

    }
    return '''全模块覆盖图（63入口，静态控件候选数不代表已核实操作）：
${jsonEncode(graph['modules'])}
能力族网络：每项成员有相似操作ID、专属触发与交付，以及实际实现边界。不要把代理流程说成已接入原生模块。
${jsonEncode(families)}''';

  }

  String prompt() => '''
下面是App当前内置63个既有模块及知行本体的静态业务功能目录（不含用户隐私数据）。
模块条件、跳过条件、具体操作ID、精确接收操作、交接输出均为候选；native_specialist 是既有专项入口而非全部数据库读写完成，local_flow 是既有本地处理流程（原专业能力仍待逐项核实）；goal.* 是回到当前行动或停止。未列明或预留功能不可假装可调用。
比较时尤其保留这些同族能力的边界，而不是认为它们相互替代：
1自主决定（自主/胜任/联结）与11第二念（冲突动机）、12MI（准备度）、51意志之镜（本人取舍）。
8WOOP（触发-反应预案）、9行动心理（完整执行安排）、25意志实验室（启动训练）、48目标导师（缩步或换路）。
实际原生专项另有 ${jsonEncode(problemTree)}，它不同于编号37.1的OneNote。问题树37.tree核查现实必要前提，未来军师49.2判断关键假设；真实资格、资源和机会不能被心理练习替代。
2边界教练（责任与范围）、3边界练习（表达与演练）、39电影角色（模拟情境）。
29压力恢复（负荷）、10ACT（接纳并选择价值行动）、59生理赋能（自选恢复）。
33信念工坊（实验）、47信念导师（证据）、53照见（封存预测）、16认知一致性（承诺与行为之差）。
32失败完美主义（针对性恢复与练习）、42失败复盘（同一次事实记录）、35改变实验室（改变变量后复测）。
22行为观察（现实事实）、40自我证据（限制自我判断）、46证据成长（对照实际结果）、知行64（最终验收）。
36概念实践（动作拆解）、54知行树与课程（按需选择思想方法），媒体、量表和日记等为可选而非每步必用。
${jsonEncode(modules)}
${graphPrompt()}
''';

  /// Only allow known operation IDs. Never accept a model-supplied URL,
  /// command, module name, database write, or fabricated operation.
  List<Document> parseRecommendations(dynamic input) {
    if (input is! List) return [];
    final output = <Document>[];
    final seen = <String>{};
    String value(Document row, String k) {
      final data = row[k];
      if (data is! String) return '';
      final t = data.trim();
      return t.length <= 500 ? t : t.substring(0, 500);
    }
    for (final row in input.whereType<Document>()) {
      final id = value(row, 'operationId');
      if (operationFor(id)==null || seen.contains(id)) continue;
      final alternative = value(row, 'alternativeId');
      final phase = value(row, 'phase');
      final risk = value(row, 'problem');
      final condition = value(row, 'condition');
      final reason = value(row, 'reason');
      final difference = value(row, 'difference');
      final next = value(row, 'next');
      if (!const {'current','possible'}.contains(phase) ||
          [risk,condition,reason,difference,next].any((x)=>x.isEmpty)) continue;
      if (alternative.isNotEmpty &&
          (operationFor(alternative)==null || alternative == id)) continue;
      seen.add(id);
      output.add({'operationId':id,'alternativeId':alternative,
        'phase':phase,'problem':risk,'condition':condition,
        'reason':reason,'difference':difference,'next':next});
      if (output.length == 5) break;
    }
    return output;
  }
}
