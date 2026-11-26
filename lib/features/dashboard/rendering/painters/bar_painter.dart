import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Renders horizontal or vertical rounded progress bars with optional
/// warning/critical threshold markers.
class BarPainter extends CustomPainter {
  const BarPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.vertical = false,
    this.warningProgress,
    this.criticalProgress,
    this.warningColor,
    this.criticalColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final bool vertical;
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
      oldDelegate.warningProgress != warningProgress ||
      oldDelegate.criticalProgress != criticalProgress;
}
