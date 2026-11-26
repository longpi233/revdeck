import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';

/// Pure Dart 2D dimensions in logical pixels (dp).
/// Keeps domain geometry completely independent of Flutter / `dart:ui`.
@immutable
class GridSize {
  const GridSize(this.width, this.height);

  final double width;
  final double height;

  @override
  bool operator ==(Object other) =>
      other is GridSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'GridSize($width, $height)';
}

/// Pure Dart 2D point / offset in logical pixels (dp).
@immutable
class GridPoint {
  const GridPoint(this.dx, this.dy);

  static const zero = GridPoint(0, 0);

  final double dx;
  final double dy;

  @override
  bool operator ==(Object other) =>
      other is GridPoint && other.dx == dx && other.dy == dy;

  @override
  int get hashCode => Object.hash(dx, dy);

  @override
  String toString() => 'GridPoint($dx, $dy)';
}

/// Pure Dart pixel rectangle in logical pixels (dp).
@immutable
class GridPixelRect {
  const GridPixelRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  GridSize get size => GridSize(width, height);
  GridPoint get topLeft => GridPoint(left, top);
  GridPoint get center => GridPoint(left + width / 2, top + height / 2);

  @override
  bool operator ==(Object other) =>
      other is GridPixelRect &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() =>
      'GridPixelRect(left: $left, top: $top, width: $width, height: $height)';
}

/// Integer cell bounds describing the fully visible or total grid coverage.
@immutable
class GridCellBounds {
  const GridCellBounds({
    required this.minX,
    required this.minY,
    required this.endX,
    required this.endY,
  });

  final int minX;
  final int minY;
  final int endX;
  final int endY;

  int get width => math.max(1, endX - minX);
  int get height => math.max(1, endY - minY);
}

/// Runtime-only derived geometry produced from a [DashboardGridPolicy] and a
/// safe-area viewport. Never serialized back into presets.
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

  final GridSize viewport;
  final double cellSize;
  final double gap;
  final int columns;
  final int rows;
  final GridSize gridSize;
  final GridPoint origin;

  double get pitch => cellSize + gap;
  bool get hasHorizontalClip => origin.dx < 0;
  bool get hasVerticalClip => origin.dy < 0;

  double get cellWidth => cellSize;
  double get cellHeight => cellSize;
  bool get isSquare => (cellWidth - cellHeight).abs() < 0.000001;

  /// Computes the integer cell window that fits completely inside [viewport].
  GridCellBounds visibleBounds() {
    var firstColumn = math.max(0, (-origin.dx / pitch).ceil());
    var firstRow = math.max(0, (-origin.dy / pitch).ceil());
    var endColumn = math.min(
      columns,
      ((viewport.width - origin.dx + gap) / pitch).floor(),
    );
    var endRow = math.min(
      rows,
      ((viewport.height - origin.dy + gap) / pitch).floor(),
    );
    if (endColumn <= firstColumn) {
      firstColumn = 0;
      endColumn = 1;
    }
    if (endRow <= firstRow) {
      firstRow = 0;
      endRow = 1;
    }
    return GridCellBounds(
      minX: firstColumn,
      minY: firstRow,
      endX: endColumn,
      endY: endRow,
    );
  }

  /// Total derived grid bounds `[0, columns) x [0, rows)`.
  GridCellBounds totalBounds() =>
      GridCellBounds(minX: 0, minY: 0, endX: columns, endY: rows);

  @override
  bool operator ==(Object other) =>
      other is GridRuntimeMetrics &&
      other.viewport == viewport &&
      other.cellSize == cellSize &&
      other.gap == gap &&
      other.columns == columns &&
      other.rows == rows &&
      other.gridSize == gridSize &&
      other.origin == origin;

  @override
  int get hashCode =>
      Object.hash(viewport, cellSize, gap, columns, rows, gridSize, origin);
}

/// Resolves a [DashboardGridPolicy] against a logical viewport using a single
/// scalar square `cellSize`, runtime-derived `columns` / `rows`, and centered
/// symmetric clipping.
class GridPolicyResolver {
  const GridPolicyResolver(this.policy);

  final DashboardGridPolicy policy;

  GridRuntimeMetrics resolve(GridSize viewport) {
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
      viewport: GridSize(width, height),
      cellSize: cellSize,
      gap: gap,
      columns: columns,
      rows: rows,
      gridSize: GridSize(gridWidth, gridHeight),
      origin: GridPoint((width - gridWidth) / 2, (height - gridHeight) / 2),
    );
  }

  GridPixelRect pixelRectFor(DashboardRect rect, GridRuntimeMetrics metrics) {
    final pitch = metrics.pitch;
    final left = metrics.origin.dx + rect.x * pitch;
    final top = metrics.origin.dy + rect.y * pitch;
    final width =
        rect.w * metrics.cellSize + math.max(0, rect.w - 1) * metrics.gap;
    final height =
        rect.h * metrics.cellSize + math.max(0, rect.h - 1) * metrics.gap;
    return GridPixelRect(left: left, top: top, width: width, height: height);
  }

  DashboardRect clampRect(
    DashboardRect rect,
    GridRuntimeMetrics metrics, {
    int minWidth = 1,
    int minHeight = 1,
    bool keepFullyVisible = false,
  }) {
    final bounds = keepFullyVisible
        ? metrics.visibleBounds()
        : metrics.totalBounds();
    final availableWidth = bounds.width;
    final availableHeight = bounds.height;
    final safeWidth = rect.w.clamp(
      minWidth.clamp(1, availableWidth),
      availableWidth,
    );
    final safeHeight = rect.h.clamp(
      minHeight.clamp(1, availableHeight),
      availableHeight,
    );
    final maxX = bounds.endX - safeWidth;
    final maxY = bounds.endY - safeHeight;

    return rect.copyWith(
      x: rect.x.clamp(bounds.minX, maxX),
      y: rect.y.clamp(bounds.minY, maxY),
      w: safeWidth,
      h: safeHeight,
    );
  }
}
