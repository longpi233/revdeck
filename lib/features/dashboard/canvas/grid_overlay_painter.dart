import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/grid_layout_math.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

/// Draws the resolved square-cell editor grid (minor 1-cell lines and subtle
/// 5-cell major subdivisions) plus active alignment snap guides.
class GridOverlayPainter extends CustomPainter {
  const GridOverlayPainter({
    required this.metrics,
    required this.showGrid,
    this.guides = const <GridSnapGuide>[],
    this.minorColor = const Color(0x1EFFFFFF),
    this.majorColor = const Color(0x3DFFFFFF),
    this.guideColor = const Color(0xFF4CC9F0),
    this.centerGuideColor = const Color(0xFFFF6B9D),
  });

  final GridRuntimeMetrics metrics;
  final bool showGrid;
  final List<GridSnapGuide> guides;
  final Color minorColor;
  final Color majorColor;
  final Color guideColor;
  final Color centerGuideColor;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = metrics.pitch;
    if (showGrid) {
      final minorPaint = Paint()
        ..color = minorColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;
      final majorPaint = Paint()
        ..color = majorColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;

      for (var column = 0; column <= metrics.columns; column++) {
        final x = metrics.origin.dx + column * pitch;
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, size.height),
          column % 5 == 0 ? majorPaint : minorPaint,
        );
      }
      for (var row = 0; row <= metrics.rows; row++) {
        final y = metrics.origin.dy + row * pitch;
        canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          row % 5 == 0 ? majorPaint : minorPaint,
        );
      }
    }

    for (final guide in guides) {
      final paint = Paint()
        ..color = guide.isCanvasCenter ? centerGuideColor : guideColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = guide.isCanvasCenter ? 1.5 : 1.25;
      final isScreenVertical = metrics.isLandscape
          ? guide.axis == GridGuideAxis.horizontal
          : guide.axis == GridGuideAxis.vertical;
      if (isScreenVertical) {
        final x = metrics.origin.dx + guide.positionCells * pitch;
        final startY = metrics.origin.dy + guide.startCells * pitch;
        final endY = metrics.origin.dy + guide.endCells * pitch;
        _drawDashedLine(canvas, Offset(x, startY), Offset(x, endY), paint);
      } else {
        final y = metrics.origin.dy + guide.positionCells * pitch;
        final startX = metrics.origin.dx + guide.startCells * pitch;
        final endX = metrics.origin.dx + guide.endCells * pitch;
        _drawDashedLine(canvas, Offset(startX, y), Offset(endX, y), paint);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLength = 5.0;
    const gapLength = 3.0;
    final delta = end - start;
    final distance = delta.distance;
    if (distance <= 0.1) return;
    final direction = delta / distance;
    var drawn = 0.0;
    while (drawn < distance) {
      final nextEnd = (drawn + dashLength).clamp(0.0, distance);
      canvas.drawLine(
        start + direction * drawn,
        start + direction * nextEnd,
        paint,
      );
      drawn += dashLength + gapLength;
    }
  }

  @override
  bool shouldRepaint(covariant GridOverlayPainter oldDelegate) {
    return oldDelegate.metrics != metrics ||
        oldDelegate.showGrid != showGrid ||
        oldDelegate.guides != guides ||
        oldDelegate.minorColor != minorColor ||
        oldDelegate.majorColor != majorColor;
  }
}
