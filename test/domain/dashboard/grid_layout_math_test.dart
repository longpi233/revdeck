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
  final metrics = resolver.resolve(const GridSize(800, 400)); // 80 x 40 cells

  test('resizes from all 8 handles while keeping opposite edges anchored', () {
    const start = DashboardRect(x: 20, y: 10, w: 20, h: 16);

    final bottomRight = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.bottomRight,
      deltaCols: 5,
      deltaRows: 4,
      resolver: resolver,
      metrics: metrics,
    );
    expect(bottomRight, const DashboardRect(x: 20, y: 10, w: 25, h: 20));

    final topLeft = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.topLeft,
      deltaCols: -4,
      deltaRows: -3,
      resolver: resolver,
      metrics: metrics,
    );
    expect(topLeft, const DashboardRect(x: 16, y: 7, w: 24, h: 19));

    final leftLimited = GridLayoutMath.resizeRect(
      startRect: start,
      handle: GridResizeHandle.left,
      deltaCols: 50,
      deltaRows: 0,
      resolver: resolver,
      metrics: metrics,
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

    // Near canvas center (80x40 canvas -> 20x10 widget centered at x=30, y=15).
    final snappedToCenter = GridLayoutMath.computeMoveSnap(
      movingRect: const DashboardRect(x: 31, y: 14, w: 20, h: 10),
      movingItemId: 'moving',
      siblings: const <DashboardItem>[],
      resolver: resolver,
      metrics: metrics,
      snapThresholdCells: 1,
    );
    expect(snappedToCenter.rect.x, 30);
    expect(snappedToCenter.rect.y, 15);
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
    expect(centered.x, 30);
    expect(centered.y, 15);
  });
}
