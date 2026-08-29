import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPageCanvas extends StatelessWidget {
  const DashboardPageCanvas({
    required this.page,
    required this.policy,
    required this.telemetry,
    required this.l10n,
    this.registry = const DashboardWidgetRegistry(),
    this.showGrid = false,
    this.onItemLongPress,
    super.key,
  });

  final DashboardPage page;
  final DashboardGridPolicy policy;
  final TelemetryController telemetry;
  final AppLocalizations l10n;
  final DashboardWidgetRegistry registry;
  final bool showGrid;
  final ValueChanged<String>? onItemLongPress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final safeInsets = MediaQuery.paddingOf(context);
        final viewport = Size(
          math.max(1, constraints.maxWidth - safeInsets.horizontal),
          math.max(1, constraints.maxHeight - safeInsets.vertical),
        );
        final transform = GridTransform(policy);
        final metrics = transform.resolve(viewport);
        final items = page.items.where((item) => item.visible).toList()
          ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

        return Padding(
          padding: safeInsets,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                if (showGrid) CustomPaint(painter: _GridPainter(metrics)),
                ...items.map((item) {
                  final rect = transform.rectFor(item.rect, metrics);
                  final widgetContext = DashboardWidgetContext(
                    item: item,
                    telemetry: telemetry.snapshot,
                    historyFor: telemetry.history,
                    l10n: l10n,
                  );
                  return Positioned.fromRect(
                    rect: rect,
                    child: GestureDetector(
                      onLongPress: onItemLongPress == null
                          ? null
                          : () => onItemLongPress!(item.id),
                      child: RepaintBoundary(
                        key: ValueKey<String>(item.id),
                        child: registry.build(context, widgetContext),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.metrics);

  final GridRuntimeMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final pitch = metrics.cellSize + metrics.gap;
    for (var column = 0; column <= metrics.columns; column++) {
      final x = metrics.origin.dx + column * pitch;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var row = 0; row <= metrics.rows; row++) {
      final y = metrics.origin.dy + row * pitch;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) {
    return oldDelegate.metrics != metrics;
  }
}
