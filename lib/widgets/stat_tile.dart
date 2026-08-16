import 'package:flutter/material.dart';
import '../core/layout.dart';

/// 统计数字卡片；窄屏紧凑、宽屏放大。
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  double _minWidth(BuildContext context) =>
      context.isWide ? 180 : (context.isMedium ? 160 : 140);
  double _valueFontSize(BuildContext context) =>
      context.isWide ? 24 : (context.isMedium ? 20 : 18);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      width: _minWidth(context),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: _valueFontSize(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
