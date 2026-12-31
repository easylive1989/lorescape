import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';

/// 兩座山與一條蜿蜒的小路，與 App icon 同一個圖形。
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: width,
      height: width * 220 / 320,
      child: CustomPaint(
        painter: _MountainsPainter(
          tokens.clay,
          isDark ? tokens.record : tokens.clay,
        ),
      ),
    );
  }
}

class _MountainsPainter extends CustomPainter {
  const _MountainsPainter(this.color, this.trailColor);

  final Color color;
  final Color trailColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 320, size.height / 220);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(120, 206)
        ..lineTo(14, 206)
        ..lineTo(100, 62)
        ..lineTo(136, 120)
        ..lineTo(196, 14)
        ..lineTo(306, 206)
        ..lineTo(230, 206),
      paint,
    );
    paint.color = trailColor;
    final trail = Path()
      ..moveTo(140, 130)
      ..cubicTo(196, 142, 208, 176, 146, 206);
    for (final metric in trail.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 33) {
        canvas.drawPath(metric.extractPath(start, start + 12), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MountainsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.trailColor != trailColor;
}
