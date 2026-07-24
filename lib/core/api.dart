import 'dart:convert';

import 'package:http/http.dart' as http;

import 'constants.dart';
import 'models.dart';

/// API 调用失败（HTTP 非 2xx 或网络错误）。
class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  /// 0 表示网络层错误，无 HTTP 状态码。
  final int statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() =>
      statusCode == 0 ? '网络错误: $message' : 'HTTP $statusCode: $message';
}

/// 微信 code 兑换 token 的结果。
class LoginSession {
  LoginSession({
    required this.accessToken,
    required this.openId,
    required this.unionId,
  });

  final String accessToken;
  final String openId;
  final String unionId;
}

/// 云端 API 客户端。
class XiangApi {
  XiangApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 15);

  Map<String, String> _publicHeaders() => {
        'source': '0',
        'x-requested-with': 'com.tencent.mm',
        'referer': AppConstants.referer,
        'user-agent': AppConstants.userAgent,
      };

  Map<String, String> _authHeaders(String token) => {
        ..._publicHeaders(),
        'authorization': 'Bearer $token',
        'content-type': 'application/json; charset=UTF-8',
      };

  Never _throwFor(http.Response res) {
    var body = res.body;
    if (body.length > 200) body = '${body.substring(0, 200)}...';
    throw ApiException(res.statusCode, body);
  }

  Map<String, dynamic> _decodeJson(http.Response res) {
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException(res.statusCode, '响应不是 JSON 对象');
  }

  /// 微信 OAuth code → JWT。
  ///
  /// 注意：此请求的 authorization 头固定为 `Bearer null`。
  Future<LoginSession> loginWithCode({
    required String code,
    required String dac,
  }) async {
    final uri = Uri.parse(
        '${AppConstants.baseUrl}/v2/customer-manager/wechat/login-session');
    final body = jsonEncode({
      'code': code,
      'appId': AppConstants.wechatAppId,
      'loginType': 'OFA',
      'entryData': jsonEncode({
        'chargeVersion': AppConstants.chargeVersion,
        'dac': dac,
      }),
      'dac': dac,
    });
    http.Response res;
    try {
      res = await _client
          .post(uri,
              headers: {
                ..._publicHeaders(),
                'authorization': 'Bearer null',
                'content-type': 'application/json; charset=UTF-8',
              },
              body: body)
          .timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
    final json = _decodeJson(res);
    // 响应可能是 {code, data:{accessToken,...}} 或直接平铺
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final token = '${data['accessToken'] ?? ''}';
    if (token.isEmpty) {
      throw ApiException(res.statusCode, '响应中未找到 accessToken: ${res.body}');
    }
    return LoginSession(
      accessToken: token,
      openId: '${data['openId'] ?? ''}',
      unionId: '${data['unionId'] ?? ''}',
    );
  }

  /// 拉取延时任务。
  Future<DelayTask> pullTask(String token) async {
    final uri = Uri.parse(
        '${AppConstants.baseUrl}/v2/adv-task-manager/customer/task-pull?bonusTypeCode=CHARGE');
    http.Response res;
    try {
      res = await _client.get(uri, headers: _authHeaders(token)).timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
    final json = _decodeJson(res);
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final task = DelayTask.fromJson(data);
    if (task.taskId.isEmpty) {
      throw ApiException(res.statusCode, '响应中未找到 taskId: ${res.body}');
    }
    return task;
  }

  /// 延时一次：充电结束时间延后 [delayTime] 分钟。
  Future<void> delayOnce({
    required String token,
    required String taskId,
    required int delayTime,
  }) async {
    final uri = Uri.parse(
        '${AppConstants.baseUrl}/v2/adv-task-manager/customer/task-finish-delay/$taskId');
    http.Response res;
    try {
      res = await _client
          .put(uri,
              headers: _authHeaders(token),
              body: jsonEncode({
                'taskId': taskId,
                'bonusTypeCode': 'CHARGE',
                'delayTime': delayTime,
              }))
          .timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
  }

  /// 当前充电会话；无会话（404）返回 null。
  Future<ChargeSession?> activeSession(String token) async {
    final uri =
        Uri.parse('${AppConstants.baseUrl}/v2/charge/charge-sessions/active');
    http.Response res;
    try {
      res = await _client.get(uri, headers: _authHeaders(token)).timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
    final json = _decodeJson(res);
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return ChargeSession.fromJson(data);
  }

  /// 账户/设备充电奖励信息（task-bonus-coins）。
  Future<BonusCoinsInfo> taskBonusCoins(String token) async {
    final uri = Uri.parse(
        '${AppConstants.baseUrl}/v2/adv-task-manager/customer/task-bonus-coins');
    http.Response res;
    try {
      res = await _client.get(uri, headers: _authHeaders(token)).timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
    final json = _decodeJson(res);
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return BonusCoinsInfo.fromJson(data);
  }

  /// 用户资料 / token 探活。401/403 由调用方判定 token 过期。
  Future<VipUser> vipUser(String token) async {
    final uri = Uri.parse(
        '${AppConstants.baseUrl}/v2/adv-task-manager/customer/vipuser');
    http.Response res;
    try {
      res = await _client.get(uri, headers: _authHeaders(token)).timeout(_timeout);
    } catch (e) {
      throw ApiException(0, '$e');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) _throwFor(res);
    final json = _decodeJson(res);
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return VipUser.fromJson(data);
  }
}
