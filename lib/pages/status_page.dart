import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';
import 'token_page.dart';

/// 状态页：token 状态、当前充电会话、当前任务、自动续电运行状态。
class StatusPage extends StatefulWidget {
  const StatusPage({super.key, required this.services});

  final AppServices services;

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  Timer? _ticker;
  ChargeSession? _session;
  bool _sessionLoaded = false;
  String? _sessionError;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    // 每秒刷新倒计时显示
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
    setState(() => _sessionError = null);
    if (s.tokenStore.isValid) {
      try {
        _session = await s.api.activeSession(s.tokenStore.token!);
      } on ApiException catch (e) {
        _sessionError = '$e';
      }
      // 顺带刷新任务（静默写日志）
      await s.engine.pullTask();
    } else {
      _session = null;
    }
    _sessionLoaded = true;
    _refreshing = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    return Scaffold(
      appBar: AppBar(
        title: const Text('状态'),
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
        child: AnimatedBuilder(
          animation: Listenable.merge([s.tokenStore, s.engine]),
          builder: (context, _) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _tokenCard(context),
                _sessionCard(context),
                _taskCard(context),
                _engineCard(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tokenCard(BuildContext context) {
    final s = widget.services;
    final token = s.tokenStore;
    final valid = token.isValid;
    final color = valid ? Colors.green : Theme.of(context).colorScheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(valid ? Icons.verified_user : Icons.gpp_bad, color: color),
                const SizedBox(width: 8),
                Text('令牌状态',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                if (!valid)
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TokenPage(services: s),
                      ),
                    ),
                    child: const Text('去填写'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              !token.hasToken
                  ? '未填写令牌'
                  : valid
                      ? '令牌有效'
                      : '令牌已过期',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            if (token.hasToken) ...[
              const SizedBox(height: 4),
              Text(
                '剩余时间：${formatRemaining(token.remainingSeconds)}',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (token.openId != null && token.openId!.isNotEmpty)
                Text('openId：${token.openId}',
                    style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sessionCard(BuildContext context) {
    final s = widget.services;
    final session = _session;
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
                Text('当前充电会话',
                    style: Theme.of(context).textTheme.titleMedium),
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
            if (!s.tokenStore.isValid)
              const Text('令牌无效，无法查询')
            else if (_sessionError != null)
              Text('查询失败：$_sessionError',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error))
            else if (!_sessionLoaded)
              const Text('加载中…')
            else if (session == null)
              const EmptyState(
                icon: Icons.power_off,
                title: '当前没有进行中的充电会话',
                subtitle: '扫码开始充电后，这里会显示设备与到期时间',
                compact: true,
              )
            else ...[
              _kv('设备', session.deviceName.isEmpty ? '-' : session.deviceName),
              _kv('位置', session.location.isEmpty ? '-' : session.location),
              _kv('商户', session.tenantName.isEmpty ? '-' : session.tenantName),
              _kv(
                '到期时间',
                session.expireTime == null
                    ? '-'
                    : formatDateTime(session.expireTime!),
              ),
              _kv('剩余', '${session.remainingMinutes} 分钟'),
              _kv('充电次数', '${session.chargeCount}'),
              _kv('充电时长', '${session.chargeDuration} 分钟'),
              _kv('状态', session.charging ? '充电中' : '未充电'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _taskCard(BuildContext context) {
    final task = widget.services.engine.currentTask;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.task_alt),
                const SizedBox(width: 8),
                Text('当前延时任务',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            if (task == null)
              const Text('尚未拉取任务，请到续电页拉取或刷新本页')
            else ...[
              _kv('taskId', task.taskId),
              _kv('计划名', task.planName.isEmpty ? '-' : task.planName),
              _kv('奖励', '${task.bonusCount} ${task.bonusUnit}'),
              _kv('金币', '${task.coins}'),
              _kv('已完成', task.taskComplete ? '是' : '否'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _engineCard(BuildContext context) {
    final engine = widget.services.engine;
    final running = engine.running;
    final color = running ? Colors.green : Colors.grey;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.autorenew, color: color),
                const SizedBox(width: 8),
                Text('自动续电',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    running ? '运行中' : '已停止',
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (running) ...[
              _kv('每次延长', '${engine.delayTime} 分钟'),
              _kv('间隔', '${engine.intervalSeconds} 秒'),
              _kv(
                '进度',
                engine.infinite
                    ? '已完成 ${engine.completedCount} 次（无限循环）'
                    : '${engine.completedCount} / ${engine.targetCount} 次',
              ),
            ] else
              const Text('未在运行，可在续电页启动'),
            if (engine.lastError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('最近错误：${engine.lastError}',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) {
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
