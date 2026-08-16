import 'package:flutter/material.dart';

enum StatusBadgeVariant { success, error, running, stopped }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.variant,
    required this.label,
    this.large = false,
  });

  final StatusBadgeVariant variant;
  final String label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, IconData icon) = switch (variant) {
      StatusBadgeVariant.success => (
          scheme.primary.withValues(alpha: 0.15),
          scheme.primary,
          Icons.check_circle,
        ),
      StatusBadgeVariant.error => (
          scheme.error.withValues(alpha: 0.15),
          scheme.error,
          Icons.cancel,
        ),
      StatusBadgeVariant.running => (
          scheme.primary.withValues(alpha: 0.15),
          scheme.primary,
          Icons.autorenew,
        ),
      StatusBadgeVariant.stopped => (
          scheme.onSurfaceVariant.withValues(alpha: 0.15),
          scheme.onSurfaceVariant,
          Icons.power_settings_new,
        ),
    };
    final padH = large ? 14.0 : 10.0;
    final padV = large ? 6.0 : 4.0;
    final iconSize = large ? 18.0 : 14.0;
    final fontSize = large ? 14.0 : 12.0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }
}
