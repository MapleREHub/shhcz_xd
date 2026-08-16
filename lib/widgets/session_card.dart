import 'package:flutter/material.dart';

import '../core/layout.dart';
import '../core/models.dart';
import '../core/utils.dart';
import 'empty_state.dart';
import 'info_card.dart';
import 'key_value.dart';

/// 充电会话卡片：状态页与座椅详情页共享。
class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    this.error,
    this.loading = false,
    this.expectedDeviceId,
  });

  final ChargeSession? session;
  final String? error;
  final bool loading;
  final String? expectedDeviceId;

  @override
  Widget build(BuildContext context) {
    final session = this.session;
    final showMismatch = session != null &&
        (expectedDeviceId?.isNotEmpty ?? false) &&
        session.deviceId != expectedDeviceId;

    return InfoCard(
      icon: Icons.charging_station,
      title: '当前充电会话',
      loading: loading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null)
            Text(
              '查询失败：$error',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else if (session == null && !loading)
            const EmptyState(
              icon: Icons.power_off,
              title: '当前没有进行中的充电会话',
              subtitle: '扫码开始充电后，这里会显示设备与到期时间',
              compact: true,
            )
          else if (session != null) ...[
            if (showMismatch)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '注意：会话设备 ${session.deviceId} 与本座椅不一致，'
                  '当前令牌可能属于其他座椅',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (context.isWide) _bigCountdown(context, session),
            KeyValue(
                key: '设备',
                value: session.deviceName.isEmpty ? '-' : session.deviceName),
            KeyValue(
                key: '设备编号',
                value: session.deviceId.isEmpty ? '-' : session.deviceId,
                mono: true),
            KeyValue(
                key: '位置',
                value: session.location.isEmpty ? '-' : session.location),
            KeyValue(
                key: '商户',
                value: session.tenantName.isEmpty ? '-' : session.tenantName),
            KeyValue(
              key: '到期时间',
              value: session.expireTime == null
                  ? '-'
                  : formatDateTime(session.expireTime!),
            ),
            KeyValue(
                key: '剩余', value: '${session.remainingMinutes} 分钟', mono: true),
            KeyValue(key: '充电次数', value: '${session.chargeCount}'),
            KeyValue(key: '充电时长', value: '${session.chargeDuration} 分钟'),
            KeyValue(key: '状态', value: session.charging ? '充电中' : '未充电'),
          ],
        ],
      ),
    );
  }

  Widget _bigCountdown(BuildContext context, ChargeSession s) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          children: [
            Text('剩余充电时间', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              formatRemaining(s.remainingSeconds),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color:
                        s.remainingSeconds > 0 ? scheme.primary : scheme.error,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
