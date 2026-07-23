import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api.dart';
import '../core/models.dart';
import 'log_store.dart';
import 'token_store.dart';

/// 自动续电引擎：拉取任务、单次延长、自动循环（Timer）。
class ExtendEngine extends ChangeNotifier {
  ExtendEngine({
    required this.api,
    required this.tokenStore,
    required this.logStore,
  });

  final XiangApi api;
  final TokenStore tokenStore;
  final LogStore logStore;

  /// 最近一次拉取到的任务（状态页/续电页共用）。
  DelayTask? currentTask;

  bool running = false;
  bool infinite = false;
  int intervalSeconds = 60;
  int delayTime = 5;
  int targetCount = 0;
  int completedCount = 0;
  String? lastError;

  Timer? _timer;
  bool _busy = false;

  String? get _token {
    if (!tokenStore.isValid) return null;
    return tokenStore.token;
  }

  /// 拉取延时任务并更新 [currentTask]，结果写入日志。
  Future<DelayTask?> pullTask({bool writeLog = true}) async {
    final token = _token;
    if (token == null) {
      lastError = 'token 无效或已过期';
      if (writeLog) {
        await logStore.add(action: '拉取任务', success: false, detail: lastError!);
      }
      notifyListeners();
      return null;
    }
    try {
      final task = await api.pullTask(token);
      currentTask = task;
      lastError = null;
      if (writeLog) {
        await logStore.add(
          action: '拉取任务',
          success: true,
          detail: 'taskId=${task.taskId} 计划=${task.planName} '
              '奖励=${task.bonusCount}${task.bonusUnit}',
        );
      }
      notifyListeners();
      return task;
    } on ApiException catch (e) {
      lastError = '$e';
      if (writeLog) {
        await logStore.add(action: '拉取任务', success: false, detail: '$e');
      }
      if (e.isUnauthorized) stop('token 已过期，自动续电停止');
      notifyListeners();
      return null;
    }
  }

  /// 延长一次。成功返回 true。结果写入日志。
  Future<bool> extendOnce({int? delayMinutes}) async {
    final minutes = delayMinutes ?? delayTime;
    final token = _token;
    if (token == null) {
      lastError = 'token 无效或已过期';
      await logStore.add(action: '延长', success: false, detail: lastError!);
      notifyListeners();
      return false;
    }
    // 没有任务时先拉取
    var task = currentTask;
    task ??= await pullTask(writeLog: true);
    if (task == null) return false;
    try {
      await api.delayOnce(token: token, taskId: task.taskId, delayTime: minutes);
      lastError = null;
      await logStore.add(
        action: '延长',
        success: true,
        detail: '✓ 延长成功 +$minutes 分钟 (taskId=${task.taskId})',
        minutes: minutes,
      );
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      lastError = '$e';
      await logStore.add(
        action: '延长',
        success: false,
        detail: '✗ 延长失败 ${e.statusCode == 0 ? "" : "HTTP ${e.statusCode} "}'
            '${e.message}',
      );
      if (e.isUnauthorized) {
        stop('token 已过期，自动续电停止');
      } else {
        // 任务可能已失效，下次重新拉取
        currentTask = null;
      }
      notifyListeners();
      return false;
    }
  }

  /// 开始自动续电循环。
  Future<void> start({
    required int delayMinutes,
    required int intervalSecs,
    required int count,
    required bool infiniteLoop,
  }) async {
    if (running) return;
    if (_token == null) {
      lastError = 'token 无效或已过期';
      await logStore.add(action: '自动续电', success: false, detail: lastError!);
      notifyListeners();
      return;
    }
    running = true;
    delayTime = delayMinutes;
    intervalSeconds = intervalSecs;
    infinite = infiniteLoop;
    targetCount = count;
    completedCount = 0;
    await logStore.add(
      action: '自动续电',
      success: true,
      detail: '开始：每次 +$delayMinutes 分钟，间隔 ${intervalSecs}s，'
          '${infiniteLoop ? "无限循环" : "共 $count 次"}',
    );
    notifyListeners();
    // 立即执行第一次，然后按间隔循环
    await _tick();
    if (running) {
      _timer = Timer.periodic(Duration(seconds: intervalSeconds), (_) => _tick());
    }
  }

  Future<void> _tick() async {
    if (_busy || !running) return;
    _busy = true;
    try {
      final ok = await extendOnce();
      if (ok) {
        completedCount++;
        if (!infinite && completedCount >= targetCount) {
          stop('已完成 $completedCount 次，自动续电结束');
          await logStore.add(
            action: '自动续电',
            success: true,
            detail: '完成：共延长 $completedCount 次',
          );
        }
      }
      notifyListeners();
    } finally {
      _busy = false;
    }
  }

  /// 停止自动续电。
  void stop([String? reason]) {
    if (!running) return;
    running = false;
    _timer?.cancel();
    _timer = null;
    if (reason != null && reason.isNotEmpty) {
      logStore.add(action: '自动续电', success: false, detail: '停止：$reason');
    } else {
      logStore.add(action: '自动续电', success: true, detail: '手动停止');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
