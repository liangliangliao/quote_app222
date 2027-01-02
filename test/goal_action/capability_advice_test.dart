import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/goal_action/capability_advice.dart';

void main() {
  final catalog = CapabilityAdviceCatalog.parse(
      File('assets/goal_action/pathways.js').readAsStringSync(),
      handoffSource: File('assets/goal_action/handoff.js').readAsStringSync(),
      graphSource: File('assets/goal_action/capability_graph.json').readAsStringSync());
  test('bundled catalogue exposes 63 preserved modules, plus coordinator', () {
    expect(catalog.modules, hasLength(64));
    expect(catalog.graph['operations'], hasLength(291));
    expect(catalog.graph['modules'], hasLength(63));
    expect(catalog.graphPrompt(),contains('36.2'));
    expect(catalog.graphPrompt(),contains('本操作专属交付'));
    expect(catalog.graphPrompt(),contains('明确想做，但能预见具体阻碍'));
    expect(catalog.graphPrompt(),contains('已经决定，行动临近却启动不了'));
    expect(catalog.operationFor('37.tree')?['title'],'核实必要前提');
    expect(catalog.operationFor('37.1')?['title'],'OneNote · 选取已同步笔记');
    expect(catalog.operations, hasLength(291));
    expect(catalog.modules.where((m)=>m['reserved']==true), hasLength(3));
    expect(catalog.operations['36.2']?['title'], '形成行为步骤');
    expect(catalog.operations['36.2']?['receiverOperation'],'9.2');
    expect(catalog.operations['36.2']?['route'],'native_specialist');
    expect(catalog.operations['49.2']?['title'], '核验关键假设');
  });
  test('AI cannot invent operations, command or fake fallback', () {
    final row = <String,dynamic>{
      'operationId':'36.2', 'alternativeId':'26.3', 'phase':'current',
      'problem':'不会完成用例','condition':'当前缺技能，不是缺资格',
      'reason':'需要具体拆解','difference':'情境训练与实际步骤拆解不同',
      'next':'亲自写出一个测试步骤','command':'delete:anything',
    };
    final choices=catalog.parseRecommendations([
      row,
      {...row,'operationId':'999.1'},
      {...row,'alternativeId':'999.1'},
      row,
      {...row,'operationId':'49.2','alternativeId':'49.2'},
      {...row,'operationId':'49.2','alternativeId':'','phase':'possible'},
      {...row,'operationId':'48.5','phase':'unknown'},
    ]);
    expect(choices.map((r)=>r['operationId']),['36.2','49.2']);
    expect(choices.first.containsKey('command'),isFalse);
    expect(choices.last['phase'],'possible');
    final prerequisite=catalog.parseRecommendations([
      {...row,'operationId':'37.tree','alternativeId':'49.2'}
    ]);
    expect(prerequisite.single['operationId'],'37.tree');
  });
  test('incomplete registry fails clearly rather than claiming full catalogue', (){
    expect(()=>CapabilityAdviceCatalog.parse(' const catalogue={\n // Rank by an explicit difficulty'),throwsFormatException);
  });
}
