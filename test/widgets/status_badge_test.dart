import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/status_badge.dart';

void main() {
  testWidgets('success 渲染勾号', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatusBadge(variant: StatusBadgeVariant.success, label: '成功'),
      ),
    ));
    expect(find.text('成功'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('error 渲染叉号', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatusBadge(variant: StatusBadgeVariant.error, label: '失败'),
      ),
    ));
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });

  testWidgets('running/stopped 渲染对应图标', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Column(children: [
        StatusBadge(variant: StatusBadgeVariant.running, label: '运行中'),
        StatusBadge(variant: StatusBadgeVariant.stopped, label: '已停止'),
      ])),
    ));
    expect(find.byIcon(Icons.autorenew), findsOneWidget);
    expect(find.byIcon(Icons.power_settings_new), findsOneWidget);
  });
}
