import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/utils.dart';
import '../widgets/empty_state.dart';

/// 续电页：选座椅、拉任务、单次延长、自动续电循环、实时日志。
class ExtendPage extends StatefulWidget {
  const ExtendPage({super.key, required this.services});

  final AppServices services;

  @override
  State<ExtendPage> createState() => _ExtendPageState();
}

class _ExtendPageState extends State<ExtendPage> {
  late final TextEditingController _delayCtrl;
  late final TextEditingController _countCtrl;
  late final TextEditingController _intervalCtrl;
  bool _infinite = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final settings = widget.services.settings;
    _delayCtrl = TextEditingController(text: '${settings.defaultDelayTime}');
    _countCtrl = TextEditingController(text: '${settings.defaultCount}');
    _intervalCtrl = TextEditingController(text: '${settings.defaultInterval}');
  }

  @override
  void dispose() {
    _delayCtrl.dispose();
    _countCtrl.dispose();
    _intervalCtrl.dispose();
    super.dispose();
  }

  int _readInt(TextEditingController c, int fallback) {
    final v = int.tryParse(c.text.trim());
    return v != null && v > 0 ? v : fallback;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget get _busySpinner => const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    return Scaffold(
      appBar: AppBar(title: const Text('续电')),
      body: AnimatedBuilder(
        animation:
            Listenable.merge([s.engine, s.seatStore, s.logStore, s.settings]),
        builder: (context, _) {
          final engine = s.engine;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _seatCard(context),
              _taskCard(context),
              _autoCard(context, engine),
              _logCard(context),
            ],
          );
        },
      ),
    );
  }

  Widget _seatCard(BuildContext context) {
    final s = widget.services;
    final seats = s.seatStore.seats;
    final current = s.seatStore.current;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('当前座椅', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: current?.id,
              decoration: const InputDecoration(labelText: '选择座椅'),
              items: [
                for (final seat in seats)
                  DropdownMenuItem(value: seat.id, child: Text(seat.name)),
              ],
              onChanged: (id) {
                if (id != null) s.seatStore.setCurrent(id);
              },
            ),
            if (current != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  current.dac,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _taskCard(BuildContext context) {
    final s = widget.services;
    final engine = s.engine;
    final task = engine.currentTask;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('延时任务', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (task != null)
              Text('taskId: ${task.taskId} · ${task.planName} · '
                  '${task.bonusCount}${task.bonusUnit}')
            else
              const Text('尚未拉取任务'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _run(engine.pullTask),
                  icon: _busy ? _busySpinner : const Icon(Icons.download),
                  label: const Text('拉取任务'),
                ),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _delayCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'delayTime（分钟）',
                      isDense: true,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(() => engine.extendOnce(
                          delayMinutes:
                              _readInt(_delayCtrl, s.settings.defaultDelayTime))),
                  icon: _busy ? _busySpinner : const Icon(Icons.add_alarm),
                  label: const Text('延长一次'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _autoCard(BuildContext context, dynamic engine) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('自动续电', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _countCtrl,
                    keyboardType: TextInputType.number,
                    enabled: !_infinite,
                    decoration: const InputDecoration(
                      labelText: '次数',
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _intervalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '间隔（秒）',
                      isDense: true,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _infinite,
                      onChanged: (v) => setState(() => _infinite = v),
                    ),
                    const Text('无限循环'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: engine.running || _busy
                      ? null
                      : () => _run(() => engine.start(
                            delayMinutes: _readInt(
                                _delayCtrl,
                                widget.services.settings.defaultDelayTime),
                            intervalSecs: _readInt(_intervalCtrl,
                                widget.services.settings.defaultInterval),
                            count: _readInt(
                                _countCtrl, widget.services.settings.defaultCount),
                            infiniteLoop: _infinite,
                          )),
                  icon: _busy ? _busySpinner : const Icon(Icons.play_arrow),
                  label: const Text('开始'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: engine.running ? () => engine.stop() : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('停止'),
                ),
                const Spacer(),
                if (engine.running)
                  Text(
                    engine.infinite
                        ? '已完成 ${engine.completedCount} 次'
                        : '${engine.completedCount}/${engine.targetCount} 次',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _logCard(BuildContext context) {
    final logs = widget.services.logStore.entries;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('运行日志', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (logs.isEmpty)
              const EmptyState(
                icon: Icons.terminal,
                title: '暂无日志',
                subtitle: '拉取任务或延长后，每次调用结果会实时显示在这里',
                compact: true,
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: logs.length,
                  itemBuilder: (context, i) {
                    final e = logs[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            e.success
                                ? Icons.check_circle
                                : Icons.cancel,
                            size: 16,
                            color: e.success ? Colors.green : Colors.red,
                          ),
                          const SizedBox(width: 6),
                          Text(formatTime(e.time),
                              style:
                                  Theme.of(context).textTheme.bodySmall),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '[${e.action}] ${e.detail}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
