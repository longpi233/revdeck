import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/features/dashboard/canvas/flutter_grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/rendering/scoped_telemetry_widget.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

typedef DashboardCanvasOverlayBuilder =
    Widget Function(
      BuildContext context,
      GridRuntimeMetrics metrics,
      FlutterGridTransform transform,
    );

typedef DashboardCanvasItemWrapper =
    Widget Function(
      BuildContext context,
      DashboardItem item,
      DashboardRect logicalRect,
      Rect pixelRect,
      GridRuntimeMetrics metrics,
      FlutterGridTransform transform,
      Widget child,
    );

/// Shared WYSIWYG dashboard page renderer used by both the driving runtime and
/// the visual editor.
///
/// In driving runtime mode, zero editor overlays, grid painters, or drag
/// detectors are attached. Every dashboard widget is wrapped in its own
/// [RepaintBoundary] and [ScopedTelemetryWidget] so telemetry updates only
/// rebuild/repaint the widgets bound to that specific signal.
class DashboardPageCanvas extends StatelessWidget {
  const DashboardPageCanvas({
    required this.page,
    required this.policy,
    required this.telemetry,
    required this.l10n,
    this.recording = const RecordingSnapshot(),
    this.registry = const DashboardWidgetRegistry(),
    this.previewTelemetry,
    this.applySafeArea = true,
    this.rectOverrideFor,
    this.onMetricsResolved,
    this.onBackgroundTap,
    this.onBackgroundLongPress,
    this.onBackgroundLongPressAt,
    this.backgroundOverlayBuilder,
    this.itemWrapperBuilder,
    this.foregroundOverlayBuilder,
    super.key,
  });

  final DashboardPage page;
  final DashboardGridPolicy policy;
  final TelemetryController telemetry;
  final AppLocalizations l10n;
  final RecordingSnapshot recording;
  final DashboardWidgetRegistry registry;
  final EditorPreviewTelemetry? previewTelemetry;
  final bool applySafeArea;
  final DashboardRect Function(DashboardItem item)? rectOverrideFor;
  final ValueChanged<GridRuntimeMetrics>? onMetricsResolved;
  final VoidCallback? onBackgroundTap;
  final VoidCallback? onBackgroundLongPress;
  final ValueChanged<Offset>? onBackgroundLongPressAt;
  final DashboardCanvasOverlayBuilder? backgroundOverlayBuilder;
  final DashboardCanvasItemWrapper? itemWrapperBuilder;
  final DashboardCanvasOverlayBuilder? foregroundOverlayBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final safeInsets = applySafeArea
            ? MediaQuery.paddingOf(context)
            : EdgeInsets.zero;
        final viewport = Size(
          math.max(1, constraints.maxWidth - safeInsets.horizontal),
          math.max(1, constraints.maxHeight - safeInsets.vertical),
        );
        final transform = FlutterGridTransform(policy);
        final metrics = transform.resolve(viewport);
        onMetricsResolved?.call(metrics);

        final items = <DashboardItem>[...page.items]
          ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

        return Padding(
          padding: safeInsets,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: <Widget>[
                if (onBackgroundTap != null ||
                    onBackgroundLongPress != null ||
                    onBackgroundLongPressAt != null)
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: onBackgroundTap,
                    onLongPressStart:
                        onBackgroundLongPress != null ||
                            onBackgroundLongPressAt != null
                        ? (details) {
                            onBackgroundLongPressAt?.call(details.localPosition);
                            onBackgroundLongPress?.call();
                          }
                        : null,
                    child: const SizedBox.expand(),
                  ),
                if (backgroundOverlayBuilder != null)
                  backgroundOverlayBuilder!(context, metrics, transform),
                ...items.map((item) {
                  final logicalRect = rectOverrideFor?.call(item) ?? item.rect;
                  final pixelRect = transform.rectFor(logicalRect, metrics);
                  final renderedWidget = RepaintBoundary(
                    key: ValueKey<String>('boundary-${item.id}'),
                    child: ScopedTelemetryWidget(
                      item: item,
                      telemetry: telemetry,
                      l10n: l10n,
                      registry: registry,
                      recording: recording,
                      previewTelemetry: previewTelemetry,
                    ),
                  );
                  final wrapped = itemWrapperBuilder != null
                      ? itemWrapperBuilder!(
                          context,
                          item,
                          logicalRect,
                          pixelRect,
                          metrics,
                          transform,
                          renderedWidget,
                        )
                      : renderedWidget;
                  return Positioned.fromRect(
                    key: ValueKey<String>(item.id),
                    rect: pixelRect,
                    child: wrapped,
                  );
                }),
                if (foregroundOverlayBuilder != null)
                  foregroundOverlayBuilder!(context, metrics, transform),
              ],
            ),
          ),
        );
      },
    );
  }
}
