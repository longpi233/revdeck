import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';
import 'package:obd_dashboard/features/dashboard/canvas/flutter_grid_transform.dart';

void main() {
  test(
    'adaptive policy keeps square cells and derives viewport rows/columns',
    () {
      const policy = DashboardGridPolicy(minCellSizeDp: 1, maxCellSizeDp: 100);
      final metrics = const FlutterGridTransform(
        policy,
      ).resolve(const Size(1600, 900));

      expect(metrics.cellSize, closeTo(11.25, 0.0001));
      expect(metrics.columns, 142);
      expect(metrics.rows, 80);
      expect(metrics.cellWidth, metrics.cellHeight);
      expect(metrics.isSquare, isTrue);
      expect(
        metrics.origin.dx * 2 + metrics.gridSize.width,
        closeTo(metrics.viewport.width, 0.0001),
      );
      expect(
        metrics.origin.dy * 2 + metrics.gridSize.height,
        closeTo(metrics.viewport.height, 0.0001),
      );
    },
  );

  test('fixed cell policy includes uniform gaps and symmetric clipping', () {
    const policy = DashboardGridPolicy(
      sizingMode: DashboardSizingMode.fixedLogicalCell,
      cellSizeDp: 10,
      minCellSizeDp: 1,
      maxCellSizeDp: 100,
      gap: 2,
    );
    const transform = FlutterGridTransform(policy);
    final metrics = transform.resolve(const Size(101, 101));
    final rect = transform.rectFor(
      const DashboardRect(x: 1, y: 1, w: 2, h: 3),
      metrics,
    );

    expect(metrics.cellSize, 10);
    expect(metrics.columns, 9);
    expect(metrics.rows, 9);
    expect(metrics.cellWidth, metrics.cellHeight);
    expect(rect.width, 22);
    expect(rect.height, 34);
    expect(
      metrics.origin.dx * 2 + metrics.gridSize.width,
      closeTo(metrics.viewport.width, 0.0001),
    );
  });

  test('rect clamping keeps items inside derived runtime coverage', () {
    const policy = DashboardGridPolicy(minCellSizeDp: 1, maxCellSizeDp: 100);
    const resolver = GridPolicyResolver(policy);
    final metrics = resolver.resolve(const GridSize(800, 480));
    final result = resolver.clampRect(
      const DashboardRect(x: 999, y: 999, w: 999, h: 999),
      metrics,
    );

    expect(result.x + result.w, metrics.columns);
    expect(result.y + result.h, metrics.rows);
  });

  test('visible clamping keeps the complete item inside a clipped grid', () {
    const policy = DashboardGridPolicy(
      sizingMode: DashboardSizingMode.fixedLogicalCell,
      cellSizeDp: 10,
      minCellSizeDp: 1,
      maxCellSizeDp: 100,
    );
    const transform = FlutterGridTransform(policy);
    final metrics = transform.resolve(const Size(106, 106));
    expect(metrics.origin.dx, lessThan(0));

    final result = transform.clampRect(
      const DashboardRect(x: 0, y: 0, w: 999, h: 999),
      metrics,
      keepFullyVisible: true,
    );
    final pixelRect = transform.rectFor(result, metrics);

    expect(pixelRect.left, greaterThanOrEqualTo(0));
    expect(pixelRect.top, greaterThanOrEqualTo(0));
    expect(pixelRect.right, lessThanOrEqualTo(metrics.viewport.width));
    expect(pixelRect.bottom, lessThanOrEqualTo(metrics.viewport.height));
  });
}
