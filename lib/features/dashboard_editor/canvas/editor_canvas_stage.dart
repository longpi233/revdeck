import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/domain/dashboard/grid_layout_math.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/features/dashboard/canvas/dashboard_page_canvas.dart';
import 'package:obd_dashboard/features/dashboard/canvas/flutter_grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/canvas/grid_overlay_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Interactive WYSIWYG canvas stage for a single dashboard page in edit mode.
///
/// Reuses [DashboardPageCanvas] verbatim so runtime and editor share identical
/// square-cell geometry, while composing grid lines, alignment snap guides,
/// hit-testable 48dp resize handles, coordinate badges, and contextual quick
/// actions cleanly in overlay layers.
class EditorCanvasStage extends StatefulWidget {
  const EditorCanvasStage({
    required this.page,
    required this.editor,
    required this.telemetry,
    required this.recording,
    required this.onOpenInspector,
    required this.onBackgroundTap,
    super.key,
  });

  final DashboardPage page;
  final DashboardEditorController editor;
  final TelemetryController telemetry;
  final RecordingSnapshot recording;
  final VoidCallback onOpenInspector;
  final VoidCallback onBackgroundTap;

  @override
  State<EditorCanvasStage> createState() => _EditorCanvasStageState();
}

class _EditorCanvasStageState extends State<EditorCanvasStage> {
  final TransformationController _transformController =
      TransformationController();
  double _lastAppliedZoom = 1.0;

  @override
  void initState() {
    super.initState();
    _syncZoomFromEditor();
  }

  @override
  void didUpdateWidget(covariant EditorCanvasStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncZoomFromEditor();
  }

  void _syncZoomFromEditor() {
    final targetZoom = widget.editor.zoom;
    if ((targetZoom - _lastAppliedZoom).abs() < 0.001) return;
    _lastAppliedZoom = targetZoom;
    if ((targetZoom - 1.0).abs() < 0.001) {
      _transformController.value = Matrix4.identity();
    } else {
      _transformController.value = Matrix4.diagonal3Values(
        targetZoom,
        targetZoom,
        1.0,
      );
    }
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final editor = widget.editor;
    final preset = editor.preset;
    final activeInteraction = editor.interaction;
    final overlaps = editor.activeOverlaps;

    final canvas = DashboardPageCanvas(
      page: widget.page,
      policy: preset.grid,
      telemetry: widget.telemetry,
      recording: widget.recording,
      previewTelemetry: editor.previewTelemetry,
      l10n: l10n,
      applySafeArea: true,
      rectOverrideFor: editor.effectiveRectFor,
      onMetricsResolved: editor.updateViewportMetrics,
      onBackgroundTap: widget.onBackgroundTap,
      backgroundOverlayBuilder: (context, metrics, transform) {
        if (!editor.showGrid && activeInteraction.guides.isEmpty) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(
          child: CustomPaint(
            painter: GridOverlayPainter(
              metrics: metrics,
              showGrid: editor.showGrid,
              guides: activeInteraction.guides,
            ),
          ),
        );
      },
      itemWrapperBuilder:
          (context, item, logicalRect, pixelRect, metrics, transform, child) {
            final isSelected = editor.selectedItemId == item.id;
            final isOverlapped = overlaps.contains(item.id);
            return _EditorInteractiveItem(
              item: item,
              logicalRect: logicalRect,
              pixelSize: pixelRect.size,
              metrics: metrics,
              transform: transform,
              selected: isSelected,
              overlapped: isOverlapped,
              editor: editor,
              onOpenInspector: widget.onOpenInspector,
              child: child,
            );
          },
      foregroundOverlayBuilder: (context, metrics, transform) {
        final selected = editor.selectedItem;
        if (selected == null) return const SizedBox.shrink();
        // Only render selection overlay on the page containing the selected item.
        if (!widget.page.items.any(
          (candidate) => candidate.id == selected.id,
        )) {
          return const SizedBox.shrink();
        }
        final logicalRect = editor.effectiveRectFor(selected);
        final pixelRect = transform.rectFor(logicalRect, metrics);
        return _SelectedItemOverlay(
          item: selected,
          logicalRect: logicalRect,
          pixelRect: pixelRect,
          metrics: metrics,
          transform: transform,
          editor: editor,
          hasOverlap: overlaps.isNotEmpty,
          onOpenInspector: widget.onOpenInspector,
        );
      },
    );

    final zoomed = (editor.zoom - 1.0).abs() > 0.01;
    if (!zoomed) return canvas;

    return InteractiveViewer(
      transformationController: _transformController,
      minScale: 0.5,
      maxScale: 3.0,
      panEnabled: !activeInteraction.isActive,
      scaleEnabled: !activeInteraction.isActive,
      boundaryMargin: const EdgeInsets.all(160),
      child: canvas,
    );
  }
}

class _EditorInteractiveItem extends StatefulWidget {
  const _EditorInteractiveItem({
    required this.item,
    required this.logicalRect,
    required this.pixelSize,
    required this.metrics,
    required this.transform,
    required this.selected,
    required this.overlapped,
    required this.editor,
    required this.onOpenInspector,
    required this.child,
  });

  final DashboardItem item;
  final DashboardRect logicalRect;
  final Size pixelSize;
  final GridRuntimeMetrics metrics;
  final FlutterGridTransform transform;
  final bool selected;
  final bool overlapped;
  final DashboardEditorController editor;
  final VoidCallback onOpenInspector;
  final Widget child;

  @override
  State<_EditorInteractiveItem> createState() => _EditorInteractiveItemState();
}

class _EditorInteractiveItemState extends State<_EditorInteractiveItem> {
  DashboardRect? _dragStartRect;
  Offset _totalDelta = Offset.zero;
  bool _panActive = false;
  bool _horizontalActive = false;

  void _startDrag(DragStartDetails details) {
    if (widget.item.locked) return;
    _dragStartRect = widget.logicalRect;
    _totalDelta = Offset.zero;
    widget.editor.beginDrag(widget.item.id);
  }

  void _onPanStart(DragStartDetails details) {
    _panActive = true;
    _startDrag(details);
  }

  void _onHorizontalStart(DragStartDetails details) {
    _horizontalActive = true;
    _startDrag(details);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final start = _dragStartRect;
    if (start == null || widget.item.locked) return;
    _totalDelta += details.delta;
    final landscape = widget.metrics.isLandscape;
    final dx = landscape ? _totalDelta.dy : _totalDelta.dx;
    final dy = landscape ? _totalDelta.dx : _totalDelta.dy;
    final pitch = widget.metrics.pitch;
    final deltaCols = (dx / pitch).round();
    final deltaRows = (dy / pitch).round();
    final moved = GridLayoutMath.moveRect(
      startRect: start,
      deltaCols: deltaCols,
      deltaRows: deltaRows,
      resolver: widget.transform.resolver,
      metrics: widget.metrics,
      keepFullyVisible: true,
    );
    widget.editor.updateDrag(
      itemId: widget.item.id,
      rawRect: moved,
      metrics: widget.metrics,
    );
  }

  void _onDragEnd(DragEndDetails details) {
    _dragStartRect = null;
    _totalDelta = Offset.zero;
    _panActive = false;
    _horizontalActive = false;
    widget.editor.commitDrag();
  }

  void _cancelActiveDrag() {
    _dragStartRect = null;
    _totalDelta = Offset.zero;
    _panActive = false;
    _horizontalActive = false;
    widget.editor.cancelInteraction();
  }

  void _onPanCancel() {
    if (!_panActive) return;
    _cancelActiveDrag();
  }

  void _onHorizontalCancel() {
    if (!_horizontalActive) return;
    _cancelActiveDrag();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = dashboardWidgetBorderRadiusForSize(widget.pixelSize);
    final l10n = AppLocalizations.of(context);
    final interactive = !widget.item.locked;

    final surface = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        IgnorePointer(child: widget.child),
        if (widget.overlapped)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: theme.colorScheme.error.withAlpha(200),
                  width: 1.5,
                ),
                color: theme.colorScheme.error.withAlpha(22),
              ),
            ),
          ),
        if (widget.item.locked)
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withAlpha(210),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    Icons.lock,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      selected: widget.selected,
      label:
          '${widget.item.type} (${widget.logicalRect.x}, ${widget.logicalRect.y}, ${widget.logicalRect.w}x${widget.logicalRect.h})',
      hint: l10n.openInspector,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.editor.selectItem(widget.item.id),
        onDoubleTap: () {
          widget.editor.selectItem(widget.item.id);
          widget.onOpenInspector();
        },
        onLongPress: () {
          widget.editor.selectItem(widget.item.id);
          widget.onOpenInspector();
        },
        onPanStart: interactive ? _onPanStart : null,
        onPanUpdate: interactive ? _onDragUpdate : null,
        onPanEnd: interactive ? _onDragEnd : null,
        onPanCancel: interactive ? _onPanCancel : null,
        child: interactive
            // A horizontal drag recognizer with the same slop as the ancestor
            // PageView: when the first movement is horizontal, both accept
            // simultaneously and the deeper widget wins the arena so dragging
            // a widget never flips pages.
            ? RawGestureDetector(
                behavior: HitTestBehavior.translucent,
                gestures: <Type, GestureRecognizerFactory>{
                  HorizontalDragGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        HorizontalDragGestureRecognizer
                      >(() => HorizontalDragGestureRecognizer(), (instance) {
                        instance
                          ..onStart = _onHorizontalStart
                          ..onUpdate = _onDragUpdate
                          ..onEnd = _onDragEnd
                          ..onCancel = _onHorizontalCancel;
                      }),
                },
                child: surface,
              )
            : surface,
      ),
    );
  }
}

/// Foreground overlay rendered directly in the canvas [Stack] so 48dp resize
/// handles and the contextual quick-action bar are never clipped or blocked
/// from hit-testing outside the selected widget's bounds.
class _SelectedItemOverlay extends StatelessWidget {
  const _SelectedItemOverlay({
    required this.item,
    required this.logicalRect,
    required this.pixelRect,
    required this.metrics,
    required this.transform,
    required this.editor,
    required this.hasOverlap,
    required this.onOpenInspector,
  });

  final DashboardItem item;
  final DashboardRect logicalRect;
  final Rect pixelRect;
  final GridRuntimeMetrics metrics;
  final FlutterGridTransform transform;
  final DashboardEditorController editor;
  final bool hasOverlap;
  final VoidCallback onOpenInspector;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final spec = DashboardWidgetSpecs.of(item.type);
    final radius = dashboardWidgetBorderRadiusForSize(pixelRect.size);
    final borderColor = hasOverlap
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final showAllHandles = pixelRect.width >= 76 && pixelRect.height >= 76;
    final handles = item.locked
        ? const <GridResizeHandle>[]
        : showAllHandles
        ? GridResizeHandle.values
        : const <GridResizeHandle>[GridResizeHandle.bottomRight];

    // Place the coordinate pill above the widget when room allows, else inside.
    final badgeTop = pixelRect.top >= 28
        ? pixelRect.top - 26
        : pixelRect.top + 4;
    final badgeLeft = pixelRect.left
        .clamp(4.0, math.max(4.0, metrics.viewport.width - 150))
        .toDouble();

    // Place the quick action bar below the widget (or above if near bottom edge)
    // and hide it during active drag/resize so it never gets in the way.
    final showActionBar = !editor.interaction.isActive;
    final barWidth = 252.0;
    final barLeft = (pixelRect.center.dx - barWidth / 2)
        .clamp(8.0, math.max(8.0, metrics.viewport.width - barWidth - 8))
        .toDouble();
    final preferBelow = pixelRect.bottom + 60 <= metrics.viewport.height - 72;
    final barTop = preferBelow
        ? pixelRect.bottom + 10
        : (pixelRect.top - 58)
              .clamp(56.0, math.max(56.0, metrics.viewport.height - 120))
              .toDouble();

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fromRect(
          rect: pixelRect,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: borderColor, width: 2),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: borderColor.withAlpha(65), blurRadius: 10),
                ],
              ),
            ),
          ),
        ),
        // Live coordinate & overlap badge.
        Positioned(
          left: badgeLeft,
          top: badgeTop,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: hasOverlap
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (hasOverlap) ...<Widget>[
                      Icon(
                        Icons.layers_outlined,
                        size: 12,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '${logicalRect.x},${logicalRect.y} · ${logicalRect.w}×${logicalRect.h}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: hasOverlap
                            ? theme.colorScheme.onErrorContainer
                            : theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Hit-testable 48x48dp resize handles positioned in canvas coordinates.
        for (final handle in handles)
          _CanvasResizeHandle(
            key: ValueKey<String>('handle-${item.id}-${handle.name}'),
            handle: handle,
            item: item,
            logicalRect: logicalRect,
            pixelRect: pixelRect,
            minWidth: spec.minWidth,
            minHeight: spec.minHeight,
            metrics: metrics,
            transform: transform,
            editor: editor,
          ),
        // Contextual quick action bar for the selected widget.
        if (showActionBar)
          Positioned(
            left: barLeft,
            top: barTop,
            child: Material(
              key: const ValueKey<String>('editor-selection-action-bar'),
              elevation: 8,
              color: theme.colorScheme.surfaceContainerHigh.withAlpha(246),
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      tooltip: l10n.openInspector,
                      visualDensity: VisualDensity.compact,
                      onPressed: onOpenInspector,
                      icon: const Icon(Icons.tune, size: 18),
                    ),
                    IconButton(
                      tooltip: l10n.duplicateWidget,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => editor.dispatch(
                        DuplicateItemCommand(item.id, metrics: metrics),
                      ),
                      icon: const Icon(Icons.copy_outlined, size: 18),
                    ),
                    IconButton(
                      tooltip: l10n.bringToFront,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => editor.dispatch(
                        ReorderItemLayerCommand(
                          itemId: item.id,
                          direction: LayerMoveDirection.toFront,
                        ),
                      ),
                      icon: const Icon(Icons.vertical_align_top, size: 18),
                    ),
                    IconButton(
                      tooltip: item.locked
                          ? l10n.unlockWidget
                          : l10n.lockWidget,
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          editor.dispatch(ToggleItemLockCommand(item.id)),
                      icon: Icon(
                        item.locked ? Icons.lock : Icons.lock_open_outlined,
                        size: 18,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.removeWidget,
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          editor.dispatch(RemoveItemCommand(item.id)),
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CanvasResizeHandle extends StatefulWidget {
  const _CanvasResizeHandle({
    required this.handle,
    required this.item,
    required this.logicalRect,
    required this.pixelRect,
    required this.minWidth,
    required this.minHeight,
    required this.metrics,
    required this.transform,
    required this.editor,
    super.key,
  });

  final GridResizeHandle handle;
  final DashboardItem item;
  final DashboardRect logicalRect;
  final Rect pixelRect;
  final int minWidth;
  final int minHeight;
  final GridRuntimeMetrics metrics;
  final FlutterGridTransform transform;
  final DashboardEditorController editor;

  @override
  State<_CanvasResizeHandle> createState() => _CanvasResizeHandleState();
}

class _CanvasResizeHandleState extends State<_CanvasResizeHandle> {
  static const double _hitSize = 48.0;

  DashboardRect? _startRect;
  Offset _totalDelta = Offset.zero;
  bool _panActive = false;
  bool _horizontalActive = false;

  Offset _anchorPoint(Rect rect) {
    return switch (widget.handle) {
      GridResizeHandle.topLeft => rect.topLeft,
      GridResizeHandle.top => rect.topCenter,
      GridResizeHandle.topRight => rect.topRight,
      GridResizeHandle.right => rect.centerRight,
      GridResizeHandle.bottomRight => rect.bottomRight,
      GridResizeHandle.bottom => rect.bottomCenter,
      GridResizeHandle.bottomLeft => rect.bottomLeft,
      GridResizeHandle.left => rect.centerLeft,
    };
  }

  GridResizeHandle get _authoredHandle {
    if (!widget.metrics.isLandscape) return widget.handle;
    return switch (widget.handle) {
      GridResizeHandle.topLeft => GridResizeHandle.topLeft,
      GridResizeHandle.top => GridResizeHandle.left,
      GridResizeHandle.topRight => GridResizeHandle.bottomLeft,
      GridResizeHandle.right => GridResizeHandle.bottom,
      GridResizeHandle.bottomRight => GridResizeHandle.bottomRight,
      GridResizeHandle.bottom => GridResizeHandle.right,
      GridResizeHandle.bottomLeft => GridResizeHandle.topRight,
      GridResizeHandle.left => GridResizeHandle.top,
    };
  }

  bool get _isCorner =>
      widget.handle == GridResizeHandle.topLeft ||
      widget.handle == GridResizeHandle.topRight ||
      widget.handle == GridResizeHandle.bottomRight ||
      widget.handle == GridResizeHandle.bottomLeft;

  void _startResize(DragStartDetails details) {
    _startRect = widget.logicalRect;
    _totalDelta = Offset.zero;
    widget.editor.beginResize(widget.item.id, _authoredHandle);
  }

  void _onPanStart(DragStartDetails details) {
    _panActive = true;
    _startResize(details);
  }

  void _onHorizontalStart(DragStartDetails details) {
    _horizontalActive = true;
    _startResize(details);
  }

  void _onResizeUpdate(DragUpdateDetails details) {
    final start = _startRect;
    if (start == null) return;
    _totalDelta += details.delta;
    final landscape = widget.metrics.isLandscape;
    final dx = landscape ? _totalDelta.dy : _totalDelta.dx;
    final dy = landscape ? _totalDelta.dx : _totalDelta.dy;
    final pitch = widget.metrics.pitch;
    var deltaCols = (dx / pitch).round();
    var deltaRows = (dy / pitch).round();
    if (widget.item.settings['lockAspect'] == true) {
      final uniform = deltaCols.abs() >= deltaRows.abs()
          ? deltaCols
          : deltaRows;
      deltaCols = uniform;
      deltaRows = uniform;
    }
    var resized = GridLayoutMath.resizeRect(
      startRect: start,
      handle: _authoredHandle,
      deltaCols: deltaCols,
      deltaRows: deltaRows,
      resolver: widget.transform.resolver,
      metrics: widget.metrics,
      minWidth: widget.minWidth,
      minHeight: widget.minHeight,
      keepFullyVisible: true,
    );
    if (widget.item.settings['lockAspect'] == true) {
      final side = math.max(
        math.max(widget.minWidth, widget.minHeight),
        math.min(resized.w, resized.h),
      );
      resized = widget.transform.clampRect(
        resized.copyWith(w: side, h: side),
        widget.metrics,
        minWidth: widget.minWidth,
        minHeight: widget.minHeight,
        keepFullyVisible: true,
      );
    }
    widget.editor.updateResize(itemId: widget.item.id, resizedRect: resized);
  }

  void _onResizeEnd(DragEndDetails details) {
    _startRect = null;
    _totalDelta = Offset.zero;
    _panActive = false;
    _horizontalActive = false;
    widget.editor.commitResize();
  }

  void _cancelActiveResize() {
    _startRect = null;
    _totalDelta = Offset.zero;
    _panActive = false;
    _horizontalActive = false;
    widget.editor.cancelInteraction();
  }

  void _onPanCancel() {
    if (!_panActive) return;
    _cancelActiveResize();
  }

  void _onHorizontalCancel() {
    if (!_horizontalActive) return;
    _cancelActiveResize();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final anchor = _anchorPoint(widget.pixelRect);
    final visualWidth = _isCorner
        ? 16.0
        : (widget.handle == GridResizeHandle.top ||
              widget.handle == GridResizeHandle.bottom)
        ? 22.0
        : 10.0;
    final visualHeight = _isCorner
        ? 16.0
        : (widget.handle == GridResizeHandle.left ||
              widget.handle == GridResizeHandle.right)
        ? 22.0
        : 10.0;

    final handleVisual = Center(
      child: Container(
        width: visualWidth,
        height: visualHeight,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.colorScheme.surface, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 4),
          ],
        ),
      ),
    );

    return Positioned(
      left: anchor.dx - _hitSize / 2,
      top: anchor.dy - _hitSize / 2,
      width: _hitSize,
      height: _hitSize,
      child: Semantics(
        label: 'Resize ${widget.handle.name}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: _onPanStart,
          onPanUpdate: _onResizeUpdate,
          onPanEnd: _onResizeEnd,
          onPanCancel: _onPanCancel,
          child: RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: <Type, GestureRecognizerFactory>{
              HorizontalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    HorizontalDragGestureRecognizer
                  >(() => HorizontalDragGestureRecognizer(), (instance) {
                    instance
                      ..onStart = _onHorizontalStart
                      ..onUpdate = _onResizeUpdate
                      ..onEnd = _onResizeEnd
                      ..onCancel = _onHorizontalCancel;
                  }),
            },
            child: handleVisual,
          ),
        ),
      ),
    );
  }
}
