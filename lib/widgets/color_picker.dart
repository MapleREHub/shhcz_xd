import 'package:flutter/material.dart';

/// 自定义颜色选择对话框：预设色 + HSV 滑杆取色（色轮等价能力）。
Future<Color?> showColorPickerDialog(
  BuildContext context, {
  required Color initial,
  String title = '选择颜色',
}) {
  return showDialog<Color>(
    context: context,
    builder: (ctx) => _ColorPickerDialog(initial: initial, title: title),
  );
}

const List<Color> kPresetColors = [
  Color(0xFF1E88FF),
  Color(0xFF3482FF),
  Color(0xFF00B8D4),
  Color(0xFF00C853),
  Color(0xFFFFB300),
  Color(0xFFFF7043),
  Color(0xFFE53935),
  Color(0xFF8E24AA),
  Color(0xFF5E35B1),
  Color(0xFF546E7A),
];

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({required this.initial, required this.title});

  final Color initial;
  final String title;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initial);
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 预设色
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in kPresetColors)
                  InkWell(
                    onTap: () => setState(() => _hsv = HSVColor.fromColor(c)),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.toARGB32() == color.toARGB32()
                              ? Colors.white
                              : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 2),
                        ],
                      ),
                      child: c.toARGB32() == color.toARGB32()
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 20)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // 预览
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black26),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}',
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _slider('色相', _hsv.hue, 0, 360,
                (v) => setState(() => _hsv = _hsv.withHue(v))),
            _slider('饱和度', _hsv.saturation, 0, 1,
                (v) => setState(() => _hsv = _hsv.withSaturation(v))),
            _slider('明度', _hsv.value, 0, 1,
                (v) => setState(() => _hsv = _hsv.withValue(v))),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(color),
          child: const Text('确定'),
        ),
      ],
    );
  }

  Widget _slider(String label, double value, double min, double max,
      ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 48, child: Text(label)),
        Expanded(
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
      ],
    );
  }
}

/// 一排预设色 + 末尾自定义按钮的选色条。
class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Color selected;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final isPreset =
        kPresetColors.any((c) => c.toARGB32() == selected.toARGB32());
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final c in kPresetColors)
          InkWell(
            onTap: () => onChanged(c),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.toARGB32() == selected.toARGB32()
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: c.toARGB32() == selected.toARGB32()
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
        InkWell(
          onTap: () async {
            final picked = await showColorPickerDialog(context,
                initial: selected, title: '自定义颜色');
            if (picked != null) onChanged(picked);
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(colors: [
                Colors.red,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.cyan,
                Colors.blue,
                Colors.purple,
                Colors.red,
              ]),
              border: Border.all(
                color: !isPreset
                    ? Theme.of(context).colorScheme.onSurface
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Icon(
              isPreset ? Icons.color_lens_outlined : Icons.check,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ],
    );
  }
}
