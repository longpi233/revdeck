import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

/// All eight interactive resize handles around a selected dashboard widget.
enum GridResizeHandle {
  topLeft,
  top,
  topRight,
  right,
  bottomRight,
  bottom,
  bottomLeft,
  left,
}

enum GridGuideAxis { vertical, horizontal }

/// Alignment guide line expressed in grid cell units for crisp rendering.
@immutable
class GridSnapGuide {
  const GridSnapGuide({
    required this.axis,
    required this.positionCells,
    required this.startCells,
    required this.endCells,
    this.isCanvasCenter = false,
  });

  final GridGuideAxis axis;
  final double positionCells;
  final double startCells;
  final double endCells;
  final bool isCanvasCenter;

  @override
  bool operator ==(Object other) =>
      other is GridSnapGuide &&
      other.axis == axis &&
      other.positionCells == positionCells &&
      other.startCells == startCells &&
      other.endCells == endCells &&
      other.isCanvasCenter == isCanvasCenter;

  @override
  int get hashCode =>
      Object.hash(axis, positionCells, startCells, endCells, isCanvasCenter);
}

@immutable
class GridSnapResult {
  const GridSnapResult({
    required this.rect,
    this.guides = const <GridSnapGuide>[],
  });

  final DashboardRect rect;
  final List<GridSnapGuide> guides;
}

/// Pure domain geometry helpers for moving, 8-direction resizing, snapping,
/// alignment guides, overlap detection, and smart placement on the square grid.
abstract final class GridLayoutMath {
  static bool rectsOverlap(DashboardRect a, DashboardRect b) {
    return a.x < b.x + b.w &&
        a.x + a.w > b.x &&
        a.y < b.y + b.h &&
        a.y + a.h > b.y;
  }

  /// Returns IDs of sibling items whose logical rects intersect [targetRect].
  static Set<String> findOverlappingIds({
    required DashboardRect targetRect,
    required String targetItemId,
    required List<DashboardItem> items,
  }) {
    final result = <String>{};
    for (final item in items) {
      if (item.id == targetItemId) continue;
      if (rectsOverlap(targetRect, item.rect)) {
        result.add(item.id);
      }
    }
    return result;
  }

  /// Translates [startRect] by integer grid deltas and clamps within [metrics].
  static DashboardRect moveRect({
    required DashboardRect startRect,
    required int deltaCols,
    required int deltaRows,
    required GridPolicyResolver resolver,
    required GridRuntimeMetrics metrics,
    bool keepFullyVisible = true,
  }) {
    return resolver.clampRect(
      startRect.copyWith(
        x: startRect.x + deltaCols,
        y: startRect.y + deltaRows,
      ),
      metrics,
      keepFullyVisible: keepFullyVisible,
    );
  }

  /// Resizes [startRect] from any of the 8 [GridResizeHandle] anchors while
  /// keeping the opposite edge fixed and enforcing [minWidth]/[minHeight].
  /// When [lockAspect] is true, computes a 1:1 square size in size-space from
  /// the active handle edges while keeping the opposite anchor fixed.
  static DashboardRect resizeRect({
    required DashboardRect startRect,
    required GridResizeHandle handle,
    required int deltaCols,
    required int deltaRows,
    required GridPolicyResolver resolver,
    required GridRuntimeMetrics metrics,
    int minWidth = 2,
    int minHeight = 2,
    bool keepFullyVisible = true,
    bool lockAspect = false,
  }) {
    final bounds = keepFullyVisible
        ? metrics.authoredVisibleBounds()
        : metrics.authoredTotalBounds();
    final safeMinW = minWidth.clamp(1, bounds.width);
    final safeMinH = minHeight.clamp(1, bounds.height);

    var left = startRect.x;
    var top = startRect.y;
    var right = startRect.x + startRect.w;
    var bottom = startRect.y + startRect.h;

    final affectsLeft =
        handle == GridResizeHandle.topLeft ||
        handle == GridResizeHandle.left ||
        handle == GridResizeHandle.bottomLeft;
    final affectsRight =
        handle == GridResizeHandle.topRight ||
        handle == GridResizeHandle.right ||
        handle == GridResizeHandle.bottomRight;
    final affectsTop =
        handle == GridResizeHandle.topLeft ||
        handle == GridResizeHandle.top ||
        handle == GridResizeHandle.topRight;
    final affectsBottom =
        handle == GridResizeHandle.bottomLeft ||
        handle == GridResizeHandle.bottom ||
        handle == GridResizeHandle.bottomRight;

    if (lockAspect) {
      final squareMin = math
          .max(safeMinW, safeMinH)
          .clamp(1, math.min(bounds.width, bounds.height))
          .toInt();
      final hasHorizontal = affectsLeft || affectsRight;
      final hasVertical = affectsTop || affectsBottom;
      final dw = affectsRight ? deltaCols : (affectsLeft ? -deltaCols : 0);
      final dh = affectsBottom ? deltaRows : (affectsTop ? -deltaRows : 0);
      final deltaSize = hasHorizontal && !hasVertical
          ? dw
          : (hasVertical && !hasHorizontal
                ? dh
                : (dw.abs() >= dh.abs() ? dw : dh));
      final baseSide = hasHorizontal && !hasVertical
          ? startRect.w
          : (hasVertical && !hasHorizontal
                ? startRect.h
                : math.max(startRect.w, startRect.h));
      final maxHoriz = affectsLeft
          ? (right - bounds.minX)
          : (affectsRight ? (bounds.endX - left) : bounds.width);
      final maxVert = affectsTop
          ? (bottom - bounds.minY)
          : (affectsBottom ? (bounds.endY - top) : bounds.height);
      final maxSide = math.max(squareMin, math.min(maxHoriz, maxVert));
      final side = (baseSide + deltaSize).clamp(squareMin, maxSide).toInt();

      if (affectsLeft) {
        left = right - side;
      } else if (affectsRight) {
        right = left + side;
      } else {
        final centerX = startRect.x + startRect.w / 2;
        left = (centerX - side / 2)
            .round()
            .clamp(bounds.minX, bounds.endX - side)
            .toInt();
        right = left + side;
      }

      if (affectsTop) {
        top = bottom - side;
      } else if (affectsBottom) {
        bottom = top + side;
      } else {
        final centerY = startRect.y + startRect.h / 2;
        top = (centerY - side / 2)
            .round()
            .clamp(bounds.minY, bounds.endY - side)
            .toInt();
        bottom = top + side;
      }

      return resolver.clampRect(
        DashboardRect(x: left, y: top, w: side, h: side),
        metrics,
        minWidth: safeMinW,
        minHeight: safeMinH,
        keepFullyVisible: keepFullyVisible,
      );
    }

    if (affectsLeft) {
      final maxLeft = right - safeMinW;
      left = (left + deltaCols).clamp(bounds.minX, maxLeft);
    }
    if (affectsRight) {
      final minRight = left + safeMinW;
      right = (right + deltaCols).clamp(minRight, bounds.endX);
    }
    if (affectsTop) {
      final maxTop = bottom - safeMinH;
      top = (top + deltaRows).clamp(bounds.minY, maxTop);
    }
    if (affectsBottom) {
      final minBottom = top + safeMinH;
      bottom = (bottom + deltaRows).clamp(minBottom, bounds.endY);
    }

    return resolver.clampRect(
      DashboardRect(x: left, y: top, w: right - left, h: bottom - top),
      metrics,
      minWidth: safeMinW,
      minHeight: safeMinH,
      keepFullyVisible: keepFullyVisible,
    );
  }

  /// Snaps a moving rectangle to nearby sibling edges/centers and canvas
  /// center within [snapThresholdCells], returning both the snapped rect and
  /// visual [GridSnapGuide] descriptors.
  static GridSnapResult computeMoveSnap({
    required DashboardRect movingRect,
    required String movingItemId,
    required List<DashboardItem> siblings,
    required GridPolicyResolver resolver,
    required GridRuntimeMetrics metrics,
    int snapThresholdCells = 1,
    bool enableSnap = true,
    bool keepFullyVisible = true,
  }) {
    if (!enableSnap) return GridSnapResult(rect: movingRect);

    final bounds = keepFullyVisible
        ? metrics.authoredVisibleBounds()
        : metrics.authoredTotalBounds();
    var snappedX = movingRect.x;
    var snappedY = movingRect.y;
    int? bestDx;
    int? bestDy;
    GridSnapGuide? xGuide;
    GridSnapGuide? yGuide;

    void considerX(
      int candidateDelta,
      double guidePos,
      double startY,
      double endY, {
      bool isCenter = false,
    }) {
      if (candidateDelta.abs() > snapThresholdCells) return;
      if (bestDx == null || candidateDelta.abs() < bestDx!.abs()) {
        bestDx = candidateDelta;
        xGuide = GridSnapGuide(
          axis: GridGuideAxis.vertical,
          positionCells: guidePos,
          startCells: startY,
          endCells: endY,
          isCanvasCenter: isCenter,
        );
      }
    }

    void considerY(
      int candidateDelta,
      double guidePos,
      double startX,
      double endX, {
      bool isCenter = false,
    }) {
      if (candidateDelta.abs() > snapThresholdCells) return;
      if (bestDy == null || candidateDelta.abs() < bestDy!.abs()) {
        bestDy = candidateDelta;
        yGuide = GridSnapGuide(
          axis: GridGuideAxis.horizontal,
          positionCells: guidePos,
          startCells: startX,
          endCells: endX,
          isCanvasCenter: isCenter,
        );
      }
    }

    // Canvas horizontal & vertical center guides.
    final canvasCenterX = bounds.minX + bounds.width / 2;
    final canvasCenterY = bounds.minY + bounds.height / 2;
    final centeredX = (canvasCenterX - movingRect.w / 2).round();
    final centeredY = (canvasCenterY - movingRect.h / 2).round();
    considerX(
      centeredX - movingRect.x,
      canvasCenterX,
      bounds.minY.toDouble(),
      bounds.endY.toDouble(),
      isCenter: true,
    );
    considerY(
      centeredY - movingRect.y,
      canvasCenterY,
      bounds.minX.toDouble(),
      bounds.endX.toDouble(),
      isCenter: true,
    );

    // Sibling edge & center alignment guides.
    for (final item in siblings) {
      if (item.id == movingItemId) continue;
      final other = item.rect;
      final minY = math.min(movingRect.y, other.y).toDouble();
      final maxY = math
          .max(movingRect.y + movingRect.h, other.y + other.h)
          .toDouble();
      final minX = math.min(movingRect.x, other.x).toDouble();
      final maxX = math
          .max(movingRect.x + movingRect.w, other.x + other.w)
          .toDouble();

      // Left-to-left, left-to-right, right-to-left, right-to-right, center-to-center.
      considerX(other.x - movingRect.x, other.x.toDouble(), minY, maxY);
      considerX(
        (other.x + other.w) - movingRect.x,
        (other.x + other.w).toDouble(),
        minY,
        maxY,
      );
      considerX(
        other.x - (movingRect.x + movingRect.w),
        other.x.toDouble(),
        minY,
        maxY,
      );
      considerX(
        (other.x + other.w) - (movingRect.x + movingRect.w),
        (other.x + other.w).toDouble(),
        minY,
        maxY,
      );
      final otherCenterX = other.x + other.w / 2;
      considerX(
        (otherCenterX - movingRect.w / 2).round() - movingRect.x,
        otherCenterX,
        minY,
        maxY,
      );

      // Top-to-top, top-to-bottom, bottom-to-top, bottom-to-bottom, center-to-center.
      considerY(other.y - movingRect.y, other.y.toDouble(), minX, maxX);
      considerY(
        (other.y + other.h) - movingRect.y,
        (other.y + other.h).toDouble(),
        minX,
        maxX,
      );
      considerY(
        other.y - (movingRect.y + movingRect.h),
        other.y.toDouble(),
        minX,
        maxX,
      );
      considerY(
        (other.y + other.h) - (movingRect.y + movingRect.h),
        (other.y + other.h).toDouble(),
        minX,
        maxX,
      );
      final otherCenterY = other.y + other.h / 2;
      considerY(
        (otherCenterY - movingRect.h / 2).round() - movingRect.y,
        otherCenterY,
        minX,
        maxX,
      );
    }

    if (bestDx != null) snappedX += bestDx!;
    if (bestDy != null) snappedY += bestDy!;

    final clamped = resolver.clampRect(
      movingRect.copyWith(x: snappedX, y: snappedY),
      metrics,
      keepFullyVisible: keepFullyVisible,
    );
    final guides = <GridSnapGuide>[
      if (xGuide != null && clamped.x == snappedX) xGuide!,
      if (yGuide != null && clamped.y == snappedY) yGuide!,
    ];
    return GridSnapResult(rect: clamped, guides: guides);
  }

  /// Finds an unoccupied grid slot for a newly added widget so repeated adds
  /// don't pile blindly on top of `(4, 4)`.
  static DashboardRect findSmartPlacement({
    required DashboardRect preferredRect,
    required List<DashboardItem> existingItems,
    GridRuntimeMetrics? metrics,
    GridPolicyResolver? resolver,
  }) {
    if (metrics == null || resolver == null) {
      // Offline fallback: nudge diagonally until clear of exact origin collisions.
      var candidate = preferredRect;
      for (var step = 0; step < 12; step++) {
        final collides = existingItems.any(
          (item) => item.rect.x == candidate.x && item.rect.y == candidate.y,
        );
        if (!collides) return candidate;
        candidate = candidate.copyWith(x: candidate.x + 2, y: candidate.y + 2);
      }
      return candidate;
    }

    final bounds = metrics.authoredVisibleBounds();
    final base = resolver.clampRect(
      preferredRect,
      metrics,
      keepFullyVisible: true,
    );
    if (existingItems.every((item) => !rectsOverlap(base, item.rect))) {
      return base;
    }

    final stepX = math.max(2, base.w ~/ 4);
    final stepY = math.max(2, base.h ~/ 4);
    final candidates = <DashboardRect>[];
    for (var y = bounds.minY; y + base.h <= bounds.endY; y += stepY) {
      for (var x = bounds.minX; x + base.w <= bounds.endX; x += stepX) {
        final candidate = base.copyWith(x: x, y: y);
        if (existingItems.every(
          (item) => !rectsOverlap(candidate, item.rect),
        )) {
          candidates.add(candidate);
        }
      }
    }
    if (candidates.isNotEmpty) {
      candidates.sort((a, b) {
        final da = (a.x - base.x) * (a.x - base.x) + (a.y - base.y) * (a.y - base.y);
        final db = (b.x - base.x) * (b.x - base.x) + (b.y - base.y) * (b.y - base.y);
        return da.compareTo(db);
      });
      return candidates.first;
    }

    // Canvas is full — offset visibly from preferred origin within bounds.
    return resolver.clampRect(
      base.copyWith(
        x: base.x + (existingItems.length % 5) * 2,
        y: base.y + (existingItems.length % 5) * 2,
      ),
      metrics,
      keepFullyVisible: true,
    );
  }

  /// Centers a rectangle horizontally and/or vertically inside [metrics].
  static DashboardRect centerRect({
    required DashboardRect rect,
    required GridPolicyResolver resolver,
    required GridRuntimeMetrics metrics,
    bool horizontal = false,
    bool vertical = false,
  }) {
    final bounds = metrics.authoredVisibleBounds();
    final nextX = horizontal
        ? bounds.minX + ((bounds.width - rect.w) / 2).round()
        : rect.x;
    final nextY = vertical
        ? bounds.minY + ((bounds.height - rect.h) / 2).round()
        : rect.y;
    return resolver.clampRect(
      rect.copyWith(x: nextX, y: nextY),
      metrics,
      keepFullyVisible: true,
    );
  }
}
