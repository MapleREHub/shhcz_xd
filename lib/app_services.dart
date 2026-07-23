import '../core/api.dart';
import '../state/extend_engine.dart';
import '../state/log_store.dart';
import '../state/seat_store.dart';
import '../state/settings_controller.dart';
import '../state/token_store.dart';

/// 全局服务集合：把 stores / api / engine 传给各页面。
class AppServices {
  AppServices({
    required this.api,
    required this.tokenStore,
    required this.settings,
    required this.seatStore,
    required this.logStore,
    required this.engine,
  });

  final XiangApi api;
  final TokenStore tokenStore;
  final SettingsController settings;
  final SeatStore seatStore;
  final LogStore logStore;
  final ExtendEngine engine;
}
