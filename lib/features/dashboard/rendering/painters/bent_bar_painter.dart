import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Renders mirrored curved progress bars used by the Audi-inspired sport
/// combination cluster.
class BentBarPainter extends CustomPainter {
  const BentBarPainter({
    required this.progress,
    required this.color,
    required this.mirror,
  });

  final double progress;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (mirror) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final path = Path()
      ..moveTo(size.width * 0.72, 0)
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.28,
        size.width * 0.28,
        size.height * 0.55,
      )
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.82,
        size.width * 0.78,
        size.height,
      );
    final width = math.max(6.0, size.width * 0.22).toDouble();
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withAlpha(42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0.001) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * clamped),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    if (mirror) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BentBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror;
}
