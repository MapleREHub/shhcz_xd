import 'dart:io';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../core/constants.dart';
import '../core/layout.dart';
import '../core/utils.dart';
import '../state/settings_controller.dart';
import '../widgets/app_logo.dart';
import '../widgets/color_picker.dart';
import '../widgets/info_card.dart';
import '../widgets/responsive_helpers.dart';
import '../widgets/status_badge.dart';
import 'background_settings_page.dart';
import 'token_page.dart';

/// 设置页：令牌、外观、窗口材质、背景图片、续电默认参数、关于。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final s = services;
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ResponsivePageBody(
        child: AnimatedBuilder(
          animation: Listenable.merge([s.settings, s.tokenStore]),
          builder: (context, _) {
            if (context.isWide) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TwoColumn(
                    left: Column(
                      children: [
                        _tokenSection(context),
                        _appearanceSection(context),
                      ],
                    ),
                    right: Column(
                      children: [
                        _defaultParamsSection(context),
                        _aboutSection(context),
                      ],
                    ),
                  ),
                  if (Platform.isWindows) _windowEffectSection(context),
                  _backgroundSection(context),
                ],
              );
            }
            return ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _tokenSection(context),
                _appearanceSection(context),
                if (Platform.isWindows) _windowEffectSection(context),
                _backgroundSection(context),
                _defaultParamsSection(context),
                _aboutSection(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tokenSection(BuildContext context) {
    final s = services;
    return InfoCard(
      icon: Icons.key,
      title: '令牌',
      trailing: s.tokenStore.isValid
          ? const StatusBadge(
              variant: StatusBadgeVariant.success, label: '有效')
          : const StatusBadge(
              variant: StatusBadgeVariant.error, label: '未填写'),
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              s.tokenStore.isValid ? Icons.verified_user : Icons.gpp_bad,
              color: s.tokenStore.isValid
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.error,
            ),
            title: Text(s.tokenStore.isValid ? '令牌有效' : '令牌已过期或未填写'),
            subtitle: s.tokenStore.hasToken
                ? Text(
                    '剩余时间：${formatRemaining(s.tokenStore.remainingSeconds)}')
                : const Text('点击下方按钮填写或兑换令牌'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TokenPage(services: s),
              ),
            ),
          ),
          if (s.tokenStore.hasToken)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('清除令牌'),
              onTap: () => s.tokenStore.clear(),
            ),
        ],
      ),
    );
  }

  Widget _appearanceSection(BuildContext context) {
    final s = services;
    return InfoCard(
      icon: Icons.palette_outlined,
      title: '外观',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('UI 风格'),
                const SizedBox(height: 8),
                SegmentedButton<UiStyle>(
                  segments: const [
                    ButtonSegment(
                        value: UiStyle.md3, label: Text('Material 3')),
                    ButtonSegment(
                        value: UiStyle.miuix, label: Text('MIUI X')),
                  ],
                  selected: {s.settings.uiStyle},
                  onSelectionChanged: (v) =>
                      s.settings.setUiStyle(v.first),
                ),
              ],
            ),
          ),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('主题模式'),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('跟随系统'),
                        icon: Icon(Icons.brightness_auto)),
                    ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('浅色'),
                        icon: Icon(Icons.light_mode)),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('深色'),
                        icon: Icon(Icons.dark_mode)),
                  ],
                  selected: {s.settings.themeMode},
                  onSelectionChanged: (v) =>
                      s.settings.setThemeMode(v.first),
                ),
              ],
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.palette_outlined),
            title: const Text('动态取色'),
            subtitle: const Text('使用系统壁纸取色（不支持时回退种子色）'),
            value: s.settings.dynamicColor,
            onChanged: (v) => s.settings.setDynamicColor(v),
          ),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('种子色'),
                const SizedBox(height: 8),
                ColorPickerRow(
                  selected: s.settings.seedColor,
                  onChanged: (c) => s.settings.setSeedColor(c),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _windowEffectSection(BuildContext context) {
    final s = services;
    return InfoCard(
      icon: Icons.window_outlined,
      title: '窗口材质',
      child: RadioGroup<AppWindowEffect>(
        groupValue: s.settings.windowEffect,
        onChanged: (v) {
          if (v != null) s.settings.setWindowEffect(v);
        },
        child: Column(
          children: [
            for (final e in AppWindowEffect.values)
              RadioListTile<AppWindowEffect>(
                title: Text(switch (e) {
                  AppWindowEffect.none => '无',
                  AppWindowEffect.acrylic => '亚克力 Acrylic',
                  AppWindowEffect.mica => '云母 Mica',
                  AppWindowEffect.tabbed => 'Tabbed',
                }),
                value: e,
              ),
          ],
        ),
      ),
    );
  }

  Widget _backgroundSection(BuildContext context) {
    final s = services;
    return InfoCard(
      icon: Icons.wallpaper,
      title: '背景图片',
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.wallpaper),
            title: const Text('背景图片设置'),
            subtitle: Text(s.settings.hasBackground
                ? '已设置背景图'
                : '未设置背景图'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    BackgroundSettingsPage(services: s),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultParamsSection(BuildContext context) {
    final s = services;
    return InfoCard(
      icon: Icons.tune,
      title: '续电默认参数',
      child: Column(
        children: [
          _intParamTile(
            context,
            icon: Icons.timer_outlined,
            label: '默认 delayTime（分钟）',
            value: s.settings.defaultDelayTime,
            onChanged: (v) => s.settings.setDefaultDelayTime(v),
          ),
          _intParamTile(
            context,
            icon: Icons.schedule,
            label: '默认间隔（秒）',
            value: s.settings.defaultInterval,
            onChanged: (v) => s.settings.setDefaultInterval(v),
          ),
          _intParamTile(
            context,
            icon: Icons.repeat,
            label: '默认次数',
            value: s.settings.defaultCount,
            onChanged: (v) => s.settings.setDefaultCount(v),
          ),
        ],
      ),
    );
  }

  Widget _aboutSection(BuildContext context) {
    return InfoCard(
      icon: Icons.info_outline,
      title: '关于',
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const AppLogo(size: 72),
            const SizedBox(height: 12),
            Text(AppConstants.appName,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('版本 ${AppConstants.appVersion}'),
            const SizedBox(height: 8),
            Text(
              '自动拉取延时任务并延长充电时长，支持自动循环续电、座椅管理、运行统计。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _intParamTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    final ctrl = TextEditingController(text: '$value');
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: SizedBox(
        width: 80,
        child: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(isDense: true),
          onSubmitted: (v) {
            final parsed = int.tryParse(v.trim());
            if (parsed != null && parsed > 0) onChanged(parsed);
          },
        ),
      ),
    );
  }
}
