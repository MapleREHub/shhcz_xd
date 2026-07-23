import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';

import 'app_services.dart';
import 'core/api.dart';
import 'core/constants.dart';
import 'pages/home_shell.dart';
import 'state/extend_engine.dart';
import 'state/log_store.dart';
import 'state/seat_store.dart';
import 'state/settings_controller.dart';
import 'state/token_store.dart';
import 'theme/app_theme.dart';
import 'widgets/app_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // flutter_acrylic 仅桌面平台初始化
  if (SettingsController.isDesktop) {
    try {
      await Window.initialize();
    } catch (_) {
      // 平台不支持时忽略
    }
  }

  final tokenStore = TokenStore();
  final settings = SettingsController();
  final seatStore = SeatStore();
  final logStore = LogStore();
  await Future.wait([
    tokenStore.load(),
    settings.load(),
    seatStore.load(),
    logStore.load(),
  ]);

  final api = XiangApi();
  final engine = ExtendEngine(
    api: api,
    tokenStore: tokenStore,
    logStore: logStore,
  );

  final services = AppServices(
    api: api,
    tokenStore: tokenStore,
    settings: settings,
    seatStore: seatStore,
    logStore: logStore,
    engine: engine,
  );

  // 启动时应用一次窗口材质
  await settings.applyWindowEffect();

  runApp(ShhczApp(services: services));
}

/// 应用根组件。
class ShhczApp extends StatelessWidget {
  const ShhczApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final settings = services.settings;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return DynamicColorBuilder(
          builder: (lightDynamic, darkDynamic) {
            final useDynamic = settings.dynamicColor && lightDynamic != null;
            ThemeData lightTheme;
            ThemeData darkTheme;
            if (settings.uiStyle == UiStyle.miuix) {
              lightTheme = AppThemes.miuix(Brightness.light,
                  dynamicScheme: useDynamic ? lightDynamic : null);
              darkTheme = AppThemes.miuix(Brightness.dark,
                  dynamicScheme: useDynamic ? darkDynamic : null);
            } else {
              final lightScheme = useDynamic
                  ? lightDynamic
                  : ColorScheme.fromSeed(
                      seedColor: settings.seedColor,
                      brightness: Brightness.light,
                    );
              final darkScheme = useDynamic
                  ? darkDynamic ??
                      ColorScheme.fromSeed(
                        seedColor: settings.seedColor,
                        brightness: Brightness.dark,
                      )
                  : ColorScheme.fromSeed(
                      seedColor: settings.seedColor,
                      brightness: Brightness.dark,
                    );
              lightTheme = AppThemes.md3(lightScheme);
              darkTheme = AppThemes.md3(darkScheme);
            }

            return MaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: lightTheme,
              darkTheme: darkTheme,
              themeMode: settings.themeMode,
              home: HomeShell(services: services),
              // 背景图在全局 Scaffold 下层统一渲染
              builder: (context, child) => AppBackground(
                settings: settings,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}

