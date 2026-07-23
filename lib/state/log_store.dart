import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/models.dart';

/// 日志存储：续电与分析页共用，持久化最近 500 条。
class LogStore extends ChangeNotifier {
  static const _kLogs = 'logs.entries';

  /// 最新的在最前。
  final List<LogEntry> entries = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLogs);
    entries.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        for (final e in list) {
          entries.add(LogEntry.fromJson(Map<String, dynamic>.from(e as Map)));
        }
      } catch (_) {
        entries.clear();
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kLogs, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  Future<void> add({
    required String action,
    required bool success,
    required String detail,
    int minutes = 0,
  }) async {
    entries.insert(
      0,
      LogEntry(
        time: DateTime.now(),
        action: action,
        success: success,
        detail: detail,
        minutes: minutes,
      ),
    );
    if (entries.length > AppConstants.maxLogEntries) {
      entries.removeRange(AppConstants.maxLogEntries, entries.length);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    entries.clear();
    notifyListeners();
    await _persist();
  }

  int get totalCount => entries.length;
  int get successCount => entries.where((e) => e.success).length;
  int get failCount => entries.where((e) => !e.success).length;
  int get totalMinutes =>
      entries.fold(0, (sum, e) => sum + (e.success ? e.minutes : 0));

  int get todayCount {
    final now = DateTime.now();
    return entries
        .where((e) =>
            e.time.year == now.year &&
            e.time.month == now.month &&
            e.time.day == now.day)
        .length;
  }
}
