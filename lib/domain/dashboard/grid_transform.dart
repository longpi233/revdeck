import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';

@immutable
class GridRuntimeMetrics {
  const GridRuntimeMetrics({
    required this.viewport,
    required this.cellSize,
    required this.gap,
    required this.columns,
    required this.rows,
    required this.gridSize,
    required this.origin,
  });

  final Size viewport;
  final double cellSize;
  final double gap;
  final int columns;
  final int rows;
  final Size gridSize;
  final Offset origin;

  bool get hasHorizontalClip => origin.dx < 0;
  bool get hasVerticalClip => origin.dy < 0;

  double get cellWidth => cellSize;
  double get cellHeight => cellSize;
  bool get isSquare => (cellWidth - cellHeight).abs() < 0.000001;
}

class GridTransform {
  const GridTransform(this.policy);

  final DashboardGridPolicy policy;

  GridRuntimeMetrics resolve(Size viewport) {
    final width = math.max(1.0, viewport.width);
    final height = math.max(1.0, viewport.height);
    final shortAxis = math.min(width, height);
    final minCell = math.max(0.5, policy.minCellSizeDp);
    final maxCell = math.max(minCell, policy.maxCellSizeDp);
    final unclampedCellSize =
        policy.sizingMode == DashboardSizingMode.adaptiveTargetDensity
        ? shortAxis / math.max(1, policy.targetShortAxisCells)
        : policy.cellSizeDp;
    final cellSize = unclampedCellSize.clamp(minCell, maxCell).toDouble();
    final gap = math.max(0.0, policy.gap).toDouble();
    final pitch = cellSize + gap;
    final columns = math.max(1, ((width + gap) / pitch).round()).toInt();
    final rows = math.max(1, ((height + gap) / pitch).round()).toInt();
    final gridWidth = columns * cellSize + math.max(0, columns - 1) * gap;
    final gridHeight = rows * cellSize + math.max(0, rows - 1) * gap;

    return GridRuntimeMetrics(
      viewport: Size(width, height),
      cellSize: cellSize,
      gap: gap,
      columns: columns,
      rows: rows,
      gridSize: Size(gridWidth, gridHeight),
      origin: Offset((width - gridWidth) / 2, (height - gridHeight) / 2),
    );
  }

  Rect rectFor(DashboardRect rect, GridRuntimeMetrics metrics) {
    final pitch = metrics.cellSize + metrics.gap;
    final left = metrics.origin.dx + rect.x * pitch;
    final top = metrics.origin.dy + rect.y * pitch;
    final width =
        rect.w * metrics.cellSize + math.max(0, rect.w - 1) * metrics.gap;
    final height =
        rect.h * metrics.cellSize + math.max(0, rect.h - 1) * metrics.gap;
    return Rect.fromLTWH(left, top, width, height);
  }

  DashboardRect clampRect(
    DashboardRect rect,
    GridRuntimeMetrics metrics, {
    int minWidth = 1,
    int minHeight = 1,
    bool keepFullyVisible = false,
  }) {
    var firstColumn = 0;
    var firstRow = 0;
    var endColumn = metrics.columns;
    var endRow = metrics.rows;
    if (keepFullyVisible) {
      final pitch = metrics.cellSize + metrics.gap;
      firstColumn = math.max(0, (-metrics.origin.dx / pitch).ceil());
      firstRow = math.max(0, (-metrics.origin.dy / pitch).ceil());
      endColumn = math.min(
        metrics.columns,
        ((metrics.viewport.width - metrics.origin.dx + metrics.gap) / pitch)
            .floor(),
      );
      endRow = math.min(
        metrics.rows,
        ((metrics.viewport.height - metrics.origin.dy + metrics.gap) / pitch)
            .floor(),
      );
    }
    // On a sub-cell viewport full visibility cannot be represented by integer
    // cells. Keep one centered cell rather than producing invalid dimensions.
    if (endColumn <= firstColumn) {
      firstColumn = 0;
      endColumn = 1;
    }
    if (endRow <= firstRow) {
      firstRow = 0;
      endRow = 1;
    }
    final availableWidth = endColumn - firstColumn;
    final availableHeight = endRow - firstRow;
    final safeWidth = rect.w.clamp(
      minWidth.clamp(1, availableWidth),
      availableWidth,
    );
    final safeHeight = rect.h.clamp(
      minHeight.clamp(1, availableHeight),
      availableHeight,
    );
    final minX = firstColumn;
    final minY = firstRow;
    final maxX = endColumn - safeWidth;
    final maxY = endRow - safeHeight;

    return rect.copyWith(
      x: rect.x.clamp(minX, maxX),
      y: rect.y.clamp(minY, maxY),
      w: safeWidth,
      h: safeHeight,
    );
  }
}
