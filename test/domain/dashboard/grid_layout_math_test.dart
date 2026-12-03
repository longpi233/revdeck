import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_layout_math.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

void main() {
  const policy = DashboardGridPolicy(
    sizingMode: DashboardSizingMode.fixedLogicalCell,
    cellSizeDp: 10,
    minCellSizeDp: 1,
    maxCellSizeDp: 100,
  );
  const resolver = GridPolicyResolver(policy);
  // Portrait viewport: authored axes align 1:1 with physical grid (40 x 80).
  final metrics = resolver.resolve(const GridSize(400, 800));
  // Square viewport (non-landscape): 80 x 40 test grid via 80 x 80 square.
  final squareMetrics = resolver.resolve(const GridSize(800, 800));

  test('resizes from all 8 handles while keeping opposite edges anchored', () {
    const start = DashboardRect(x: 20, y: 10, w: 20, h: 16);

    final bottomRight = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.bottomRight,
      deltaCols: 5,
      deltaRows: 4,
      resolver: resolver,
      metrics: squareMetrics,
    );
    expect(bottomRight, const DashboardRect(x: 20, y: 10, w: 25, h: 20));

    final topLeft = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.topLeft,
      deltaCols: -4,
      deltaRows: -3,
      resolver: resolver,
      metrics: squareMetrics,
    );
    expect(topLeft, const DashboardRect(x: 16, y: 7, w: 24, h: 19));

    final leftLimited = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.left,
      deltaCols: 50,
      deltaRows: 0,
      resolver: resolver,
      metrics: squareMetrics,
      minWidth: 6,
    );
    expect(leftLimited.w, 6);
    expect(leftLimited.x + leftLimited.w, start.x + start.w);
  });

  test('computes alignment snap guides against siblings and canvas center', () {
    const sibling = DashboardItem(
      id: 'sibling',
      type: 'numeric_value',
      rect: DashboardRect(x: 10, y: 8, w: 20, h: 12),
    );

    final snappedToSibling = GridLayoutMath.computeMoveSnap(
      movingRect: const DashboardRect(x: 11, y: 24, w: 20, h: 10),
      movingItemId: 'moving',
      siblings: const <DashboardItem>[sibling],
      resolver: resolver,
      metrics: metrics,
      snapThresholdCells: 1,
    );
    expect(snappedToSibling.rect.x, 10);
    expect(snappedToSibling.guides, isNotEmpty);

    // Near canvas center (40x80 portrait canvas -> 20x10 widget centered at x=10, y=35).
    final snappedToCenter = GridLayoutMath.computeMoveSnap(
      movingRect: const DashboardRect(x: 11, y: 34, w: 20, h: 10),
      movingItemId: 'moving',
      siblings: const <DashboardItem>[],
      resolver: resolver,
      metrics: metrics,
      snapThresholdCells: 1,
    );
    expect(snappedToCenter.rect.x, 10);
    expect(snappedToCenter.rect.y, 35);
    expect(snappedToCenter.guides.where((g) => g.isCanvasCenter), hasLength(2));
  });

  test(
    'detects overlapping widgets and finds non-overlapping smart placement',
    () {
      const existing = <DashboardItem>[
        DashboardItem(
          id: 'first',
          type: 'numeric_value',
          rect: DashboardRect(x: 0, y: 0, w: 22, h: 12),
        ),
      ];

      final overlaps = GridLayoutMath.findOverlappingIds(
        targetRect: const DashboardRect(x: 10, y: 6, w: 20, h: 10),
        targetItemId: 'second',
        items: existing,
      );
      expect(overlaps, contains('first'));

      final placed = GridLayoutMath.findSmartPlacement(
        preferredRect: const DashboardRect(x: 0, y: 0, w: 22, h: 12),
        existingItems: existing,
        metrics: metrics,
        resolver: resolver,
      );
      expect(GridLayoutMath.rectsOverlap(placed, existing.first.rect), isFalse);
    },
  );

  test('centers a widget horizontally and vertically inside visible grid', () {
    final centered = GridLayoutMath.centerRect(
      rect: const DashboardRect(x: 2, y: 3, w: 20, h: 10),
      resolver: resolver,
      metrics: metrics,
      horizontal: true,
      vertical: true,
    );
    expect(centered.x, 10);
    expect(centered.y, 35);

    // Landscape (800x400) transposes authored bounds to 40x80 too.
    final landscapeMetrics = resolver.resolve(const GridSize(800, 400));
    final centeredLandscape = GridLayoutMath.centerRect(
      rect: const DashboardRect(x: 2, y: 3, w: 20, h: 10),
      resolver: resolver,
      metrics: landscapeMetrics,
      horizontal: true,
      vertical: true,
    );
    expect(centeredLandscape.x, 10);
    expect(centeredLandscape.y, 35);
  });

  test('lockAspect resizes in size-space and keeps opposite anchor fixed', () {
    // Growing topRight up+right on a 4x4 square yields 5x5 keeping bottom-left fixed.
    const square = DashboardRect(x: 10, y: 10, w: 4, h: 4);
    final grown = GridLayoutMath.resizeRect(
      startRect: square,
      handle: GridResizeHandle.topRight,
      deltaCols: 1,
      deltaRows: -1,
      resolver: resolver,
      metrics: squareMetrics,
      lockAspect: true,
    );
    expect(grown, const DashboardRect(x: 10, y: 9, w: 5, h: 5));

    // Dragging top edge purely sideways must not resize the square.
    final sideways = GridLayoutMath.resizeRect(
      startRect: square,
      handle: GridResizeHandle.top,
      deltaCols: 5,
      deltaRows: 0,
      resolver: resolver,
      metrics: squareMetrics,
      lockAspect: true,
    );
    expect(sideways, square);

    // Dragging topLeft down+right on a 6x4 item preserves bottom-right (16, 14).
    const wide = DashboardRect(x: 10, y: 10, w: 6, h: 4);
    final shrunk = GridLayoutMath.resizeRect(
      startRect: wide,
      handle: GridResizeHandle.topLeft,
      deltaCols: 1,
      deltaRows: 1,
      resolver: resolver,
      metrics: squareMetrics,
      lockAspect: true,
    );
    expect(shrunk.w, shrunk.h);
    expect(shrunk.x + shrunk.w, wide.x + wide.w);
    expect(shrunk.y + shrunk.h, wide.y + wide.h);
  });
}
