import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../state/settings_controller.dart';

/// 全局背景：包住 Navigator 下层。
///
/// 层级（自下而上）：主题底色 → 背景图（透明度/模糊/缩放/平铺/对齐）→
/// 遮罩 → 页面内容。页面 Scaffold 背景为透明，因此背景图全局可见。
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.settings, required this.child});

  final SettingsController settings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final layers = <Widget>[
      Positioned.fill(child: ColoredBox(color: scheme.surface)),
    ];

    if (settings.hasBackground) {
      final image = Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: FileImage(File(settings.bgImagePath!)),
            fit: settings.bgFit,
            repeat:
                settings.bgRepeat ? ImageRepeat.repeat : ImageRepeat.noRepeat,
            alignment: settings.bgAlignment,
            opacity: settings.bgOpacity,
            onError: (error, stackTrace) {},
          ),
        ),
      );
      // 高斯模糊：对背景图与遮罩一起使用 BackdropFilter
      final blur = settings.bgBlur;
      final mask = Container(
        color: settings.bgMaskColor.withValues(alpha: settings.bgMaskOpacity),
      );
      layers.add(Positioned.fill(child: image));
      layers.add(Positioned.fill(
        child: blur > 0
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: mask,
              )
            : mask,
      ));
    }

    layers.add(Positioned.fill(child: child));
    return Stack(children: layers);
  }
}
