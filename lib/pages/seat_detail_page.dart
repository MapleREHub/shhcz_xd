import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/utils.dart';

/// 座椅详情页：查询当前令牌下的充电会话（剩余充电时间等）与账户奖励信息。
///
/// 注意：云端接口按令牌（账号）查询而非按座椅，若令牌对应的设备与
/// 本座椅不一致，会在会话卡片中提示。
class SeatDetailPage extends StatefulWidget {
  const SeatDetailPage({super.key, required this.services, required this.seat});

  final AppServices services;
  final Seat seat;

  @override
  State<SeatDetailPage> createState() => _SeatDetailPageState();
}

class _SeatDetailPageState extends State<SeatDetailPage> {
  Timer? _ticker;
  ChargeSession? _session;
  BonusCoinsInfo? _bonus;
  String? _error;
  bool _loaded = false;
  bool _refreshing = false;

  /// 从 dac 中解析设备号，如 SHANGHAIRAILWAY-ARM8-351702910060314-0-0-xxx。
  String get _seatDeviceId {
    final parts = widget.seat.dac.split('-');
    return parts.length >= 3 ? parts[2] : '';
  }

  @override
  void initState() {
    super.initState();
    // 每秒刷新剩余时间倒计时
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final s = widget.services;
    if (_refreshing) return;
    _refreshing = true;
    setState(() => _error = null);
    if (s.tokenStore.isValid) {
      try {
        final results = await Future.wait([
          s.api.activeSession(s.tokenStore.token!),
          s.api.taskBonusCoins(s.tokenStore.token!),
        ]);
        _session = results[0] as ChargeSession?;
        _bonus = results[1] as BonusCoinsInfo;
      } on ApiException catch (e) {
        _error = '$e';
      }
    } else {
      _session = null;
      _bonus = null;
    }
    _loaded = true;
    _refreshing = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.seat.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新',
            onPressed: _refresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _seatCard(context),
            if (!widget.services.tokenStore.isValid)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('令牌无效或已过期，无法查询，请先到状态页填写令牌'),
                ),
              )
            else if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('查询失败：$_error',
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              )
            else if (!_loaded)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _sessionCard(context),
              _bonusCard(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _seatCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_seat),
                const SizedBox(width: 8),
                Text('座椅信息', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                if (_refreshing)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _kv(context, '名称', widget.seat.name),
            _kv(context, '设备号', _seatDeviceId.isEmpty ? '-' : _seatDeviceId),
            _kv(context, 'dac', widget.seat.dac),
          ],
        ),
      ),
    );
  }

  Widget _sessionCard(BuildContext context) {
    final session = _session;
    final deviceId = _seatDeviceId;
    final isThisSeat = session != null &&
        deviceId.isNotEmpty &&
        session.deviceId == deviceId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.charging_station),
                const SizedBox(width: 8),
                Text('充电会话', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            if (session == null)
              const Text('当前令牌下没有进行中的充电会话')
            else ...[
              if (!isThisSeat && deviceId.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '注意：会话设备 ${session.deviceId} 与本座椅不一致，'
                    '当前令牌可能属于其他座椅',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              Center(
                child: Column(
                  children: [
                    Text('剩余充电时间',
                        style: Theme.of(context).textTheme.bodySmall),
                    Text(
                      formatRemaining(session.remainingSeconds),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ],
                            color: session.remainingSeconds > 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.error,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _kv(context, '状态', session.charging ? '充电中' : '未充电'),
              _kv(
                context,
                '到期时间',
                session.expireTime == null
                    ? '-'
                    : formatDateTime(session.expireTime!),
              ),
              _kv(context, '已充时长', '${session.chargeTime} 分钟'),
              _kv(context, '总时长', '${session.chargeDuration} 分钟'),
              _kv(context, '充电次数', '${session.chargeCount}'),
              _kv(context, '设备',
                  '${session.deviceName}（${session.deviceId}）'),
              _kv(context, '端口', '${session.port}'),
              _kv(context, '位置',
                  session.location.isEmpty ? '-' : session.location),
              _kv(context, '商户',
                  session.tenantName.isEmpty ? '-' : session.tenantName),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bonusCard(BuildContext context) {
    final bonus = _bonus;
    if (bonus == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.card_giftcard),
                const SizedBox(width: 8),
                Text('账户与充电奖励',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            _kv(context, '昵称', bonus.nickName.isEmpty ? '-' : bonus.nickName),
            _kv(context, '今日已领', bonus.dayText),
            _kv(context, '本周已领', bonus.weekText),
            _kv(context, '本月已领', bonus.monthText),
            _kv(context, '金币', '${bonus.coins}'),
            _kv(context, '已完成任务', '${bonus.finishTaskCount}'),
          ],
        ),
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(k,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          Expanded(child: Text(v)),
        ],
      ),
    );
  }
}
