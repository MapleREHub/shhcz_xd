import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../widgets/info_card.dart';
import '../widgets/key_value.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/session_card.dart';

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
        child: ResponsivePageBody(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 32),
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
                SessionCard(
                  session: _session,
                  loading: _refreshing,
                  expectedDeviceId: _seatDeviceId,
                ),
                _bonusCard(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _seatCard(BuildContext context) {
    return InfoCard(
      icon: Icons.event_seat,
      title: '座椅信息',
      loading: _refreshing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyValue(key: '名称', value: widget.seat.name),
          KeyValue(key: '设备号', value: _seatDeviceId.isEmpty ? '-' : _seatDeviceId),
          KeyValue(key: 'dac', value: widget.seat.dac),
        ],
      ),
    );
  }

  Widget _bonusCard(BuildContext context) {
    final bonus = _bonus;
    if (bonus == null) return const SizedBox.shrink();
    return InfoCard(
      icon: Icons.card_giftcard,
      title: '账户与充电奖励',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyValue(key: '昵称', value: bonus.nickName.isEmpty ? '-' : bonus.nickName),
          KeyValue(key: '今日已领', value: bonus.dayText),
          KeyValue(key: '本周已领', value: bonus.weekText),
          KeyValue(key: '本月已领', value: bonus.monthText),
          KeyValue(key: '金币', value: '${bonus.coins}'),
          KeyValue(key: '已完成任务', value: '${bonus.finishTaskCount}'),
        ],
      ),
    );
  }
}
