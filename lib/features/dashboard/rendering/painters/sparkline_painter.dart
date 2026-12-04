import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';

/// Renders a lightweight rolling trend sparkline with Y/X axes, tick labels,
/// horizontal grid guides, gradient area fill, crisp stroke, and active dot.
class SparklinePainter extends CustomPainter {
  const SparklinePainter({
    required this.values,
    required this.min,
    required this.max,
    required this.color,
    required this.trackColor,
    this.precision = 0,
    this.showAxis = true,
  });

  final List<double> values;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;
  final int precision;
  final bool showAxis;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final showLabels = showAxis && size.width >= 84 && size.height >= 40;
    final leftInset = showAxis ? (showLabels ? 36.0 : 5.0) : 0.0;
    final topInset = showAxis ? 6.0 : 0.0;
    final bottomInset = showAxis ? 6.0 : 0.0;
    final rightInset = showAxis ? 4.0 : 0.0;
    final plotRect = Rect.fromLTRB(
      leftInset,
      topInset,
      math.max(leftInset + 4, size.width - rightInset),
      math.max(topInset + 4, size.height - bottomInset),
    );

    if (showAxis) {
      final axisPaint = Paint()
        ..color = trackColor.withAlpha(185)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      final gridPaint = Paint()
        ..color = trackColor.withAlpha(85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      // Left Y-axis and bottom X-axis lines.
      canvas.drawLine(plotRect.topLeft, plotRect.bottomLeft, axisPaint);
      canvas.drawLine(plotRect.bottomLeft, plotRect.bottomRight, axisPaint);

      final divisions = showLabels
          ? (size.height >= 96 ? 4 : (size.height >= 48 ? 2 : 1))
          : 2;
      final labelDigits = scaleTickDecimals(min, max, divisions, precision);
      final labelStyle = TextStyle(
        color: trackColor.withAlpha(215),
        fontSize: 9,
        fontWeight: FontWeight.w600,
      );

      for (var index = 0; index <= divisions; index++) {
        final fraction = index / divisions;
        final y = plotRect.top + plotRect.height * fraction;
        if (index < divisions) {
          canvas.drawLine(
            Offset(plotRect.left, y),
            Offset(plotRect.right, y),
            gridPaint,
          );
        }
        // Small Y-axis tick pip.
        canvas.drawLine(
          Offset(plotRect.left - 3, y),
          Offset(plotRect.left, y),
          axisPaint,
        );
        if (showLabels) {
          final tickValue = max - (max - min) * fraction;
          final tp = TextPainter(
            text: TextSpan(
              text: tickValue.toStringAsFixed(labelDigits),
              style: labelStyle,
            ),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout(maxWidth: math.max(12, leftInset - 5));
          final drawY = (y - tp.height / 2)
              .clamp(0.0, math.max(0.0, size.height - tp.height))
              .toDouble();
          tp.paint(canvas, Offset(math.max(0, leftInset - tp.width - 5), drawY));
        }
      }
    }
    if (values.length < 2) return;

    final path = Path();
    final range = math.max(0.0001, max - min);
    Offset? lastPoint;
    for (var index = 0; index < values.length; index++) {
      final x =
          plotRect.left + plotRect.width * index / (values.length - 1);
      final normalized = ((values[index] - min) / range).clamp(0.0, 1.0);
      final y = plotRect.bottom - plotRect.height * normalized;
      lastPoint = Offset(x, y);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(plotRect.right, plotRect.bottom)
      ..lineTo(plotRect.left, plotRect.bottom)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color.withAlpha(90), color.withAlpha(4)],
        ).createShader(plotRect),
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
      oldDelegate.precision != precision ||
      oldDelegate.showAxis != showAxis;
}
