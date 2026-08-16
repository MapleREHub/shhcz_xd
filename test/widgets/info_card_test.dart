import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/widgets/info_card.dart';

void main() {
  testWidgets('InfoCard 渲染标题和子内容', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '当前充电会话',
          child: const Text('hello body'),
        ),
      ),
    ));
    expect(find.text('当前充电会话'), findsOneWidget);
    expect(find.text('hello body'), findsOneWidget);
    expect(find.byIcon(Icons.bolt), findsOneWidget);
  });

  testWidgets('InfoCard loading=true 时显示右上角 spinner', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '会话',
          loading: true,
          child: const SizedBox(),
        ),
      ),
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('InfoCard 接受 trailing', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InfoCard(
          icon: Icons.bolt,
          title: '会话',
          trailing: const Text('extra'),
          child: const SizedBox(),
        ),
      ),
    ));
    expect(find.text('extra'), findsOneWidget);
  });
}
