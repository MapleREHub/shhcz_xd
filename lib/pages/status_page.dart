import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/api.dart';
import '../core/layout.dart';
import '../core/models.dart';
import '../core/utils.dart';
import '../widgets/info_card.dart';
import '../widgets/key_value.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/session_card.dart';
import '../widgets/status_badge.dart';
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
    _refreshing = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    return Scaffold(
      appBar: AppBar(
        title: const Text('状态'),
        toolbarHeight: context.isWide ? 60 : null,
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
          child: AnimatedBuilder(
            animation: Listenable.merge([s.tokenStore, s.engine]),
            builder: (context, _) {
              if (context.isWide) {
                return _buildGrid(context);
              }
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  _tokenCard(context),
                  SessionCard(
                    session: _session,
                    error: _sessionError,
                    loading: _refreshing,
                  ),
                  _taskCard(context),
                  _engineCard(context),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _tokenCard(context),
        SessionCard(
          session: _session,
          error: _sessionError,
          loading: _refreshing,
        ),
        _taskCard(context),
        _engineCard(context),
      ],
    );
  }

  Widget _tokenCard(BuildContext context) {
    final s = widget.services;
    final token = s.tokenStore;
    final valid = token.isValid;
    return InfoCard(
      icon: valid ? Icons.verified_user : Icons.gpp_bad,
      title: '令牌状态',
      trailing: !valid
          ? FilledButton.tonal(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TokenPage(services: s),
                ),
              ),
              child: const Text('去填写'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                variant:
                    valid ? StatusBadgeVariant.success : StatusBadgeVariant.error,
                label: !token.hasToken
                    ? '未填写令牌'
                    : valid
                        ? '令牌有效'
                        : '令牌已过期',
              ),
            ],
          ),
          if (token.hasToken) ...[
            const SizedBox(height: 8),
            KeyValue(
              key: '剩余时间',
              value: formatRemaining(token.remainingSeconds),
              mono: true,
            ),
            if (token.openId != null && token.openId!.isNotEmpty)
              KeyValue(key: 'openId', value: token.openId!),
          ],
        ],
      ),
    );
  }

  Widget _taskCard(BuildContext context) {
    final task = widget.services.engine.currentTask;
    return InfoCard(
      icon: Icons.task_alt,
      title: '当前延时任务',
      child: task == null
          ? const Text('尚未拉取任务，请到续电页拉取或刷新本页')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KeyValue(key: 'taskId', value: task.taskId, mono: true),
                KeyValue(key: '计划名', value: task.planName.isEmpty ? '-' : task.planName),
                KeyValue(key: '奖励', value: '${task.bonusCount} ${task.bonusUnit}'),
                KeyValue(key: '金币', value: '${task.coins}'),
                KeyValue(key: '已完成', value: task.taskComplete ? '是' : '否'),
              ],
            ),
    );
  }

  Widget _engineCard(BuildContext context) {
    final engine = widget.services.engine;
    return InfoCard(
      icon: Icons.autorenew,
      title: '自动续电',
      trailing: StatusBadge(
        variant: engine.running
            ? StatusBadgeVariant.running
            : StatusBadgeVariant.stopped,
        label: engine.running ? '运行中' : '已停止',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (engine.running) ...[
            KeyValue(key: '每次延长', value: '${engine.delayTime} 分钟'),
            KeyValue(key: '间隔', value: '${engine.intervalSeconds} 秒'),
            KeyValue(
              key: '进度',
              value: engine.infinite
                  ? '已完成 ${engine.completedCount} 次（无限循环）'
                  : '${engine.completedCount} / ${engine.targetCount} 次',
            ),
          ] else
            const Text('未在运行，可在续电页启动'),
          if (engine.lastError != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '最近错误：${engine.lastError}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}