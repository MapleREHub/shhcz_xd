import 'dart:convert';

/// 解析座椅 ID（dac）。
///
/// 支持两种输入：
/// - 完整二维码链接，如
///   `https://cloud.veryxiang.com/webapp/m3/index.html?state=SHANGHAIRAILWAY-ARM8-...`
/// - 直接粘贴的 dac 字符串（含 `SHANGHAIRAILWAY-` 前缀）
///
/// 解析失败返回 null。
String? parseDac(String input) {
  final t = input.trim();
  if (t.isEmpty) return null;

  // 1) 形如 URL，优先取 query 参数 state
  if (t.contains('state=')) {
    final uri = Uri.tryParse(t);
    final state = uri?.queryParameters['state'];
    if (state != null && state.isNotEmpty) return state;
  }

  // 2) 直接就是 dac
  if (t.startsWith('SHANGHAIRAILWAY-')) return t;

  // 3) 兜底：从任意文本中提取 dac 片段
  final m = RegExp(r'SHANGHAIRAILWAY-[A-Za-z0-9\-]+').firstMatch(t);
  return m?.group(0);
}

/// 解码 JWT payload，返回 exp（秒级时间戳）。失败返回 null。
int? jwtExp(String token) {
  try {
    final parts = token.trim().split('.');
    if (parts.length != 3) return null;
    final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final map = jsonDecode(payload);
    if (map is! Map) return null;
    final exp = map['exp'];
    if (exp is int) return exp;
    return int.tryParse('$exp');
  } catch (_) {
    return null;
  }
}

/// 把剩余秒数格式化为 `HH:mm:ss` 或 `mm:ss`。
String formatRemaining(int seconds) {
  if (seconds <= 0) return '00:00';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  if (h > 0) return '${two(h)}:${two(m)}:${two(s)}';
  return '${two(m)}:${two(s)}';
}

/// 格式化日期时间为 `yyyy-MM-dd HH:mm:ss`。
String formatDateTime(DateTime dt) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
}

/// 只保留时间部分 `HH:mm:ss`。
String formatTime(DateTime dt) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
}
