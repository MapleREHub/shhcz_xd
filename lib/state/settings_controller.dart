import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UI 风格。
enum UiStyle { md3, miuix }

/// 窗口材质（Windows）。
enum AppWindowEffect { none, acrylic, mica, tabbed }

/// 设置控制器：外观、窗口材质、背景图、默认续电参数，全部持久化。
class SettingsController extends ChangeNotifier {
  static const _kUiStyle = 'settings.uiStyle';
  static const _kThemeMode = 'settings.themeMode';
  static const _kDynamicColor = 'settings.dynamicColor';
  static const _kSeedColor = 'settings.seedColor';
  static const _kWindowEffect = 'settings.windowEffect';
  static const _kBgImagePath = 'settings.bgImagePath';
  static const _kBgOpacity = 'settings.bgOpacity';
  static const _kBgBlur = 'settings.bgBlur';
  static const _kBgFit = 'settings.bgFit';
  static const _kBgRepeat = 'settings.bgRepeat';
  static const _kBgAlignment = 'settings.bgAlignment';
  static const _kBgMaskColor = 'settings.bgMaskColor';
  static const _kBgMaskOpacity = 'settings.bgMaskOpacity';
  static const _kDefaultDelayTime = 'settings.defaultDelayTime';
  static const _kDefaultInterval = 'settings.defaultInterval';
  static const _kDefaultCount = 'settings.defaultCount';

  UiStyle uiStyle = UiStyle.md3;
  ThemeMode themeMode = ThemeMode.system;
  bool dynamicColor = true;
  Color seedColor = const Color(0xFF1E88FF);
  AppWindowEffect windowEffect = AppWindowEffect.none;

  // 背景图参数
  String? bgImagePath;
  double bgOpacity = 1.0;
  double bgBlur = 0;
  int bgFitIndex = 0; // BoxFit 列表下标
  bool bgRepeat = false;
  int bgAlignmentIndex = 4; // Alignment 列表下标，默认居中
  Color bgMaskColor = Colors.black;
  double bgMaskOpacity = 0.0;

  // 续电默认参数
  int defaultDelayTime = 5;
  int defaultInterval = 60;
  int defaultCount = 10;

  static const List<BoxFit> bgFits = [
    BoxFit.cover,
    BoxFit.contain,
    BoxFit.fill,
    BoxFit.fitWidth,
    BoxFit.fitHeight,
    BoxFit.none,
  ];

  static const List<String> bgFitNames = [
    'cover',
    'contain',
    'fill',
    'fitWidth',
    'fitHeight',
    'none',
  ];

  static const List<Alignment> bgAlignments = [
    Alignment.topLeft,
    Alignment.topCenter,
    Alignment.topRight,
    Alignment.centerLeft,
    Alignment.center,
    Alignment.centerRight,
    Alignment.bottomLeft,
    Alignment.bottomCenter,
    Alignment.bottomRight,
  ];

  static const List<String> bgAlignmentNames = [
    '左上',
    '上中',
    '右上',
    '左中',
    '居中',
    '右中',
    '左下',
    '下中',
    '右下',
  ];

  BoxFit get bgFit => bgFits[bgFitIndex.clamp(0, bgFits.length - 1)];
  Alignment get bgAlignment =>
      bgAlignments[bgAlignmentIndex.clamp(0, bgAlignments.length - 1)];

  bool get hasBackground =>
      bgImagePath != null &&
      bgImagePath!.isNotEmpty &&
      File(bgImagePath!).existsSync();

  /// 是否为桌面平台（flutter_acrylic 仅桌面可用）。
  static bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  /// 是否为移动端（Android/iOS，有相机可扫码）。
  static bool get isMobile => Platform.isAndroid || Platform.isIOS;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    uiStyle = UiStyle.values[prefs.getInt(_kUiStyle) ?? 0];
    themeMode = ThemeMode.values[prefs.getInt(_kThemeMode) ?? 0];
    dynamicColor = prefs.getBool(_kDynamicColor) ?? true;
    seedColor = Color(prefs.getInt(_kSeedColor) ?? 0xFF1E88FF);
    windowEffect =
        AppWindowEffect.values[prefs.getInt(_kWindowEffect) ?? 0];
    bgImagePath = prefs.getString(_kBgImagePath);
    bgOpacity = prefs.getDouble(_kBgOpacity) ?? 1.0;
    bgBlur = prefs.getDouble(_kBgBlur) ?? 0;
    bgFitIndex = prefs.getInt(_kBgFit) ?? 0;
    bgRepeat = prefs.getBool(_kBgRepeat) ?? false;
    bgAlignmentIndex = prefs.getInt(_kBgAlignment) ?? 4;
    bgMaskColor = Color(prefs.getInt(_kBgMaskColor) ?? 0xFF000000);
    bgMaskOpacity = prefs.getDouble(_kBgMaskOpacity) ?? 0.0;
    defaultDelayTime = prefs.getInt(_kDefaultDelayTime) ?? 5;
    defaultInterval = prefs.getInt(_kDefaultInterval) ?? 60;
    defaultCount = prefs.getInt(_kDefaultCount) ?? 10;
    notifyListeners();
  }

  Future<void> _save(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is int) await prefs.setInt(key, value);
    if (value is double) await prefs.setDouble(key, value);
    if (value is bool) await prefs.setBool(key, value);
    if (value is String) await prefs.setString(key, value);
  }

  Future<void> setUiStyle(UiStyle v) async {
    uiStyle = v;
    notifyListeners();
    await _save(_kUiStyle, v.index);
  }

  Future<void> setThemeMode(ThemeMode v) async {
    themeMode = v;
    notifyListeners();
    await _save(_kThemeMode, v.index);
  }

  Future<void> setDynamicColor(bool v) async {
    dynamicColor = v;
    notifyListeners();
    await _save(_kDynamicColor, v);
  }

  Future<void> setSeedColor(Color v) async {
    seedColor = v;
    notifyListeners();
    await _save(_kSeedColor, v.toARGB32());
  }

  Future<void> setWindowEffect(AppWindowEffect v) async {
    windowEffect = v;
    notifyListeners();
    await _save(_kWindowEffect, v.index);
    await applyWindowEffect();
  }

  Future<void> setBgImagePath(String? v) async {
    bgImagePath = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (v == null) {
      await prefs.remove(_kBgImagePath);
    } else {
      await prefs.setString(_kBgImagePath, v);
    }
  }

  Future<void> setBgOpacity(double v) async {
    bgOpacity = v;
    notifyListeners();
    await _save(_kBgOpacity, v);
  }

  Future<void> setBgBlur(double v) async {
    bgBlur = v;
    notifyListeners();
    await _save(_kBgBlur, v);
  }

  Future<void> setBgFitIndex(int v) async {
    bgFitIndex = v;
    notifyListeners();
    await _save(_kBgFit, v);
  }

  Future<void> setBgRepeat(bool v) async {
    bgRepeat = v;
    notifyListeners();
    await _save(_kBgRepeat, v);
  }

  Future<void> setBgAlignmentIndex(int v) async {
    bgAlignmentIndex = v;
    notifyListeners();
    await _save(_kBgAlignment, v);
  }

  Future<void> setBgMaskColor(Color v) async {
    bgMaskColor = v;
    notifyListeners();
    await _save(_kBgMaskColor, v.toARGB32());
  }

  Future<void> setBgMaskOpacity(double v) async {
    bgMaskOpacity = v;
    notifyListeners();
    await _save(_kBgMaskOpacity, v);
  }

  Future<void> setDefaultDelayTime(int v) async {
    defaultDelayTime = v;
    notifyListeners();
    await _save(_kDefaultDelayTime, v);
  }

  Future<void> setDefaultInterval(int v) async {
    defaultInterval = v;
    notifyListeners();
    await _save(_kDefaultInterval, v);
  }

  Future<void> setDefaultCount(int v) async {
    defaultCount = v;
    notifyListeners();
    await _save(_kDefaultCount, v);
  }

  /// 应用窗口材质（仅桌面平台；切换即生效）。
  Future<void> applyWindowEffect() async {
    if (!isDesktop) return;
    final effect = switch (windowEffect) {
      AppWindowEffect.none => WindowEffect.disabled,
      AppWindowEffect.acrylic => WindowEffect.acrylic,
      AppWindowEffect.mica => WindowEffect.mica,
      AppWindowEffect.tabbed => WindowEffect.tabbed,
    };
    try {
      await Window.setEffect(effect: effect);
    } catch (_) {
      // 平台不支持时静默忽略
    }
  }
}
