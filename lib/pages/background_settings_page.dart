import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_services.dart';
import '../state/settings_controller.dart';
import '../widgets/color_picker.dart';

/// 背景图片设置页：选择/移除、透明度、模糊、缩放、平铺、对齐、遮罩。
class BackgroundSettingsPage extends StatelessWidget {
  const BackgroundSettingsPage({super.key, required this.services});

  final AppServices services;

  Future<void> _pickImage(BuildContext context) async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    final path = result?.files.single.path;
    if (path != null) {
      await services.settings.setBgImagePath(path);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('背景图片已更新')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = services.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('背景图片')),
      body: AnimatedBuilder(
        animation: settings,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('图片', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (settings.hasBackground) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(settings.bgImagePath!),
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Text('图片加载失败'),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(settings.bgImagePath!,
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                      ] else
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('未设置背景图片'),
                        ),
                      Wrap(
                        spacing: 12,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => _pickImage(context),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('选择图片'),
                          ),
                          if (settings.hasBackground)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  settings.setBgImagePath(null),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('移除'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('显示效果',
                          style: Theme.of(context).textTheme.titleMedium),
                      _slider(
                        context,
                        label: '透明度',
                        value: settings.bgOpacity,
                        max: 1,
                        onChanged: (v) => settings.setBgOpacity(v),
                      ),
                      _slider(
                        context,
                        label: '高斯模糊',
                        value: settings.bgBlur,
                        max: 30,
                        onChanged: (v) => settings.setBgBlur(v),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: settings.bgFitIndex,
                        decoration: const InputDecoration(labelText: '缩放模式'),
                        items: [
                          for (var i = 0;
                              i < SettingsController.bgFitNames.length;
                              i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(SettingsController.bgFitNames[i]),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) settings.setBgFitIndex(v);
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('平铺（repeat）'),
                        value: settings.bgRepeat,
                        onChanged: (v) => settings.setBgRepeat(v),
                      ),
                      DropdownButtonFormField<int>(
                        initialValue: settings.bgAlignmentIndex,
                        decoration: const InputDecoration(labelText: '对齐方式'),
                        items: [
                          for (var i = 0;
                              i < SettingsController.bgAlignmentNames.length;
                              i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(
                                  SettingsController.bgAlignmentNames[i]),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) settings.setBgAlignmentIndex(v);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('叠加遮罩',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text('遮罩颜色'),
                      const SizedBox(height: 8),
                      ColorPickerRow(
                        selected: settings.bgMaskColor,
                        onChanged: (c) => settings.setBgMaskColor(c),
                      ),
                      _slider(
                        context,
                        label: '遮罩不透明度',
                        value: settings.bgMaskOpacity,
                        max: 1,
                        onChanged: (v) => settings.setBgMaskOpacity(v),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _slider(
    BuildContext context, {
    required String label,
    required double value,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(width: 90, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(0.0, max),
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            max <= 1 ? value.toStringAsFixed(2) : value.toStringAsFixed(0),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
