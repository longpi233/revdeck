import 'dart:math' as math;

import 'package:flutter/material.dart';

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

    // Subtle major tick marks when enabled and dial is large enough to read.
    if (showTicks && radius >= 28) {
      final tickPaint = Paint()
        ..color = (tickColor ?? trackColor).withAlpha(160)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      const majorTicks = 8;
      final inner = radius - strokeWidth * 0.95;
      final outer = radius - strokeWidth * 0.55;
      for (var i = 0; i <= majorTicks; i++) {
        final angle = start + sweep * (i / majorTicks);
        final unit = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          center + unit * inner,
          center + unit * outer,
          tickPaint,
        );
      }
    }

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
        oldDelegate.showTicks != showTicks ||
        oldDelegate.needleStyle != needleStyle;
  }
}
