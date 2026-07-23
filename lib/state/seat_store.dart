import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

/// 座椅库：座椅列表 + 当前座椅，shared_preferences 持久化。
class SeatStore extends ChangeNotifier {
  static const _kSeats = 'seats.list';
  static const _kCurrent = 'seats.currentId';

  final List<Seat> seats = [];
  String? currentSeatId;

  Seat? get current {
    if (seats.isEmpty) return null;
    for (final s in seats) {
      if (s.id == currentSeatId) return s;
    }
    return seats.first;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSeats);
    seats.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        for (final e in list) {
          seats.add(Seat.fromJson(Map<String, dynamic>.from(e as Map)));
        }
      } catch (_) {
        seats.clear();
      }
    }
    if (seats.isEmpty) {
      seats.add(Seat.defaultSeat());
    }
    currentSeatId = prefs.getString(_kCurrent);
    if (current == null || !seats.any((s) => s.id == currentSeatId)) {
      currentSeatId = seats.first.id;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kSeats, jsonEncode(seats.map((e) => e.toJson()).toList()));
    if (currentSeatId != null) {
      await prefs.setString(_kCurrent, currentSeatId!);
    }
  }

  Future<void> addSeat({required String name, required String dac}) async {
    final id = 'seat_${DateTime.now().millisecondsSinceEpoch}';
    seats.add(Seat(id: id, name: name, dac: dac));
    currentSeatId = id;
    notifyListeners();
    await _persist();
  }

  Future<void> removeSeat(String id) async {
    if (seats.length <= 1) return; // 至少保留一个
    if (currentSeatId == id) return; // 当前座椅不可删
    seats.removeWhere((s) => s.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> setCurrent(String id) async {
    if (!seats.any((s) => s.id == id)) return;
    currentSeatId = id;
    notifyListeners();
    await _persist();
  }
}
