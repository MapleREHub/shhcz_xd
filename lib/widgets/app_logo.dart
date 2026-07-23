import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 应用矢量 Logo：圆角方形渐变（电蓝→青色）+ 白色闪电 + 环绕循环箭头。
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _AppLogoPainter(),
    );
  }
}

class _AppLogoPainter extends CustomPainter {
  static const Color _blue = Color(0xFF1E88FF);
  static const Color _cyan = Color(0xFF00E5FF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.22));

    // 背景渐变
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_blue, _cyan],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    canvas.save();
    canvas.clipRRect(rrect);

    final cx = w / 2;
    final cy = w / 2;

    // 环绕循环箭头（两段带箭头的圆弧）
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    final ringR = w * 0.335;
    final ringRect = Rect.fromCircle(center: Offset(cx, cy), radius: ringR);

    void arcArrow(double startDeg, double endDeg) {
      final start = startDeg * math.pi / 180;
      final sweep = (endDeg - startDeg) * math.pi / 180;
      canvas.drawArc(ringRect, start, sweep, false, ringPaint);
      // 箭头（顺时针方向）
      final a = endDeg * math.pi / 180;
      final tip = Offset(cx + ringR * math.cos(a), cy + ringR * math.sin(a));
      final tangent = Offset(math.sin(a), -math.cos(a));
      final normal = Offset(math.cos(a), math.sin(a));
      final len = w * 0.10;
      final back = tip - tangent * len;
      final wing = len * 0.55;
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(back.dx + normal.dx * wing, back.dy + normal.dy * wing)
        ..lineTo(back.dx - normal.dx * wing, back.dy - normal.dy * wing)
        ..close();
      canvas.drawPath(path, Paint()..color = ringPaint.color);
    }

    arcArrow(-160, -40);
    arcArrow(20, 140);

    // 白色闪电
    final bw = w * 0.34;
    final bh = w * 0.52;
    final bolt = Path()
      ..moveTo(cx + bw * 0.18, cy - bh * 0.50)
      ..lineTo(cx - bw * 0.32, cy + bh * 0.08)
      ..lineTo(cx - bw * 0.02, cy + bh * 0.08)
      ..lineTo(cx - bw * 0.18, cy + bh * 0.50)
      ..lineTo(cx + bw * 0.34, cy - bh * 0.10)
      ..lineTo(cx + bw * 0.02, cy - bh * 0.10)
      ..close();
    canvas.drawPath(bolt, Paint()..color = Colors.white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
