import 'constants.dart';

/// 座椅（按摩椅）条目。
class Seat {
  Seat({required this.id, required this.name, required this.dac});

  final String id;
  String name;
  String dac;

  factory Seat.fromJson(Map<String, dynamic> json) => Seat(
        id: json['id'] as String,
        name: json['name'] as String,
        dac: json['dac'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'dac': dac};

  static Seat defaultSeat() => Seat(
        id: 'default',
        name: AppConstants.defaultSeatName,
        dac: AppConstants.defaultDac,
      );
}

/// 延时任务（task-pull 返回）。
class DelayTask {
  DelayTask({
    required this.taskId,
    required this.bonusCount,
    required this.bonusUnit,
    required this.planName,
    required this.coins,
    required this.taskComplete,
  });

  final String taskId;
  final num bonusCount;
  final String bonusUnit;
  final String planName;
  final num coins;
  final bool taskComplete;

  factory DelayTask.fromJson(Map<String, dynamic> json) {
    final plan = json['taskPlan'];
    return DelayTask(
      taskId: '${json['taskId'] ?? ''}',
      bonusCount: (json['bonusCount'] as num?) ?? 0,
      bonusUnit: '${json['bonusUnit'] ?? ''}',
      planName: plan is Map ? '${plan['name'] ?? ''}' : '',
      coins: (json['coins'] as num?) ?? 0,
      taskComplete: json['taskComplete'] == true,
    );
  }
}

/// 当前充电会话（charge-sessions/active 返回）。
class ChargeSession {
  ChargeSession({
    required this.id,
    required this.createAt,
    required this.expireTime,
    required this.charging,
    required this.chargeCount,
    required this.chargeDuration,
    required this.tenantName,
    required this.deviceName,
    required this.location,
  });

  final String id;
  final DateTime? createAt;
  final DateTime? expireTime;
  final bool charging;
  final num chargeCount;
  final num chargeDuration;
  final String tenantName;
  final String deviceName;
  final String location;

  /// 到期剩余分钟（可能为负，表示已过期）。
  int get remainingMinutes {
    final exp = expireTime;
    if (exp == null) return 0;
    return exp.difference(DateTime.now()).inMinutes;
  }

  static DateTime? _parseTime(dynamic v) {
    if (v == null) return null;
    if (v is int) {
      // 秒或毫秒时间戳自适应
      final ms = v > 100000000000 ? v : v * 1000;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return DateTime.tryParse('$v')?.toLocal();
  }

  factory ChargeSession.fromJson(Map<String, dynamic> json) => ChargeSession(
        id: '${json['id'] ?? ''}',
        createAt: _parseTime(json['createAt']),
        expireTime: _parseTime(json['expireTime']),
        charging: json['charging'] == true,
        chargeCount: (json['chargeCount'] as num?) ?? 0,
        chargeDuration: (json['chargeDuration'] as num?) ?? 0,
        tenantName: '${json['tenantName'] ?? ''}',
        deviceName: '${json['deviceName'] ?? ''}',
        location: '${json['location'] ?? ''}',
      );
}

/// 用户资料（vipuser 返回），同时用作 token 探活。
class VipUser {
  VipUser({required this.nickName, required this.avatarUrl, required this.isVip});

  final String nickName;
  final String avatarUrl;
  final bool isVip;

  factory VipUser.fromJson(Map<String, dynamic> json) => VipUser(
        nickName: '${json['nickName'] ?? ''}',
        avatarUrl: '${json['avatarUrl'] ?? ''}',
        isVip: json['isVip'] == true,
      );
}

/// 日志/历史记录条目。
class LogEntry {
  LogEntry({
    required this.time,
    required this.action,
    required this.success,
    required this.detail,
    this.minutes = 0,
  });

  final DateTime time;
  final String action;
  final bool success;
  final String detail;

  /// 本次动作成功延长的分钟数（用于统计累计延长分钟）。
  final int minutes;

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        time: DateTime.tryParse('${json['time']}') ?? DateTime.now(),
        action: '${json['action'] ?? ''}',
        success: json['success'] == true,
        detail: '${json['detail'] ?? ''}',
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'action': action,
        'success': success,
        'detail': detail,
        'minutes': minutes,
      };
}
