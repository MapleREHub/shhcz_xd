import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/core/models.dart';
import 'package:shhcz_xd/widgets/session_card.dart';

ChargeSession _session({
  required String deviceName,
  required String deviceId,
  String location = '',
  String tenantName = '',
  num port = 1,
  DateTime? expireTime,
  num chargeCount = 0,
  num chargeTime = 0,
  num chargeDuration = 0,
  bool charging = false,
}) {
  return ChargeSession(
    id: 'S1',
    createAt: null,
    expireTime: expireTime,
    charging: charging,
    chargeTime: chargeTime,
    chargeCount: chargeCount,
    chargeDuration: chargeDuration,
    tenantName: tenantName,
    deviceId: deviceId,
    deviceName: deviceName,
    location: location,
    port: port,
    isAdd: false,
  );
}

void main() {
  testWidgets('SessionCard loading=true 显示 spinner', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SessionCard(session: null, loading: true)),
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SessionCard session=null 且无 loading 渲染空态', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SessionCard(session: null)),
    ));
    expect(find.textContaining('当前没有进行中的充电会话'), findsOneWidget);
  });

  testWidgets('SessionCard session 非空渲染字段', (tester) async {
    final s = _session(
      deviceName: 'ARM8',
      deviceId: 'D1',
      location: '上海站',
      expireTime: DateTime.now().add(const Duration(minutes: 30)),
      chargeCount: 1,
      chargeTime: 10,
      chargeDuration: 60,
      charging: true,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SessionCard(session: s)),
    ));
    expect(find.text('ARM8'), findsOneWidget);
    expect(find.text('上海站'), findsOneWidget);
    expect(find.text('D1'), findsOneWidget);
    expect(find.text('充电中'), findsOneWidget);
  });

  testWidgets('SessionCard 设备不一致时显示警告', (tester) async {
    final s = _session(deviceName: 'ARM9', deviceId: 'OTHER');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SessionCard(session: s, expectedDeviceId: 'D1'),
      ),
    ));
    expect(find.textContaining('不一致'), findsOneWidget);
  });
}
