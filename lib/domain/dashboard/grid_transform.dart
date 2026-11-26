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

  /// Whether the physical viewport is wider than tall. Widget rects are
  /// authored in portrait grid coordinates; in landscape the whole layout is
  /// transposed so widgets keep their relative positions and the grid still
  /// fills the rotated viewport.
  bool get isLandscape => viewport.width > viewport.height;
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

  /// Maps an authored (portrait) rect into physical grid coordinates. In
  /// landscape the layout is transposed; the cell pitch is identical because
  /// the cell size derives from the shared short axis, so the transposed grid
  /// exactly fills the rotated viewport.
  DashboardRect toPhysical(DashboardRect rect, GridRuntimeMetrics metrics) {
    if (!metrics.isLandscape) return rect;
    return rect.copyWith(x: rect.y, y: rect.x, w: rect.h, h: rect.w);
  }

  /// Inverse of [toPhysical]: converts a physical rect back into authored
  /// portrait coordinates.
  DashboardRect toLogical(DashboardRect rect, GridRuntimeMetrics metrics) {
    if (!metrics.isLandscape) return rect;
    return rect.copyWith(x: rect.y, y: rect.x, w: rect.h, h: rect.w);
  }

  Rect rectFor(DashboardRect rect, GridRuntimeMetrics metrics) {
    final physical = toPhysical(rect, metrics);
    final pitch = metrics.cellSize + metrics.gap;
    final left = metrics.origin.dx + physical.x * pitch;
    final top = metrics.origin.dy + physical.y * pitch;
    final width =
        physical.w * metrics.cellSize + math.max(0, physical.w - 1) * metrics.gap;
    final height =
        physical.h * metrics.cellSize + math.max(0, physical.h - 1) * metrics.gap;
    return Rect.fromLTWH(left, top, width, height);
  }

  DashboardRect clampRect(
    DashboardRect rect,
    GridRuntimeMetrics metrics, {
    int minWidth = 1,
    int minHeight = 1,
    bool keepFullyVisible = false,
  }) {
    // Clamping runs on the physical grid, then maps back to authored
    // coordinates so the result stays stable across orientation changes.
    final clamped = _clampOnGrid(
      toPhysical(rect, metrics),
      metrics,
      minWidth: minWidth,
      minHeight: minHeight,
      keepFullyVisible: keepFullyVisible,
    );
    return toLogical(clamped, metrics);
  }

  DashboardRect _clampOnGrid(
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
