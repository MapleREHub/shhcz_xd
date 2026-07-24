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
    required this.chargeTime,
    required this.chargeCount,
    required this.chargeDuration,
    required this.tenantName,
    required this.deviceId,
    required this.deviceName,
    required this.location,
    required this.port,
    required this.isAdd,
  });

  final String id;
  final DateTime? createAt;
  final DateTime? expireTime;
  final bool charging;

  /// 已充电分钟数。
  final num chargeTime;
  final num chargeCount;
  final num chargeDuration;
  final String tenantName;
  final String deviceId;
  final String deviceName;
  final String location;
  final num port;

  /// 是否为补充的会话（isAdd==1）。
  final bool isAdd;

  /// 到期剩余分钟（可能为负，表示已过期）。
  int get remainingMinutes {
    final exp = expireTime;
    if (exp == null) return 0;
    return exp.difference(DateTime.now()).inMinutes;
  }

  /// 到期剩余秒数（可能为负，表示已过期）。
  int get remainingSeconds {
    final exp = expireTime;
    if (exp == null) return 0;
    return exp.difference(DateTime.now()).inSeconds;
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
        chargeTime: (json['chargeTime'] as num?) ?? 0,
        chargeCount: (json['chargeCount'] as num?) ?? 0,
        chargeDuration: (json['chargeDuration'] as num?) ?? 0,
        tenantName: '${json['tenantName'] ?? ''}',
        deviceId: '${json['deviceId'] ?? ''}',
        deviceName: '${json['deviceName'] ?? ''}',
        location: '${json['location'] ?? ''}',
        port: (json['port'] as num?) ?? 0,
        isAdd: json['isAdd'] == 1 || json['isAdd'] == true,
      );
}

/// 账户/设备充电奖励信息（task-bonus-coins 返回）。
class BonusCoinsInfo {
  BonusCoinsInfo({
    required this.dac,
    required this.deviceId,
    required this.tenantId,
    required this.nickName,
    required this.chargeUnit,
    required this.chargeDayCount,
    required this.chargeDayLeft,
    required this.chargeWeekCount,
    required this.chargeWeekLeft,
    required this.chargeMonthCount,
    required this.chargeMonthLeft,
    required this.coins,
    required this.finishTaskCount,
  });

  final String dac;
  final String deviceId;
  final String tenantId;
  final String nickName;

  /// 充电奖励单位（如“分钟”）。
  final String chargeUnit;

  /// 日/周/月已获得的充电奖励次数；-1 的 left 表示不限。
  final num chargeDayCount;
  final num chargeDayLeft;
  final num chargeWeekCount;
  final num chargeWeekLeft;
  final num chargeMonthCount;
  final num chargeMonthLeft;

  /// 金币余额。
  final num coins;

  /// 已完成任务数。
  final num finishTaskCount;

  static String _leftText(num left) => left < 0 ? '不限' : '$left';

  /// 「已用/剩余」展示文本，如 `25 / 不限`。
  String get dayText => '$chargeDayCount / ${_leftText(chargeDayLeft)}';
  String get weekText => '$chargeWeekCount / ${_leftText(chargeWeekLeft)}';
  String get monthText => '$chargeMonthCount / ${_leftText(chargeMonthLeft)}';

  factory BonusCoinsInfo.fromJson(Map<String, dynamic> json) {
    final tokenInfo = json['tokenInfo'];
    final bonus = json['bonus'];
    final charge = bonus is Map ? bonus['CHARGE'] : null;
    final chargeMap = charge is Map ? charge : const {};
    final coins = json['coins'];
    return BonusCoinsInfo(
      dac: '${json['dac'] ?? ''}',
      deviceId: '${json['deviceId'] ?? ''}',
      tenantId: '${json['tenantId'] ?? ''}',
      nickName: tokenInfo is Map ? '${tokenInfo['nickname'] ?? ''}' : '',
      chargeUnit: '${chargeMap['bonusUnit'] ?? ''}',
      chargeDayCount: (chargeMap['dayCount'] as num?) ?? 0,
      chargeDayLeft: (chargeMap['dayLeft'] as num?) ?? 0,
      chargeWeekCount: (chargeMap['weekCount'] as num?) ?? 0,
      chargeWeekLeft: (chargeMap['weekLeft'] as num?) ?? 0,
      chargeMonthCount: (chargeMap['monthCount'] as num?) ?? 0,
      chargeMonthLeft: (chargeMap['monthLeft'] as num?) ?? 0,
      coins: coins is Map ? (coins['coins'] as num?) ?? 0 : 0,
      finishTaskCount: (json['finishTaskCount'] as num?) ?? 0,
    );
  }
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
