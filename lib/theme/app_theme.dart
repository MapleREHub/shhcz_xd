import 'dart:io';

import 'package:flutter/material.dart';

/// 两套主题：Material 3 与 MIUI X 风格。
class AppThemes {
  AppThemes._();

  /// MIUI 风格强调色。
  static const Color miuiBlue = Color(0xFF3482FF);
  static const Color _miuiLightBg = Color(0xFFF5F6FA);
  static const Color _miuiDarkBg = Color(0xFF101014);
  static const Color _miuiDarkCard = Color(0xFF1D1D22);

  /// 规避 flutter/flutter#182444（Windows 上 ListView + Tooltip 触发
  /// `Failed to update ui::AXTree`）：Windows 端 Tooltip 改为 manual 触发，
  /// 不再因鼠标悬停创建 overlay 语义节点；tooltip 文本仍保留在语义树中，
  /// 移动端保持默认悬停/长按行为。
  static TooltipThemeData get _tooltipTheme => TooltipThemeData(
        triggerMode: Platform.isWindows ? TooltipTriggerMode.manual : null,
      );

  /// Material 3 主题。
  static ThemeData md3(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      tooltipTheme: _tooltipTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
    );
  }

  /// MIUI X 风格主题：大圆角卡片、分组留白、MIUI 蓝。
  ///
  /// [dynamicScheme] 非空时取其主色，保持 MIUI 形状与表面观感。
  static ThemeData miuix(Brightness brightness, {ColorScheme? dynamicScheme}) {
    final light = brightness == Brightness.light;
    final primary = dynamicScheme?.primary ?? miuiBlue;
    final base = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    );
    final scheme = base.copyWith(
      primary: primary,
      surface: light ? _miuiLightBg : _miuiDarkBg,
      surfaceContainerLow: light ? Colors.white : _miuiDarkCard,
      surfaceContainerHighest: light ? Colors.white : _miuiDarkCard,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      tooltipTheme: _tooltipTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: primary.withValues(alpha: 0.14),
        elevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: primary.withValues(alpha: 0.14),
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light
            ? const Color(0xFFF0F1F5)
            : Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : null),
      ),
    );
  }
}
