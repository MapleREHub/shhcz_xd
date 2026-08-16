import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/stat_tile.dart';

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
      body: ResponsivePageBody(
        child: AnimatedBuilder(
          animation: store,
          builder: (context, _) {
            final entries = store.entries;
            final stats = <Widget>[
              StatTile(
                label: '总调用',
                value: '${store.totalCount}',
                icon: Icons.functions,
              ),
              StatTile(
                label: '成功',
                value: '${store.successCount}',
                icon: Icons.check_circle_outline,
              ),
              StatTile(
                label: '失败',
                value: '${store.failCount}',
                icon: Icons.error_outline,
              ),
              StatTile(
                label: '累计延长',
                value: '${store.totalMinutes} 分钟',
                icon: Icons.timelapse,
              ),
              StatTile(
                label: '今日次数',
                value: '${store.todayCount}',
                icon: Icons.today,
              ),
            ];
            if (context.isWide) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: TwoColumn(
                  left: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(spacing: 12, runSpacing: 12, children: stats),
                    ),
                  ),
                  right: Card(
                    child: ListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: Text(
                            '历史记录（最近 ${entries.length} 条）',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (entries.isEmpty)
                          const EmptyState(
                            icon: Icons.history,
                            title: '暂无记录',
                            subtitle: '续电与拉取任务的每次调用都会记录在这里',
                          )
                        else
                          for (final e in entries)
                            ListTile(
                              leading: Icon(
                                e.success ? Icons.check_circle : Icons.cancel,
                                color: e.success
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.error,
                              ),
                              title: Text(e.action),
                              subtitle: Text(
                                '${formatDateTime(e.time)}\n${e.detail}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              isThreeLine: true,
                            ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 32),
              itemCount: entries.isEmpty ? 3 : 2 + entries.length,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(spacing: 12, runSpacing: 12, children: stats),
                    ),
                  );
                }
                if (i == 1) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                    child: Text(
                      '历史记录（最近 ${entries.length} 条）',
                      style: Theme.of(context).textTheme.titleMedium,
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
                      color: e.success
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.error,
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
      ),
    );
  }
}
