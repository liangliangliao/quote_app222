import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quote_app/shame_transform/shame_transform_dao.dart';
import 'package:quote_app/shame_transform/shame_transform_home_page.dart';
import 'package:quote_app/shame_transform/shame_transform_models.dart';

class _ShameDao extends ShameTransformDao {
  @override
  Future<List<ShameEvent>> listEvents({int? limit}) async => [];

  @override
  Future<List<EvidenceItem>> listEvidence() async => [];

  @override
  Future<Map<String, int>> weeklyMetrics() async => {};

  @override
  Future<Map<String, int>> compassMetrics({int days = 7}) async => {};

  @override
  Future<List<SelfMapDimension>> selfMap() async => const [
        SelfMapDimension(
          name: '能力自我',
          eventCount: 1,
          evidenceCount: 1,
          commonCompass: '退缩',
          oldScript: '我做不到',
          newScript: '先尝试一次',
          latestPride: '我完成了第一次尝试',
        ),
      ];
}

void main() {
  testWidgets('self map is accessible from the existing archive menu',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ShameTransformHomePage(dao: _ShameDao()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('更多档案'));
    await tester.pumpAndSettle();
    final route = find.text('长期自我图谱');
    await tester.ensureVisible(route);
    await tester.tap(route);
    await tester.pumpAndSettle();
    expect(find.byType(ShameSelfMapPage), findsOneWidget);
    expect(find.text('能力自我'), findsOneWidget);
    expect(find.text('成长等级 2/5 · 1 条真实骄傲'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
