import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Renders a lightweight rolling trend sparkline with subtle horizontal grid
/// guides, vertical gradient area fill, crisp stroke, and active endpoint dot.
class SparklinePainter extends CustomPainter {
  const SparklinePainter({
    required this.values,
    required this.min,
    required this.max,
    required this.color,
    required this.trackColor,
    this.showAxis = true,
  });

  final List<double> values;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;
  final bool showAxis;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (showAxis) {
      final gridPaint = Paint()
        ..color = trackColor.withAlpha(80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (var index = 1; index < 4; index++) {
        final y = size.height * index / 4;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }
    if (values.length < 2) return;

    final path = Path();
    final range = math.max(0.0001, max - min);
    Offset? lastPoint;
    for (var index = 0; index < values.length; index++) {
      final x = size.width * index / (values.length - 1);
      final normalized = ((values[index] - min) / range).clamp(0.0, 1.0);
      final y = size.height * (1 - normalized);
      lastPoint = Offset(x, y);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color.withAlpha(90), color.withAlpha(4)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (lastPoint != null) {
      canvas.drawCircle(lastPoint, 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.min != min ||
      oldDelegate.max != max ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.showAxis != showAxis;
}
