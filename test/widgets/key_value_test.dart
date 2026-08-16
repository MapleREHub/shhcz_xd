import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/key_value.dart';

Widget _wrap(Widget child, {double width = 360}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: Material(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('KeyValue 渲染键与值', (tester) async {
    await tester.pumpWidget(_wrap(const KeyValue(key: '设备', value: 'ARM8')));
    expect(find.text('设备'), findsOneWidget);
    expect(find.text('ARM8'), findsOneWidget);
  });

  testWidgets('KeyValue mono=true 时启用 tabularFigures', (tester) async {
    await tester.pumpWidget(_wrap(const KeyValue(key: '剩余', value: '00:30', mono: true)));
    final text = tester.widget<Text>(find.text('00:30'));
    expect(text.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
  });
}