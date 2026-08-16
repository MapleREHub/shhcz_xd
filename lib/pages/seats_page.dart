import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../state/settings_controller.dart';
import '../widgets/info_card.dart';
import 'scan_page.dart';
import 'seat_detail_page.dart';

/// 座椅页：列表、添加（手动/扫码）、设为当前、删除。
class SeatsPage extends StatelessWidget {
  const SeatsPage({super.key, required this.services});

  final AppServices services;

  Future<void> _addSeatDialog(BuildContext context, {String dac = ''}) async {
    final nameCtrl = TextEditingController();
    final dacCtrl = TextEditingController(text: dac);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加座椅'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: dacCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'dac / 二维码链接',
                hintText: '粘贴二维码链接或 SHANGHAIRAILWAY- 开头的 dac',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final parsed = parseDac(dacCtrl.text);
    final name = nameCtrl.text.trim();
    if (parsed == null || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名称不能为空，且 dac/链接 无法解析')),
      );
      return;
    }
    await services.seatStore.addSeat(name: name, dac: parsed);
  }

  Future<void> _scanAndAdd(BuildContext context) async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScanPage()),
    );
    if (raw == null || !context.mounted) return;
    final dac = parseDac(raw);
    if (dac == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('二维码内容无法解析为座椅 dac')),
      );
      return;
    }
    await _addSeatDialog(context, dac: dac);
  }

  @override
  Widget build(BuildContext context) {
    final store = services.seatStore;
    final isMobile = SettingsController.isMobile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('座椅'),
        actions: [
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: '扫码添加',
              onPressed: () => _scanAndAdd(context),
            ),
          if (context.isWide && !isMobile)
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('手动添加'),
              onPressed: () => _addSeatDialog(context),
            )
          else
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: '手动添加',
              onPressed: () => _addSeatDialog(context),
            ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final cards = <Widget>[
            if (!isMobile)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('桌面端不支持扫码，请手动粘贴二维码链接，会自动解析出座椅 dac。'),
                      ),
                    ],
                  ),
                ),
              ),
            for (final seat in store.seats)
              InfoCard(
                icon: store.currentSeatId == seat.id
                    ? Icons.check_circle
                    : Icons.event_seat_outlined,
                title: seat.name,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (store.currentSeatId != seat.id)
                      TextButton(
                        onPressed: () => store.setCurrent(seat.id),
                        child: const Text('设为当前'),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: store.currentSeatId == seat.id
                          ? '当前座椅不可删除'
                          : '删除',
                      onPressed:
                          store.currentSeatId == seat.id ||
                                  store.seats.length <= 1
                              ? null
                              : () => store.removeSeat(seat.id),
                    ),
                  ],
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          SeatDetailPage(services: services, seat: seat),
                    ),
                  ),
                  child: Text(
                    seat.dac,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ];
          if (context.isWide) {
            return GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 3.2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              padding: const EdgeInsets.all(16),
              children: cards,
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: cards,
          );
        },
      ),
    );
  }
}
