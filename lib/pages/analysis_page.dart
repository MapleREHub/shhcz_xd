import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';

/// 分析页：统计卡片 + 历史记录列表 + 清空。
class AnalysisPage extends StatelessWidget {
  const AnalysisPage({super.key, required this.services});

  final AppServices services;

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空历史记录'),
        content: const Text('确定要清空全部历史记录吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await services.logStore.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = services.logStore;
    return Scaffold(
      appBar: AppBar(
        title: const Text('分析'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: '清空',
            onPressed: () => _confirmClear(context),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final entries = store.entries;
          final itemCount = entries.isEmpty ? 3 : 2 + entries.length;
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: itemCount,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _stat(context, '总调用', '${store.totalCount}',
                            Icons.functions),
                        _stat(context, '成功', '${store.successCount}',
                            Icons.check_circle_outline, Colors.green),
                        _stat(context, '失败', '${store.failCount}',
                            Icons.error_outline, Colors.red),
                        _stat(context, '累计延长', '${store.totalMinutes} 分钟',
                            Icons.timelapse),
                        _stat(context, '今日次数', '${store.todayCount}',
                            Icons.today),
                      ],
                    ),
                  ),
                );
              }
              if (i == 1) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                  child: Text(
                    '历史记录（最近 ${entries.length} 条）',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }
              if (entries.isEmpty) {
                return const Card(
                  child: EmptyState(
                    icon: Icons.history,
                    title: '暂无记录',
                    subtitle: '续电与拉取任务的每次调用都会记录在这里',
                  ),
                );
              }
              final e = entries[i - 2];
              return Card(
                child: ListTile(
                  leading: Icon(
                    e.success ? Icons.check_circle : Icons.cancel,
                    color: e.success ? Colors.green : Colors.red,
                  ),
                  title: Text(e.action),
                  subtitle: Text(
                    '${formatDateTime(e.time)}\n${e.detail}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value, IconData icon,
      [Color? color]) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (color ?? Theme.of(context).colorScheme.primary)
            .withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
