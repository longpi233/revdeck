import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_preset_controller.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardEditorPage extends ConsumerStatefulWidget {
  const DashboardEditorPage({super.key});

  @override
  ConsumerState<DashboardEditorPage> createState() =>
      _DashboardEditorPageState();
}

class _DashboardEditorPageState extends ConsumerState<DashboardEditorPage> {
  String? _selectedItemId;
  bool _showGrid = true;

  static const _widgetTypes = <String>[
    'numeric_value',
    'arc_gauge',
    'semi_gauge',
    'horizontal_bar',
    'vertical_bar',
    'sparkline',
    'navigation_summary',
    'trip_summary',
    'composite_gauge',
    'text_label',
  ];

  static const _bindingSignals = <String>[
    'engine_rpm',
    'vehicle_speed',
    'coolant_temperature',
    'engine_load',
    'intake_air_temperature',
    'battery_voltage',
  ];

  DashboardItem? _selected(DashboardPresetController controller) {
    final selectedId = _selectedItemId;
    if (selectedId == null) return null;
    for (final item in controller.activePage.items) {
      if (item.id == selectedId) return item;
    }
    return null;
  }

  Future<void> _addWidget() async {
    final l10n = AppLocalizations.of(context);
    final type = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: _widgetTypes
              .map(
                (type) => ListTile(
                  leading: Icon(_iconForType(type)),
                  title: Text(type),
                  onTap: () => Navigator.of(context).pop(type),
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
    if (!mounted || type == null) return;
    final controller = ref.read(dashboardPresetControllerProvider);
    controller.addItem(type: type);
    setState(() => _selectedItemId = controller.activePage.items.last.id);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${l10n.addWidget}: $type')));
  }

  Future<void> _exportJson() async {
    await Clipboard.setData(
      ClipboardData(
        text: ref.read(dashboardPresetControllerProvider).exportJson(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).exportDashboard)),
    );
  }

  Future<void> _importJson() async {
    final inputController = TextEditingController();
    try {
      final source = await Clipboard.getData(Clipboard.kTextPlain);
      inputController.text = source?.text ?? '';
      if (!mounted) return;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context).importDashboard),
          content: SizedBox(
            width: 640,
            child: TextField(
              controller: inputController,
              minLines: 8,
              maxLines: 16,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).dashboardJsonInput,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      final ok = ref
          .read(dashboardPresetControllerProvider)
          .importJson(inputController.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? AppLocalizations.of(context).importDashboard
                : (ref
                          .read(dashboardPresetControllerProvider)
                          .error
                          ?.toString() ??
                      AppLocalizations.of(context).importDashboard),
          ),
        ),
      );
    } finally {
      inputController.dispose();
    }
  }

  Future<void> _renamePage() async {
    final controller = ref.read(dashboardPresetControllerProvider);
    final inputController = TextEditingController(
      text: controller.activePage.name,
    );
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context).renameDashboardPage),
          content: TextField(controller: inputController, autofocus: true),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
      if (accepted == true) controller.renameActivePage(inputController.text);
    } finally {
      inputController.dispose();
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    await ref.read(dashboardPresetControllerProvider).save();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.saveDashboard)));
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(dashboardPresetControllerProvider);
    final telemetry = ref.watch(telemetryControllerProvider);
    final l10n = AppLocalizations.of(context);
    final selected = _selected(controller);
    final selectedBinding = selected?.bindings['value'];
    final validBinding = _bindingSignals.contains(selectedBinding)
        ? selectedBinding
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboardEditor),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.undo,
            onPressed: controller.canUndo ? controller.undo : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: l10n.redo,
            onPressed: controller.canRedo ? controller.redo : null,
            icon: const Icon(Icons.redo),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'export':
                  _exportJson();
                case 'import':
                  _importJson();
                case 'rename':
                  _renamePage();
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              PopupMenuItem(value: 'export', child: Text(l10n.exportDashboard)),
              PopupMenuItem(value: 'import', child: Text(l10n.importDashboard)),
              PopupMenuItem(
                value: 'rename',
                child: Text(l10n.renameDashboardPage),
              ),
            ],
          ),
          IconButton(
            tooltip: l10n.saveDashboard,
            onPressed: controller.isSaving ? null : _save,
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          _EditorToolbar(
            controller: controller,
            showGrid: _showGrid,
            onGridChanged: (value) => setState(() => _showGrid = value),
            onAddPage: controller.addPage,
            onDeletePage: controller.removeActivePage,
          ),
          Expanded(
            child: _EditorCanvas(
              page: controller.activePage,
              policy: controller.preset.grid,
              showGrid: _showGrid,
              selectedItemId: _selectedItemId,
              telemetry: telemetry,
              l10n: l10n,
              onSelect: (id) => setState(() => _selectedItemId = id),
              onMove: controller.moveItem,
              onResize: controller.resizeItem,
            ),
          ),
          if (selected != null)
            _InspectorPanel(
              item: selected,
              validBinding: validBinding,
              widgetTypes: _widgetTypes,
              bindingSignals: _bindingSignals,
              onTypeChanged: (type) =>
                  controller.updateItem(selected.id, type: type),
              onBindingChanged: (signalId) => controller.updateItem(
                selected.id,
                bindings: <String, String>{
                  ...selected.bindings,
                  'value': signalId,
                },
              ),
              onSettingsChanged: (changes) => controller.updateItem(
                selected.id,
                settings: <String, dynamic>{...selected.settings, ...changes},
              ),
              onStyleChanged: (changes) => controller.updateItem(
                selected.id,
                style: <String, dynamic>{...selected.style, ...changes},
              ),
              onVisibilityChanged: (visible) =>
                  controller.updateItem(selected.id, visible: visible),
              onLockedChanged: (locked) =>
                  controller.updateItem(selected.id, locked: locked),
              onReorder: (forward) =>
                  controller.reorderItem(selected.id, forward: forward),
              onDuplicate: () {
                controller.duplicateItem(selected.id);
                setState(() => _selectedItemId = null);
              },
              onRemove: () {
                controller.removeItem(selected.id);
                setState(() => _selectedItemId = null);
              },
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(l10n.selectWidget),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addWidget,
        icon: const Icon(Icons.add),
        label: Text(l10n.addWidget),
      ),
    );
  }
}

class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.controller,
    required this.showGrid,
    required this.onGridChanged,
    required this.onAddPage,
    required this.onDeletePage,
  });

  final DashboardPresetController controller;
  final bool showGrid;
  final ValueChanged<bool> onGridChanged;
  final VoidCallback onAddPage;
  final VoidCallback onDeletePage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pages = controller.preset.pages;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: <Widget>[
            const Icon(Icons.dashboard_customize_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: controller.preset.activePageId,
                  items: pages
                      .map(
                        (page) => DropdownMenuItem<String>(
                          value: page.id,
                          child: Text(page.name),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value != null) controller.setActivePage(value);
                  },
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.newDashboardPage,
              onPressed: onAddPage,
              icon: const Icon(Icons.add_box_outlined),
            ),
            IconButton(
              tooltip: l10n.deleteDashboardPage,
              onPressed: pages.length > 1 ? onDeletePage : null,
              icon: const Icon(Icons.delete_outline),
            ),
            const VerticalDivider(width: 16),
            Text(l10n.dashboardGridOverlay),
            Switch(value: showGrid, onChanged: onGridChanged),
          ],
        ),
      ),
    );
  }
}

class _EditorCanvas extends StatelessWidget {
  const _EditorCanvas({
    required this.page,
    required this.policy,
    required this.showGrid,
    required this.selectedItemId,
    required this.telemetry,
    required this.l10n,
    required this.onSelect,
    required this.onMove,
    required this.onResize,
  });

  final DashboardPage page;
  final DashboardGridPolicy policy;
  final bool showGrid;
  final String? selectedItemId;
  final TelemetryController telemetry;
  final AppLocalizations l10n;
  final ValueChanged<String> onSelect;
  final void Function(String itemId, DashboardRect rect) onMove;
  final void Function(String itemId, DashboardRect rect) onResize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = MediaQuery.paddingOf(context);
        final viewport = Size(
          math.max(1, constraints.maxWidth - padding.horizontal),
          math.max(1, constraints.maxHeight - padding.vertical),
        );
        final transform = GridTransform(policy);
        final metrics = transform.resolve(viewport);
        final items = [...page.items]
          ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
        return Padding(
          padding: padding,
          child: InteractiveViewer(
            minScale: 0.25,
            maxScale: 4,
            boundaryMargin: const EdgeInsets.all(160),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (showGrid)
                      CustomPaint(painter: _EditorGridPainter(metrics)),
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
                        child: _EditorItem(
                          item: item,
                          preview: const DashboardWidgetRegistry().build(
                            context,
                            widgetContext,
                          ),
                          selected: item.id == selectedItemId,
                          metrics: metrics,
                          onTap: () => onSelect(item.id),
                          onMove: onMove,
                          onResize: onResize,
                        ),
                      );
                    }),
                    if (items.isEmpty)
                      Center(
                        child: Text(
                          AppLocalizations.of(context).dashboardNoWidgets,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EditorItem extends StatefulWidget {
  const _EditorItem({
    required this.item,
    required this.preview,
    required this.selected,
    required this.metrics,
    required this.onTap,
    required this.onMove,
    required this.onResize,
  });

  final DashboardItem item;
  final Widget preview;
  final bool selected;
  final GridRuntimeMetrics metrics;
  final VoidCallback onTap;
  final void Function(String itemId, DashboardRect rect) onMove;
  final void Function(String itemId, DashboardRect rect) onResize;

  @override
  State<_EditorItem> createState() => _EditorItemState();
}

class _EditorItemState extends State<_EditorItem> {
  DashboardRect? _startRect;
  Offset _dragTotal = Offset.zero;
  Offset _resizeTotal = Offset.zero;

  void _startDrag(DragStartDetails details) {
    _startRect = widget.item.rect;
    _dragTotal = Offset.zero;
  }

  void _drag(DragUpdateDetails details) {
    final start = _startRect;
    if (start == null || widget.item.locked) return;
    _dragTotal += details.delta;
    final pitch = widget.metrics.cellSize + widget.metrics.gap;
    final next = start.copyWith(
      x: start.x + (_dragTotal.dx / pitch).round(),
      y: start.y + (_dragTotal.dy / pitch).round(),
    );
    widget.onMove(widget.item.id, next);
  }

  void _startResize(DragStartDetails details) {
    _startRect = widget.item.rect;
    _resizeTotal = Offset.zero;
  }

  void _resize(DragUpdateDetails details) {
    final start = _startRect;
    if (start == null || widget.item.locked) return;
    _resizeTotal += details.delta;
    final pitch = widget.metrics.cellSize + widget.metrics.gap;
    final next = start.copyWith(
      w: math.max(1, start.w + (_resizeTotal.dx / pitch).round()),
      h: math.max(1, start.h + (_resizeTotal.dy / pitch).round()),
    );
    widget.onResize(widget.item.id, next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onPanStart: _startDrag,
          onPanUpdate: _drag,
          child: InteractiveViewer(
            minScale: 0.25,
            maxScale: 4,
            boundaryMargin: const EdgeInsets.all(160),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withAlpha(140),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: widget.selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  width: widget.selected ? 2 : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  IgnorePointer(child: widget.preview),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: widget.selected ? 2 : 1,
                      ),
                    ),
                  ),
                  if (widget.item.locked)
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.lock,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (widget.selected && !widget.item.locked)
          Positioned(
            right: -8,
            bottom: -8,
            child: GestureDetector(
              onPanStart: _startResize,
              onPanUpdate: _resize,
              child: Container(
                width: 28,
                height: 28,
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

class _NumberEditorField extends StatelessWidget {
  const _NumberEditorField({
    required this.label,
    required this.value,
    required this.onSubmitted,
    this.integer = false,
  });

  final String label;
  final Object? value;
  final ValueChanged<num> onSubmitted;
  final bool integer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      child: TextFormField(
        initialValue: value?.toString() ?? '',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onFieldSubmitted: (text) {
          final parsed = integer ? int.tryParse(text) : num.tryParse(text);
          if (parsed != null) onSubmitted(parsed);
        },
      ),
    );
  }
}

class _StringEditorField extends StatelessWidget {
  const _StringEditorField({
    required this.label,
    required this.value,
    required this.onSubmitted,
  });

  final String label;
  final String value;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: TextFormField(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        onFieldSubmitted: onSubmitted,
      ),
    );
  }
}

class _InspectorPanel extends StatelessWidget {
  const _InspectorPanel({
    required this.item,
    required this.validBinding,
    required this.widgetTypes,
    required this.bindingSignals,
    required this.onTypeChanged,
    required this.onBindingChanged,
    required this.onSettingsChanged,
    required this.onStyleChanged,
    required this.onVisibilityChanged,
    required this.onLockedChanged,
    required this.onReorder,
    required this.onDuplicate,
    required this.onRemove,
  });

  final DashboardItem item;
  final String? validBinding;
  final List<String> widgetTypes;
  final List<String> bindingSignals;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onBindingChanged;
  final ValueChanged<Map<String, dynamic>> onSettingsChanged;
  final ValueChanged<Map<String, dynamic>> onStyleChanged;
  final ValueChanged<bool> onVisibilityChanged;
  final ValueChanged<bool> onLockedChanged;
  final ValueChanged<bool> onReorder;
  final VoidCallback onDuplicate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      elevation: 2,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: <Widget>[
              Text(item.id, style: Theme.of(context).textTheme.labelMedium),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: widgetTypes.contains(item.type)
                      ? item.type
                      : null,
                  decoration: InputDecoration(labelText: l10n.widgetType),
                  items: widgetTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value != null) onTypeChanged(value);
                  },
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  initialValue: validBinding,
                  decoration: InputDecoration(labelText: l10n.binding),
                  items: bindingSignals
                      .map(
                        (signal) => DropdownMenuItem<String>(
                          value: signal,
                          child: Text(signal),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value != null) onBindingChanged(value);
                  },
                ),
              ),
              _NumberEditorField(
                label: l10n.widgetMin,
                value: item.settings['min'],
                onSubmitted: (value) => onSettingsChanged({'min': value}),
              ),
              _NumberEditorField(
                label: l10n.widgetMax,
                value: item.settings['max'],
                onSubmitted: (value) => onSettingsChanged({'max': value}),
              ),
              _NumberEditorField(
                label: l10n.widgetPrecision,
                value: item.settings['precision'],
                integer: true,
                onSubmitted: (value) => onSettingsChanged({'precision': value}),
              ),
              _StringEditorField(
                label: l10n.widgetAccent,
                value: item.style['accent'] as String? ?? '',
                onSubmitted: (value) => onStyleChanged({'accent': value}),
              ),
              FilterChip(
                selected: item.visible,
                label: Text(l10n.showWidget),
                onSelected: onVisibilityChanged,
              ),
              FilterChip(
                selected: item.locked,
                label: Text(l10n.lockWidget),
                onSelected: onLockedChanged,
              ),
              IconButton(
                tooltip: l10n.sendToBack,
                onPressed: () => onReorder(false),
                icon: const Icon(Icons.vertical_align_bottom),
              ),
              IconButton(
                tooltip: l10n.bringToFront,
                onPressed: () => onReorder(true),
                icon: const Icon(Icons.vertical_align_top),
              ),
              IconButton(
                tooltip: l10n.redo,
                onPressed: onDuplicate,
                icon: const Icon(Icons.copy_outlined),
              ),
              IconButton(
                tooltip: l10n.removeWidget,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorGridPainter extends CustomPainter {
  const _EditorGridPainter(this.metrics);

  final GridRuntimeMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(28)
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
  bool shouldRepaint(covariant _EditorGridPainter oldDelegate) =>
      oldDelegate.metrics != metrics;
}

IconData _iconForType(String type) {
  return switch (type) {
    'numeric_value' => Icons.pin,
    'arc_gauge' || 'semi_gauge' => Icons.speed,
    'horizontal_bar' || 'linear_bar' => Icons.horizontal_rule,
    'vertical_bar' => Icons.bar_chart,
    'sparkline' => Icons.show_chart,
    'navigation_summary' => Icons.navigation,
    'trip_summary' => Icons.route,
    'composite_gauge' => Icons.widgets_outlined,
    _ => Icons.text_fields,
  };
}
