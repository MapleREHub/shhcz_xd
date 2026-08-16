import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/stat_tile.dart';

void main() {
  testWidgets('StatTile 渲染图标/值/标签', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: StatTile(
          label: '总调用',
          value: '42',
          icon: Icons.functions,
        ),
      ),
    ));
    expect(find.byIcon(Icons.functions), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('总调用'), findsOneWidget);
  });
}
