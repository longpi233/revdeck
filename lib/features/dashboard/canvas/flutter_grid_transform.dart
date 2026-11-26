import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

/// Presentation-layer Flutter geometry adapter around the pure Dart
/// [GridPolicyResolver]. Converts between Flutter [Size]/[Offset]/[Rect] and
/// domain [GridSize]/[GridPoint]/[GridPixelRect].
class FlutterGridTransform {
  const FlutterGridTransform(this.policy);

  final DashboardGridPolicy policy;

  GridPolicyResolver get resolver => GridPolicyResolver(policy);

  GridRuntimeMetrics resolve(Size viewport) =>
      resolver.resolve(GridSize(viewport.width, viewport.height));

  Rect rectFor(DashboardRect rect, GridRuntimeMetrics metrics) {
    final pixel = resolver.pixelRectFor(rect, metrics);
    return Rect.fromLTWH(pixel.left, pixel.top, pixel.width, pixel.height);
  }

  DashboardRect clampRect(
    DashboardRect rect,
    GridRuntimeMetrics metrics, {
    int minWidth = 1,
    int minHeight = 1,
    bool keepFullyVisible = false,
  }) {
    return resolver.clampRect(
      rect,
      metrics,
      minWidth: minWidth,
      minHeight: minHeight,
      keepFullyVisible: keepFullyVisible,
    );
  }
}

extension GridMetricsFlutterGeometry on GridRuntimeMetrics {
  Size get flutterViewport => Size(viewport.width, viewport.height);
  Size get flutterGridSize => Size(gridSize.width, gridSize.height);
  Offset get flutterOrigin => Offset(origin.dx, origin.dy);
}
