import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPageCanvas extends StatefulWidget {
  const DashboardPageCanvas({
    required this.page,
    required this.policy,
    required this.telemetry,
    required this.l10n,
    this.registry = const DashboardWidgetRegistry(),
    this.showGrid = false,
    this.editing = false,
    this.selectedItemId,
    this.onItemSelected,
    this.onItemLongPress,
    this.onBackgroundTap,
    this.onBackgroundLongPress,
    this.onItemMoved,
    this.onItemResized,
    super.key,
  });

  final DashboardPage page;
  final DashboardGridPolicy policy;
  final TelemetryController telemetry;
  final AppLocalizations l10n;
  final DashboardWidgetRegistry registry;
  final bool showGrid;
  final bool editing;
  final String? selectedItemId;
  final ValueChanged<String>? onItemSelected;
  final ValueChanged<String>? onItemLongPress;
  final VoidCallback? onBackgroundTap;
  final VoidCallback? onBackgroundLongPress;
  final void Function(String itemId, DashboardRect rect)? onItemMoved;
  final void Function(String itemId, DashboardRect rect)? onItemResized;

  @override
  State<DashboardPageCanvas> createState() => _DashboardPageCanvasState();
}

class _DashboardPageCanvasState extends State<DashboardPageCanvas> {
  final Map<String, DashboardRect> _draftRects = <String, DashboardRect>{};

  @override
  void didUpdateWidget(covariant DashboardPageCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentIds = widget.page.items.map((item) => item.id).toSet();
    _draftRects.removeWhere((id, _) => !currentIds.contains(id));
    if (!widget.editing && oldWidget.editing) _draftRects.clear();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final safeInsets = MediaQuery.paddingOf(context);
        final viewport = Size(
          math.max(1, constraints.maxWidth - safeInsets.horizontal),
          math.max(1, constraints.maxHeight - safeInsets.vertical),
        );
        final transform = GridTransform(widget.policy);
        final metrics = transform.resolve(viewport);
        final items = <DashboardItem>[...widget.page.items]
          ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

        return Padding(
          padding: safeInsets,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: <Widget>[
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: widget.onBackgroundTap,
                  onLongPress: widget.editing
                      ? null
                      : widget.onBackgroundLongPress,
                  child: const SizedBox.expand(),
                ),
                if (widget.showGrid)
                  CustomPaint(painter: _GridPainter(metrics)),
                ...items.map((item) {
                  final logicalRect = _draftRects[item.id] ?? item.rect;
                  final rect = transform.rectFor(logicalRect, metrics);
                  final widgetContext = DashboardWidgetContext(
                    item: item,
                    telemetry: widget.telemetry.snapshot,
                    historyFor: widget.telemetry.history,
                    l10n: widget.l10n,
                  );
                  return Positioned.fromRect(
                    key: ValueKey<String>(item.id),
                    rect: rect,
                    child: _DashboardCanvasItem(
                      item: item,
                      logicalRect: logicalRect,
                      pixelSize: rect.size,
                      metrics: metrics,
                      transform: transform,
                      editing: widget.editing,
                      selected: widget.selectedItemId == item.id,
                      onSelected: () => widget.onItemSelected?.call(item.id),
                      onLongPress: () => widget.onItemLongPress?.call(item.id),
                      onCancelled: () =>
                          setState(() => _draftRects.remove(item.id)),
                      onDraftChanged: (next) {
                        setState(() => _draftRects[item.id] = next);
                      },
                      onMoveEnd: (next) {
                        widget.onItemMoved?.call(item.id, next);
                        setState(() => _draftRects.remove(item.id));
                      },
                      onResizeEnd: (next) {
                        widget.onItemResized?.call(item.id, next);
                        setState(() => _draftRects.remove(item.id));
                      },
                      child: RepaintBoundary(
                        key: ValueKey<String>(item.id),
                        child: widget.registry.build(context, widgetContext),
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

class _DashboardCanvasItem extends StatefulWidget {
  const _DashboardCanvasItem({
    required this.item,
    required this.logicalRect,
    required this.pixelSize,
    required this.metrics,
    required this.transform,
    required this.editing,
    required this.selected,
    required this.onSelected,
    required this.onLongPress,
    required this.onDraftChanged,
    required this.onCancelled,
    required this.onMoveEnd,
    required this.onResizeEnd,
    required this.child,
  });

  final DashboardItem item;
  final DashboardRect logicalRect;
  final Size pixelSize;
  final GridRuntimeMetrics metrics;
  final GridTransform transform;
  final bool editing;
  final bool selected;
  final VoidCallback onSelected;
  final VoidCallback onLongPress;
  final ValueChanged<DashboardRect> onDraftChanged;
  final VoidCallback onCancelled;
  final ValueChanged<DashboardRect> onMoveEnd;
  final ValueChanged<DashboardRect> onResizeEnd;
  final Widget child;

  @override
  State<_DashboardCanvasItem> createState() => _DashboardCanvasItemState();
}

class _DashboardCanvasItemState extends State<_DashboardCanvasItem> {
  DashboardRect? _gestureStartRect;
  DashboardRect? _latestRect;
  Offset _totalDelta = Offset.zero;

  void _start(DragStartDetails details) {
    if (!widget.editing || widget.item.locked) return;
    widget.onSelected();
    _gestureStartRect = widget.logicalRect;
    _latestRect = widget.logicalRect;
    _totalDelta = Offset.zero;
  }

  void _move(DragUpdateDetails details) {
    final start = _gestureStartRect;
    if (start == null || !widget.editing || widget.item.locked) return;
    _totalDelta += details.delta;
    final pitch = widget.metrics.cellSize + widget.metrics.gap;
    final next = widget.transform.clampRect(
      start.copyWith(
        x: start.x + (_totalDelta.dx / pitch).round(),
        y: start.y + (_totalDelta.dy / pitch).round(),
      ),
      widget.metrics,
      keepFullyVisible: true,
    );
    if (next == _latestRect) return;
    _latestRect = next;
    widget.onDraftChanged(next);
  }

  void _moveEnd(DragEndDetails details) {
    final next = _latestRect;
    _gestureStartRect = null;
    _totalDelta = Offset.zero;
    if (next != null) widget.onMoveEnd(next);
    _latestRect = null;
  }

  void _cancel() {
    _gestureStartRect = null;
    _latestRect = null;
    _totalDelta = Offset.zero;
    widget.onCancelled();
  }

  void _resizeStart(DragStartDetails details) {
    if (!widget.editing || widget.item.locked) return;
    _gestureStartRect = widget.logicalRect;
    _latestRect = widget.logicalRect;
    _totalDelta = Offset.zero;
  }

  void _resize(DragUpdateDetails details) {
    final start = _gestureStartRect;
    if (start == null || !widget.editing || widget.item.locked) return;
    _totalDelta += details.delta;
    final pitch = widget.metrics.cellSize + widget.metrics.gap;
    final next = widget.transform.clampRect(
      start.copyWith(
        w: math.max(1, start.w + (_totalDelta.dx / pitch).round()),
        h: math.max(1, start.h + (_totalDelta.dy / pitch).round()),
      ),
      widget.metrics,
      keepFullyVisible: true,
    );
    if (next == _latestRect) return;
    _latestRect = next;
    widget.onDraftChanged(next);
  }

  void _resizeEnd(DragEndDetails details) {
    final next = _latestRect;
    _gestureStartRect = null;
    _totalDelta = Offset.zero;
    if (next != null) widget.onResizeEnd(next);
    _latestRect = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = dashboardWidgetBorderRadiusForSize(widget.pixelSize);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.editing ? widget.onSelected : null,
            onLongPress: widget.onLongPress,
            onPanStart: widget.editing && !widget.item.locked ? _start : null,
            onPanUpdate: widget.editing && !widget.item.locked ? _move : null,
            onPanEnd: widget.editing && !widget.item.locked ? _moveEnd : null,
            onPanCancel: widget.editing && !widget.item.locked ? _cancel : null,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                IgnorePointer(child: widget.child),
                if (widget.editing && widget.selected)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                if (widget.editing && widget.item.locked)
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.lock,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.editing && widget.selected && !widget.item.locked)
          Positioned(
            right: -9,
            bottom: -9,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _resizeStart,
              onPanUpdate: _resize,
              onPanEnd: _resizeEnd,
              onPanCancel: _cancel,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.surface,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.open_in_full,
                  size: 14,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.metrics);

  final GridRuntimeMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(28)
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
