import 'package:flutter/material.dart';
import '../core/layout.dart';

/// 键值行；宽屏下 key 列宽自动放大，窄屏紧凑。
class KeyValue extends StatelessWidget {
  // ignore: use_key_in_widget_constructors
  const KeyValue({
    required String key,
    required this.value,
    this.mono = false,
  }) : _key = key;

  final String _key;
  final String value;
  final bool mono;

  double _keyWidth(BuildContext context) {
    if (context.isWide) return 96;
    if (context.isMedium) return 76;
    return 64;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _keyWidth(context),
            child: Text(
              _key,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: mono
                  ? const TextStyle(fontFeatures: [FontFeature.tabularFigures()])
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}