import 'package:flutter_test/flutter_test.dart';
import 'package:shhcz_xd/core/constants.dart';
import 'package:shhcz_xd/core/utils.dart';

void main() {
  group('parseDac', () {
    test('解析完整二维码链接', () {
      const url =
          'https://cloud.veryxiang.com/webapp/m3/index.html?state=SHANGHAIRAILWAY-ARM8-351702910060314-0-0-627c32ad';
      expect(parseDac(url),
          'SHANGHAIRAILWAY-ARM8-351702910060314-0-0-627c32ad');
    });

    test('解析直接粘贴的 dac', () {
      expect(parseDac('  ${AppConstants.defaultDac}  '),
          AppConstants.defaultDac);
    });

    test('从混杂文本中提取 dac', () {
      expect(parseDac('seat: SHANGHAIRAILWAY-ARM8-123-0-0-abc end'),
          'SHANGHAIRAILWAY-ARM8-123-0-0-abc');
    });

    test('空输入与无效输入返回 null', () {
      expect(parseDac(''), isNull);
      expect(parseDac('   '), isNull);
      expect(parseDac('https://example.com'), isNull);
    });
  });

  group('jwtExp', () {
    // payload: {"exp": 2000000000}，无签名
    const token =
        'eyJhbGciOiJIUzI1NiJ9.eyJleHAiOjIwMDAwMDAwMDB9.signature';

    test('解析 JWT exp', () {
      expect(jwtExp(token), 2000000000);
    });

    test('非法 token 返回 null', () {
      expect(jwtExp('not-a-jwt'), isNull);
      expect(jwtExp('a.b'), isNull);
      expect(jwtExp(''), isNull);
    });
  });

  group('formatRemaining', () {
    test('格式化倒计时', () {
      expect(formatRemaining(0), '00:00');
      expect(formatRemaining(-5), '00:00');
      expect(formatRemaining(65), '01:05');
      expect(formatRemaining(3600 + 2 * 60 + 3), '01:02:03');
    });
  });
}
