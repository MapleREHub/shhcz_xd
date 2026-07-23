import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils.dart';

/// Token 存储：保存 token / exp / savedAt / openId，负责 JWT 过期判断。
class TokenStore extends ChangeNotifier {
  static const _kToken = 'auth.token';
  static const _kOpenId = 'auth.openId';
  static const _kUnionId = 'auth.unionId';
  static const _kSavedAt = 'auth.savedAt';
  static const _kExp = 'auth.exp';

  String? token;
  String? openId;
  String? unionId;

  /// 过期时间（秒级时间戳）。
  int? exp;

  /// 保存时间（毫秒级时间戳）。
  int? savedAt;

  bool _loaded = false;
  bool get loaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_kToken);
    openId = prefs.getString(_kOpenId);
    unionId = prefs.getString(_kUnionId);
    savedAt = prefs.getInt(_kSavedAt);
    exp = prefs.getInt(_kExp);
    // 重新从 JWT 解出 exp，防止旧数据不准
    final t = token;
    if (t != null) {
      exp = jwtExp(t) ?? exp;
    }
    _loaded = true;
    notifyListeners();
  }

  /// 保存新 token；exp 从 JWT 中解析，解不出时按 2 小时有效期估算。
  Future<void> saveToken({
    required String token,
    String? openId,
    String? unionId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    this.token = token;
    this.openId = openId ?? '';
    this.unionId = unionId ?? '';
    savedAt = DateTime.now().millisecondsSinceEpoch;
    exp = jwtExp(token) ??
        (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 2 * 3600;
    await prefs.setString(_kToken, token);
    await prefs.setString(_kOpenId, this.openId!);
    await prefs.setString(_kUnionId, this.unionId!);
    await prefs.setInt(_kSavedAt, savedAt!);
    await prefs.setInt(_kExp, exp!);
    notifyListeners();
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    token = null;
    openId = null;
    unionId = null;
    savedAt = null;
    exp = null;
    await prefs.remove(_kToken);
    await prefs.remove(_kOpenId);
    await prefs.remove(_kUnionId);
    await prefs.remove(_kSavedAt);
    await prefs.remove(_kExp);
    notifyListeners();
  }

  bool get hasToken => token != null && token!.isNotEmpty;

  /// 是否有效（留 30 秒余量）。
  bool get isValid {
    final t = token;
    final e = exp;
    if (t == null || t.isEmpty || e == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now < e - 30;
  }

  /// 剩余有效秒数（无效时返回 0）。
  int get remainingSeconds {
    if (!isValid) return 0;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return exp! - now;
  }
}
