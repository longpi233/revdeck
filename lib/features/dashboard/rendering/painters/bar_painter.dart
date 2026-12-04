import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Renders horizontal or vertical rounded progress bars with optional
/// warning/critical threshold markers and scale ticks.
class BarPainter extends CustomPainter {
  const BarPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.vertical = false,
    this.showTicks = true,
    this.tickColor,
    this.majorTickDivisions = 4,
    this.warningProgress,
    this.criticalProgress,
    this.warningColor,
    this.criticalColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final bool vertical;
  final bool showTicks;
  final Color? tickColor;
  final int majorTickDivisions;
  final double? warningProgress;
  final double? criticalProgress;
  final Color? warningColor;
  final Color? criticalColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final radius = Radius.circular(math.min(size.width, size.height) / 2);
    final trackRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    final clamped = progress.clamp(0.0, 1.0);
    final fillRect = vertical
        ? Rect.fromLTWH(
            0,
            size.height * (1 - clamped),
            size.width,
            size.height * clamped,
          )
        : Rect.fromLTWH(0, 0, size.width * clamped, size.height);

    canvas.save();
    canvas.clipRRect(trackRect);
    canvas.drawRect(fillRect, Paint()..color = color);

    final length = vertical ? size.height : size.width;
    final thickness = vertical ? size.width : size.height;
    if (showTicks && length >= 32 && thickness >= 8 && majorTickDivisions > 1) {
      final baseTick = tickColor ?? Colors.white;
      final majorPaint = Paint()
        ..color = baseTick.withAlpha(195)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final minorPaint = Paint()
        ..color = baseTick.withAlpha(125)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round;
      final majorLen = math.max(3.0, math.min(9.0, thickness * 0.36));
      final minorLen = math.max(2.0, math.min(6.0, thickness * 0.22));
      final totalSteps = majorTickDivisions * 2;
      for (var i = 1; i < totalSteps; i++) {
        final t = i / totalSteps;
        final isMajor = i.isEven;
        final paint = isMajor ? majorPaint : minorPaint;
        final len = isMajor ? majorLen : minorLen;
        if (vertical) {
          final y = size.height * (1 - t);
          canvas.drawLine(
            Offset(size.width - len, y),
            Offset(size.width, y),
            paint,
          );
        } else {
          final x = size.width * t;
          canvas.drawLine(
            Offset(x, size.height - len),
            Offset(x, size.height),
            paint,
          );
        }
      }
    }

    void drawMarker(double? normalized, Color? markerColor) {
      if (normalized == null || markerColor == null) return;
      final t = normalized.clamp(0.0, 1.0);
      final paint = Paint()
        ..color = markerColor.withAlpha(210)
        ..strokeWidth = 2;
      if (vertical) {
        final y = size.height * (1 - t);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      } else {
        final x = size.width * t;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    }

    drawMarker(warningProgress, warningColor);
    drawMarker(criticalProgress, criticalColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.vertical != vertical ||
      oldDelegate.showTicks != showTicks ||
      oldDelegate.tickColor != tickColor ||
      oldDelegate.majorTickDivisions != majorTickDivisions ||
      oldDelegate.warningProgress != warningProgress ||
      oldDelegate.criticalProgress != criticalProgress ||
      oldDelegate.warningColor != warningColor ||
      oldDelegate.criticalColor != criticalColor;
}
