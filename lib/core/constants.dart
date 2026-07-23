/// 全局常量：云端地址、微信 AppId、默认座椅、公共请求头等。
class AppConstants {
  AppConstants._();

  static const String appName = '上海火车站自动续电';
  static const String appVersion = '1.0.0';

  static const String baseUrl = 'https://cloud.veryxiang.com';
  static const String wechatAppId = 'wxe75550255c42045f';
  static const String chargeVersion = '/webapp/m3/index';

  static const String defaultDac =
      'SHANGHAIRAILWAY-ARM8-351702910060314-0-0-627c32ad';
  static const String defaultSeatName = '上海火车站 ARM8';

  static const String referer =
      'https://cloud.veryxiang.com/webapp/m3/index.html';
  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 16; PJX110 Build/UKQ1.231108.001; wv) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 '
      'Chrome/146.0.7680.178 Mobile Safari/537.36 XWEB/1460249 '
      'MMWEBSDK/20260502 MMWEBID/9979 MicroMessenger/8.0.76.3141 '
      'NetType/5G Language/zh_CN';

  /// 历史日志持久化条数上限。
  static const int maxLogEntries = 500;
}
