import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';

/// Renders circular (`arc_gauge`) and semicircular (`semi_gauge`) dial tracks,
/// tick marks, redline zone, active progress arc, and indicator needle.
class GaugePainter extends CustomPainter {
  const GaugePainter({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.trackColor,
    required this.warningColor,
    required this.redline,
    required this.semi,
    this.tickColor,
    this.precision = 0,
    this.showTicks = true,
    this.needleStyle = 'center',
  });

  final double? value;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;
  final Color warningColor;
  final double? redline;
  final bool semi;
  final Color? tickColor;
  final int precision;
  final bool showTicks;
  final String needleStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = semi
        ? Offset(size.width / 2, size.height * 0.74)
        : Offset(size.width / 2, size.height / 2);
    final radius = math.max(
      0.0,
      math.min(size.width / 2, semi ? size.height * 0.66 : size.height / 2) - 8,
    );
    if (radius <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = semi ? math.pi : math.pi * 0.75;
    final sweep = semi ? math.pi : math.pi * 1.5;
    final strokeWidth = math.max(3.0, radius * 0.095);
    final span = math.max(0.0001, max - min);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawArc(rect, start, sweep, false, trackPaint);

    // Optional redline danger zone arc from redline -> max.
    if (redline != null) {
      final redlineProgress = ((redline! - min) / span).clamp(0.0, 1.0);
      final redlineStart = start + sweep * redlineProgress;
      final redlineSweep = math.max(0.03, sweep * (1.0 - redlineProgress));
      canvas.drawArc(
        rect,
        redlineStart,
        redlineSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth * 0.55
          ..color = warningColor.withAlpha(190),
      );
    }

    if (value != null) {
      final normalized = ((value! - min) / span).clamp(0.0, 1.0);
      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth
        ..color = color;
      if (normalized > 0.001) {
        canvas.drawArc(rect, start, sweep * normalized, false, progressPaint);
      }
      final angle = start + sweep * normalized;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final needlePaint = Paint()
        ..color = color
        ..strokeWidth = math.max(1.5, radius * 0.036)
        ..strokeCap = StrokeCap.round;
      if (needleStyle == 'outer') {
        canvas.drawLine(
          center + dir * (radius * 0.52),
          center + dir * (radius * 0.88),
          needlePaint,
        );
      } else {
        canvas.drawLine(center, center + dir * (radius * 0.72), needlePaint);
        canvas.drawCircle(center, math.max(2.5, radius * 0.055), needlePaint);
      }
    }

    // Crisp major & minor tick marks drawn inside the dial rim.
    if (showTicks && radius >= 18) {
      final baseColor = tickColor ?? const Color(0xFFB0BAC9);
      final majorPaint = Paint()
        ..color = baseColor.withAlpha(220)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      final minorPaint = Paint()
        ..color = baseColor.withAlpha(140)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round;
      final majorDivisions = 8;
      final totalSubSteps = majorDivisions * 2;
      final majorInner = radius - strokeWidth * 1.48;
      final minorInner = radius - strokeWidth * 1.15;
      final outer = radius - strokeWidth * 0.52;
      for (var i = 0; i <= totalSubSteps; i++) {
        final isMajor = i.isEven;
        final angle = start + sweep * (i / totalSubSteps);
        final unit = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          center + unit * (isMajor ? majorInner : minorInner),
          center + unit * outer,
          isMajor ? majorPaint : minorPaint,
        );
      }
      if (radius >= 42) {
        final labelDist = radius - strokeWidth * 2.18;
        final labelStyle = TextStyle(
          color: baseColor.withAlpha(225),
          fontSize: math.max(8.0, math.min(10.5, radius * 0.13)),
          fontWeight: FontWeight.w600,
        );
        final labelSteps = radius >= 64 ? 4 : 2;
        final digits = scaleTickDecimals(min, max, labelSteps, precision);
        for (var i = 0; i <= labelSteps; i++) {
          final frac = i / labelSteps;
          final angle = start + sweep * frac;
          final tickVal = min + (max - min) * frac;
          final painter = TextPainter(
            text: TextSpan(
              text: tickVal.toStringAsFixed(digits),
              style: labelStyle,
            ),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          final pos =
              center + Offset(math.cos(angle), math.sin(angle)) * labelDist;
          painter.paint(
            canvas,
            Offset(pos.dx - painter.width / 2, pos.dy - painter.height / 2),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.warningColor != warningColor ||
        oldDelegate.redline != redline ||
        oldDelegate.semi != semi ||
        oldDelegate.tickColor != tickColor ||
        oldDelegate.precision != precision ||
        oldDelegate.showTicks != showTicks ||
        oldDelegate.needleStyle != needleStyle;
  }
}
