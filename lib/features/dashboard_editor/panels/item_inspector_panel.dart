import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_settings_validator.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/widgets/signal_picker_sheet.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Opens the adaptive widget property inspector as a modal bottom sheet on
/// compact viewports, with a transparency toggle so users can inspect live
/// canvas changes underneath.
Future<void> showItemInspectorSheet({
  required BuildContext context,
  required DashboardEditorController editor,
  required DashboardItem item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: false,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.transparent,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _ModalInspectorSheet(
      editor: editor,
      initialItem: item,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class _ModalInspectorSheet extends StatefulWidget {
  const _ModalInspectorSheet({
    required this.editor,
    required this.initialItem,
    required this.onClose,
  });

  final DashboardEditorController editor;
  final DashboardItem initialItem;
  final VoidCallback onClose;

  @override
  State<_ModalInspectorSheet> createState() => _ModalInspectorSheetState();
}

class _ModalInspectorSheetState extends State<_ModalInspectorSheet> {
  bool _transparent = false;
  bool _committed = false;
  bool _rolledBack = false;
  int? _transactionToken;

  @override
  void initState() {
    super.initState();
    _transactionToken = widget.editor.beginInspectorTransaction();
  }

  void _rollbackIfNeeded() {
    if (_committed || _rolledBack) return;
    _rolledBack = true;
    widget.editor.rollbackInspectorTransaction(token: _transactionToken);
  }

  @override
  void dispose() {
    if (!_committed &&
        !_rolledBack &&
        widget.editor.hasActiveInspectorTransaction) {
      final token = _transactionToken;
      Future.microtask(
        () => widget.editor.rollbackInspectorTransaction(token: token),
      );
    }
    super.dispose();
  }

  void _handleCommit() {
    _committed = true;
    widget.editor.commitInspectorTransaction(token: _transactionToken);
    widget.onClose();
  }

  void _handleCancel() {
    _rollbackIfNeeded();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope<Object?>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _rollbackIfNeeded();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: FractionallySizedBox(
          heightFactor: 0.9,
          child: Material(
            color: _transparent
                ? theme.colorScheme.surface.withAlpha(122)
                : theme.colorScheme.surface,
            elevation: _transparent ? 0 : 8,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: ListenableBuilder(
              listenable: widget.editor,
              builder: (context, _) {
                DashboardItem current = widget.initialItem;
                for (final candidate in widget.editor.activePage.items) {
                  if (candidate.id == widget.initialItem.id) {
                    current = candidate;
                    break;
                  }
                }
                return ItemInspectorPanel(
                  editor: widget.editor,
                  item: current,
                  isModal: true,
                  isTransparent: _transparent,
                  onToggleTransparent: () =>
                      setState(() => _transparent = !_transparent),
                  onCommit: _handleCommit,
                  onCancel: _handleCancel,
                  onClose: _handleCancel,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Capability-driven tabbed property inspector usable both as a docked side
/// panel on landscape/wide viewports and inside a modal bottom sheet on
/// compact screens.
class ItemInspectorPanel extends StatefulWidget {
  const ItemInspectorPanel({
    required this.editor,
    required this.item,
    this.isModal = false,
    this.isTransparent = false,
    this.onToggleTransparent,
    this.onCommit,
    this.onCancel,
    this.onClose,
    super.key,
  });

  final DashboardEditorController editor;
  final DashboardItem? item;
  final bool isModal;
  final bool isTransparent;
  final VoidCallback? onToggleTransparent;
  final VoidCallback? onCommit;
  final VoidCallback? onCancel;
  final VoidCallback? onClose;

  @override
  State<ItemInspectorPanel> createState() => _ItemInspectorPanelState();
}

class _ItemInspectorPanelState extends State<ItemInspectorPanel> {
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();
  final TextEditingController _precisionController = TextEditingController();
  final TextEditingController _redlineController = TextEditingController();
  final TextEditingController _alertMinController = TextEditingController();
  final TextEditingController _alertMaxController = TextEditingController();
  final TextEditingController _warningAtController = TextEditingController();
  final TextEditingController _criticalAtController = TextEditingController();
  final TextEditingController _accentController = TextEditingController();
  final TextEditingController _statusNormalController = TextEditingController();
  final TextEditingController _statusWarningController =
      TextEditingController();
  final TextEditingController _statusCriticalController =
      TextEditingController();
  final TextEditingController _statusWarningAtController =
      TextEditingController();
  final TextEditingController _statusCriticalAtController =
      TextEditingController();

  String? _syncedItemId;
  DashboardItem? _lastDispatchedItem;
  late String _type;
  late Map<String, String> _bindings;
  late Map<String, Map<String, dynamic>> _slots;
  String? _expandedSlot;
  String? _template;
  String? _labelKey;
  late String _align;
  late String _barOrientation;
  late String _needleStyle;
  late bool _showName;
  late bool _showValue;
  late bool _showUnit;
  late bool _showTicks;
  late bool _showChartAxis;
  late bool _lockAspect;
  late bool _alertEnabled;
  late bool _autoScale;
  late bool _locked;
  EditorInspectorTab _tab = EditorInspectorTab.data;
  String? _validationError;
  bool _suppressPreview = false;

  late final List<TextEditingController> _liveControllers =
      <TextEditingController>[
        _labelController,
        _unitController,
        _textController,
        _minController,
        _maxController,
        _precisionController,
        _redlineController,
        _alertMinController,
        _alertMaxController,
        _warningAtController,
        _criticalAtController,
        _accentController,
        _statusNormalController,
        _statusWarningController,
        _statusCriticalController,
        _statusWarningAtController,
        _statusCriticalAtController,
      ];

  void _onControllerChanged() {
    if (_suppressPreview || !mounted) return;
    _previewLive();
  }

  @override
  void initState() {
    super.initState();
    _tab = widget.editor.inspectorTab;
    _syncFromItem(widget.item, force: true);
    for (final controller in _liveControllers) {
      controller.addListener(_onControllerChanged);
    }
  }

  @override
  void didUpdateWidget(covariant ItemInspectorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item?.id != _syncedItemId) {
      _syncFromItem(widget.item, force: true);
    } else if (widget.item != null && widget.item != oldWidget.item) {
      if (widget.item == _lastDispatchedItem) {
        _locked = widget.item!.locked;
      } else {
        // Resync form state on external undo/redo/restore while preserving
        // active cursor position inside unchanged text fields.
        _syncFromItem(widget.item, force: true);
      }
    }
  }

  void _syncControllerText(TextEditingController controller, String next) {
    if (controller.text != next) {
      controller.text = next;
    }
  }

  void _syncFromItem(DashboardItem? item, {bool force = false}) {
    if (item == null) {
      _syncedItemId = null;
      return;
    }
    if (!force && _syncedItemId == item.id) return;
    _syncedItemId = item.id;
    _validationError = null;
    _type = item.type;
    _bindings = <String, String>{...item.bindings};
    _slots = <String, Map<String, dynamic>>{};
    final rawSlots = item.settings['slots'];
    if (rawSlots is Map) {
      for (final entry in rawSlots.entries) {
        if (entry.value is Map) {
          _slots[entry.key.toString()] = (entry.value as Map).map(
            (key, value) => MapEntry(key.toString(), value),
          );
        }
      }
    }
    _expandedSlot = null;
    _template = item.settings['template'] as String?;
    _labelKey = item.settings['labelKey'] as String?;
    _align = item.settings['align'] as String? ?? 'left';
    _barOrientation = item.settings['barOrientation'] as String? ?? 'auto';
    _needleStyle = item.settings['needleStyle'] as String? ?? 'outer';
    _showName = item.settings['showName'] as bool? ?? true;
    _showValue = item.settings['showValue'] as bool? ?? true;
    _showUnit = item.settings['showUnit'] as bool? ?? true;
    _showTicks = item.settings['showTicks'] as bool? ?? true;
    _showChartAxis = item.settings['showChartAxis'] as bool? ?? true;
    _lockAspect = item.settings['lockAspect'] as bool? ?? false;
    _alertEnabled = item.settings['alertEnabled'] as bool? ?? false;
    _autoScale = item.settings['autoScale'] as bool? ?? true;
    _locked = item.locked;

    _suppressPreview = true;
    try {
      _syncControllerText(
        _labelController,
        item.settings['label'] as String? ?? '',
      );
      _syncControllerText(
        _unitController,
        item.settings['unit'] as String? ?? '',
      );
      _syncControllerText(
        _textController,
        item.settings['text'] as String? ?? '',
      );
      _syncControllerText(
        _minController,
        (item.settings['min'] ?? '').toString(),
      );
      _syncControllerText(
        _maxController,
        (item.settings['max'] ?? '').toString(),
      );
      _syncControllerText(
        _precisionController,
        (item.settings['precision'] ?? 0).toString(),
      );
      _syncControllerText(
        _redlineController,
        (item.settings['redline'] ?? '').toString(),
      );
      _syncControllerText(
        _alertMinController,
        (item.settings['alertMin'] ?? '').toString(),
      );
      _syncControllerText(
        _alertMaxController,
        (item.settings['alertMax'] ?? '').toString(),
      );
      _syncControllerText(
        _warningAtController,
        (item.style['warningAt'] ?? '').toString(),
      );
      _syncControllerText(
        _criticalAtController,
        (item.style['criticalAt'] ?? '').toString(),
      );
      _syncControllerText(
        _accentController,
        item.style['accent'] as String? ?? '',
      );
      _syncControllerText(
        _statusNormalController,
        item.settings['statusNormalText'] as String? ?? '',
      );
      _syncControllerText(
        _statusWarningController,
        item.settings['statusWarningText'] as String? ?? '',
      );
      _syncControllerText(
        _statusCriticalController,
        item.settings['statusCriticalText'] as String? ?? '',
      );
      _syncControllerText(
        _statusWarningAtController,
        (item.settings['statusWarningAt'] ?? '').toString(),
      );
      _syncControllerText(
        _statusCriticalAtController,
        (item.settings['statusCriticalAt'] ?? '').toString(),
      );
    } finally {
      _suppressPreview = false;
    }

    final spec = DashboardWidgetSpecs.of(_type);
    if (_tab == EditorInspectorTab.alerts &&
        !spec.capabilities.supportsAlertsTab) {
      _tab = EditorInspectorTab.data;
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _unitController.dispose();
    _textController.dispose();
    _minController.dispose();
    _maxController.dispose();
    _precisionController.dispose();
    _redlineController.dispose();
    _alertMinController.dispose();
    _alertMaxController.dispose();
    _warningAtController.dispose();
    _criticalAtController.dispose();
    _accentController.dispose();
    _statusNormalController.dispose();
    _statusWarningController.dispose();
    _statusCriticalController.dispose();
    _statusWarningAtController.dispose();
    _statusCriticalAtController.dispose();
    super.dispose();
  }

  void _selectTab(EditorInspectorTab tab) {
    setState(() => _tab = tab);
    widget.editor.setInspectorTab(tab);
  }

  DashboardItem? _buildCandidateItem({required bool showValidationError}) {
    final item = widget.item;
    if (item == null) return null;
    final spec = DashboardWidgetSpecs.of(_type);
    final caps = spec.capabilities;

    final settings = <String, dynamic>{
      ...item.settings,
      'label': _labelController.text.trim(),
      'showName': _showName,
      'showValue': _showValue,
      'showUnit': _showUnit,
      'lockAspect': _lockAspect,
    };
    if (_labelKey == null) {
      settings.remove('labelKey');
    } else {
      settings['labelKey'] = _labelKey;
    }

    if (_type == 'numeric_value') {
      settings['align'] = _align;
    }
    if (_type == 'horizontal_bar' ||
        _type == 'vertical_bar' ||
        _type == 'linear_bar') {
      settings['showTicks'] = _showTicks;
      if (_barOrientation == 'auto') {
        settings.remove('barOrientation');
      } else {
        settings['barOrientation'] = _barOrientation;
      }
    }
    if (_type == 'arc_gauge' || _type == 'semi_gauge') {
      settings['showTicks'] = _showTicks;
      settings['needleStyle'] = _needleStyle;
    }
    if (_type == 'sparkline') {
      settings['showChartAxis'] = _showChartAxis;
    }
    if (_type == 'status_badge') {
      if (_statusNormalController.text.trim().isEmpty) {
        settings.remove('statusNormalText');
      } else {
        settings['statusNormalText'] = _statusNormalController.text.trim();
      }
      if (_statusWarningController.text.trim().isEmpty) {
        settings.remove('statusWarningText');
      } else {
        settings['statusWarningText'] = _statusWarningController.text.trim();
      }
      if (_statusCriticalController.text.trim().isEmpty) {
        settings.remove('statusCriticalText');
      } else {
        settings['statusCriticalText'] = _statusCriticalController.text.trim();
      }
      if (_statusWarningAtController.text.trim().isEmpty) {
        settings.remove('statusWarningAt');
      } else {
        settings['statusWarningAt'] = _parseNumber(
          _statusWarningAtController.text,
          80,
        );
      }
      if (_statusCriticalAtController.text.trim().isEmpty) {
        settings.remove('statusCriticalAt');
      } else {
        settings['statusCriticalAt'] = _parseNumber(
          _statusCriticalAtController.text,
          95,
        );
      }
    }
    if (caps.supportsTemplate) {
      if (_template != null) {
        settings['template'] = _template;
      } else if (item.children.isEmpty) {
        settings['template'] = DashboardWidgetSpecs.compositeTemplates.first.id;
      } else {
        settings.remove('template');
      }
      final cleanedSlots = <String, Map<String, dynamic>>{};
      for (final entry in _slots.entries) {
        if (entry.value.isNotEmpty) {
          cleanedSlots[entry.key] = Map<String, dynamic>.from(entry.value);
        }
      }
      if (cleanedSlots.isEmpty) {
        settings.remove('slots');
      } else {
        settings['slots'] = cleanedSlots;
      }
    }

    if (caps.supportsUnitOverride) {
      settings['unit'] = _unitController.text.trim();
    }
    if (caps.supportsCustomText) {
      settings['text'] = _textController.text.trim();
    }
    if (caps.supportsNumericRange) {
      final primarySignal = SignalCatalog.byId(_bindings['value'] ?? '');
      settings['min'] = _parseNumber(
        _minController.text,
        primarySignal?.defaultMin ?? 0,
      );
      settings['max'] = _parseNumber(
        _maxController.text,
        primarySignal?.defaultMax ?? 100,
      );
    }
    if (caps.supportsPrecision) {
      settings['precision'] = _parseNumber(_precisionController.text, 0);
    }
    if (caps.supportsRedline) {
      if (_redlineController.text.trim().isEmpty) {
        settings.remove('redline');
      } else {
        settings['redline'] = _parseNumber(_redlineController.text, 0);
      }
    }
    if (caps.supportsAutoScale) {
      settings['autoScale'] = _autoScale;
    }
    if (caps.supportsThresholds) {
      settings['alertEnabled'] = _alertEnabled;
      if (_alertMinController.text.trim().isEmpty) {
        settings.remove('alertMin');
      } else {
        settings['alertMin'] = _parseNumber(_alertMinController.text, 0);
      }
      if (_alertMaxController.text.trim().isEmpty) {
        settings.remove('alertMax');
      } else {
        settings['alertMax'] = _parseNumber(_alertMaxController.text, 100);
      }
    }

    final issues = const DashboardSettingsValidator().validate(settings);
    final style = <String, dynamic>{...item.style};
    if (caps.supportsAccentColor) {
      final accent = _accentController.text.trim();
      if (accent.isEmpty) {
        style.remove('accent');
      } else {
        style['accent'] = accent;
      }
    }
    if (caps.supportsThresholds) {
      final warning = _parseOptionalFinite(_warningAtController.text);
      final critical = _parseOptionalFinite(_criticalAtController.text);
      if (warning == _invalidNumber || critical == _invalidNumber) {
        if (showValidationError) {
          setState(
            () => _validationError = AppLocalizations.of(
              context,
            ).invalidDashboardSettings,
          );
        }
        return null;
      }
      if (warning == null) {
        style.remove('warningAt');
      } else {
        style['warningAt'] = warning;
      }
      if (critical == null) {
        style.remove('criticalAt');
      } else {
        style['criticalAt'] = critical;
      }
    }

    if (issues.isNotEmpty) {
      if (showValidationError) {
        setState(
          () => _validationError = AppLocalizations.of(
            context,
          ).invalidDashboardSettings,
        );
      }
      return null;
    }

    if (_validationError != null) {
      setState(() => _validationError = null);
    }
    final resolvedBindings = <String, String>{..._bindings};
    if (_type == 'composite_gauge' && resolvedBindings['speed'] != null) {
      resolvedBindings['value'] = resolvedBindings['speed']!;
    }

    return item.copyWith(
      type: _type,
      bindings: resolvedBindings,
      settings: settings,
      style: style,
      locked: _locked,
      visible: item.visible,
    );
  }

  void _previewLive() {
    final candidate = _buildCandidateItem(showValidationError: false);
    if (candidate == null) return;
    _lastDispatchedItem = candidate;
    widget.editor.dispatch(
      ReplaceItemCommand(candidate),
      recordUndo: !widget.editor.hasActiveInspectorTransaction,
    );
  }

  bool _applyChanges({bool closeAfter = false}) {
    final candidate = _buildCandidateItem(showValidationError: true);
    if (candidate == null) return false;
    _lastDispatchedItem = candidate;
    widget.editor.dispatch(
      ReplaceItemCommand(candidate),
      recordUndo: !widget.editor.hasActiveInspectorTransaction,
    );
    if (closeAfter) {
      (widget.onCommit ?? widget.onClose)?.call();
    }
    return true;
  }

  void _updateRect({int? x, int? y, int? w, int? h}) {
    final item = widget.item;
    if (item == null || item.locked) return;
    final spec = DashboardWidgetSpecs.of(item.type);
    final metrics = widget.editor.lastMetrics;
    var nextW = math.max(spec.minWidth, w ?? item.rect.w);
    var nextH = math.max(spec.minHeight, h ?? item.rect.h);
    if (_lockAspect && (w != null || h != null)) {
      final minSquare = math.max(spec.minWidth, spec.minHeight);
      var targetSide = math.max(minSquare, w ?? h ?? minSquare);
      if (metrics != null) {
        final bounds = metrics.authoredVisibleBounds();
        final maxSquare = math.max(
          minSquare,
          math.min(bounds.width, bounds.height),
        );
        targetSide = targetSide.clamp(minSquare, maxSquare);
      }
      nextW = targetSide;
      nextH = targetSide;
    }
    final raw = item.rect.copyWith(
      x: math.max(0, x ?? item.rect.x),
      y: math.max(0, y ?? item.rect.y),
      w: nextW,
      h: nextH,
    );
    final next = metrics != null
        ? GridPolicyResolver(widget.editor.preset.grid).clampRect(
            raw,
            metrics,
            minWidth: _lockAspect ? nextW : spec.minWidth,
            minHeight: _lockAspect ? nextH : spec.minHeight,
            keepFullyVisible: true,
          )
        : raw;
    widget.editor.dispatch(
      MoveItemCommand(itemId: item.id, rect: next),
      recordUndo: !widget.editor.hasActiveInspectorTransaction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final item = widget.item;

    if (item == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.touch_app_outlined,
                size: 36,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.selectWidget,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.widgetPropertiesHint,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final spec = DashboardWidgetSpecs.of(_type);
    final caps = spec.capabilities;
    final availableTabs = <EditorInspectorTab>[
      EditorInspectorTab.data,
      EditorInspectorTab.display,
      if (caps.supportsAlertsTab) EditorInspectorTab.alerts,
      EditorInspectorTab.layout,
    ];
    final currentTab = availableTabs.contains(_tab)
        ? _tab
        : EditorInspectorTab.data;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
          child: Row(
            children: <Widget>[
              Icon(
                DashboardWidgetCatalog.widgetIcon(_type),
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  DashboardWidgetCatalog.widgetName(l10n, _type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (widget.onToggleTransparent != null)
                IconButton(
                  tooltip: l10n.transparentOverlay,
                  isSelected: widget.isTransparent,
                  onPressed: widget.onToggleTransparent,
                  icon: Icon(
                    widget.isTransparent
                        ? Icons.visibility_outlined
                        : Icons.opacity,
                    size: 20,
                  ),
                ),
              if (widget.onCancel != null || widget.onClose != null)
                IconButton(
                  tooltip: l10n.closeInspector,
                  onPressed: widget.onCancel ?? widget.onClose,
                  icon: const Icon(Icons.close, size: 20),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: availableTabs
                  .map(
                    (tab) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        showCheckmark: false,
                        selected: tab == currentTab,
                        label: Text(_tabLabel(l10n, tab)),
                        onSelected: (_) => _selectTab(tab),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            key: const ValueKey<String>('dashboard-item-editor-form'),
            padding: const EdgeInsets.all(16),
            children: switch (currentTab) {
              EditorInspectorTab.data => _buildDataTab(context, spec),
              EditorInspectorTab.display => _buildDisplayTab(context, spec),
              EditorInspectorTab.alerts => _buildAlertsTab(context),
              EditorInspectorTab.layout => _buildLayoutTab(context, item),
            },
          ),
        ),
        if (_validationError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _validationError!,
                    key: const ValueKey<String>('dashboard-settings-error'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (widget.isModal)
                  TextButton(
                    onPressed: widget.onCancel ?? widget.onClose,
                    child: Text(l10n.cancel),
                  ),
                FilledButton.icon(
                  onPressed: () => _applyChanges(closeAfter: widget.isModal),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(
                    widget.isModal ? l10n.saveDashboard : l10n.applyChanges,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _tabLabel(AppLocalizations l10n, EditorInspectorTab tab) {
    return switch (tab) {
      EditorInspectorTab.data => l10n.inspectorDataTab,
      EditorInspectorTab.display => l10n.inspectorDisplayTab,
      EditorInspectorTab.alerts => l10n.inspectorAlertsTab,
      EditorInspectorTab.layout => l10n.inspectorLayoutTab,
    };
  }

  List<Widget> _buildDataTab(BuildContext context, DashboardWidgetSpec spec) {
    final l10n = AppLocalizations.of(context);
    final caps = spec.capabilities;
    final knownTypes = <String>[
      ...DashboardWidgetCatalog.basicSpecs.map((s) => s.type),
      'composite_gauge',
    ];
    if (!knownTypes.contains(_type)) knownTypes.add(_type);

    return <Widget>[
      DropdownButtonFormField<String>(
        initialValue: _type,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.widgetType),
        items: knownTypes
            .map(
              (candidate) => DropdownMenuItem<String>(
                value: candidate,
                child: Text(
                  DashboardWidgetCatalog.widgetName(l10n, candidate),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(growable: false),
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _type = value;
            final nextSpec = DashboardWidgetSpecs.of(value);
            if (_type == 'composite_gauge' &&
                (widget.item?.children.isEmpty ?? true)) {
              _template ??= 'classic_quad';
            }
            for (final slot in nextSpec.bindingSlots) {
              _bindings.putIfAbsent(slot.slotKey, () => slot.defaultSignalId);
            }
          });
          _previewLive();
        },
      ),
      const SizedBox(height: 12),
      if (caps.supportsTemplate) ...<Widget>[
        DropdownButtonFormField<String>(
          initialValue:
              DashboardWidgetSpecs.compositeTemplates.any(
                (t) => t.id == _template,
              )
              ? _template
              : DashboardWidgetSpecs.compositeTemplates.first.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.clusterTemplate),
          items: DashboardWidgetSpecs.compositeTemplates
              .map(
                (template) => DropdownMenuItem<String>(
                  value: template.id,
                  child: Text(
                    DashboardWidgetCatalog.templateName(l10n, template.id),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _template = value);
            _previewLive();
          },
        ),
        const SizedBox(height: 12),
      ],
      if (caps.supportsSignalBindings)
        for (final slot in spec.bindingSlots.where((s) => s.isTelemetrySignal))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: caps.supportsTemplate
                ? _buildCompositeSlotTile(context, slot)
                : _SignalPickerField(
                    label: DashboardWidgetCatalog.slotLabel(l10n, slot.slotKey),
                    value: _bindings[slot.slotKey] ?? slot.defaultSignalId,
                    onChanged: (signalId) {
                      _suppressPreview = true;
                      try {
                        setState(() {
                          final previousId =
                              _bindings[slot.slotKey] ?? slot.defaultSignalId;
                          _bindings[slot.slotKey] = signalId;
                          if (slot.slotKey == 'value') {
                            _labelKey = null;
                            final oldDef = SignalCatalog.byId(previousId);
                            final def = SignalCatalog.byId(signalId);
                            if (def != null) {
                              _minController.text = def.defaultMin.toString();
                              _maxController.text = def.defaultMax.toString();
                              _precisionController.text = def.defaultPrecision
                                  .toString();
                              if (_matchesOptionalNumber(
                                _redlineController.text,
                                oldDef?.criticalThreshold,
                              )) {
                                _redlineController.text =
                                    def.criticalThreshold?.toString() ?? '';
                              }
                              if (_matchesOptionalNumber(
                                _warningAtController.text,
                                oldDef?.warningThreshold,
                              )) {
                                _warningAtController.text =
                                    def.warningThreshold?.toString() ?? '';
                              }
                              if (_matchesOptionalNumber(
                                _criticalAtController.text,
                                oldDef?.criticalThreshold,
                              )) {
                                _criticalAtController.text =
                                    def.criticalThreshold?.toString() ?? '';
                              }
                            }
                          }
                        });
                      } finally {
                        _suppressPreview = false;
                      }
                      _previewLive();
                    },
                  ),
          ),
      if (caps.supportsCustomText) ...<Widget>[
        TextField(
          controller: _textController,
          decoration: InputDecoration(labelText: l10n.customText),
        ),
        const SizedBox(height: 12),
      ],
      TextField(
        controller: _labelController,
        decoration: InputDecoration(labelText: l10n.customName),
      ),
      if (_type == 'trip_summary' ||
          _type == 'navigation_summary' ||
          _type == 'dtc_summary') ...<Widget>[
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showName,
          title: Text(l10n.showName),
          onChanged: (value) {
            setState(() => _showName = value);
            _previewLive();
          },
        ),
      ],
      if (_type == 'status_badge') ...<Widget>[
        const SizedBox(height: 12),
        TextField(
          controller: _statusNormalController,
          decoration: InputDecoration(labelText: l10n.statusNormalText),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _statusWarningController,
          decoration: InputDecoration(labelText: l10n.statusWarningText),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _statusCriticalController,
          decoration: InputDecoration(labelText: l10n.statusCriticalText),
        ),
        const SizedBox(height: 12),
        _ResponsivePair(
          first: TextField(
            controller: _statusWarningAtController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(labelText: l10n.statusWarningAt),
          ),
          second: TextField(
            controller: _statusCriticalAtController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(labelText: l10n.statusCriticalAt),
          ),
        ),
      ],
      if (caps.supportsUnitOverride) ...<Widget>[
        const SizedBox(height: 12),
        TextField(
          controller: _unitController,
          decoration: InputDecoration(labelText: l10n.customUnit),
        ),
      ],
    ];
  }

  void _updateSlotSetting(String slotKey, String field, Object? value) {
    setState(() {
      final map = _slots.putIfAbsent(slotKey, () => <String, dynamic>{});
      if (value == null || (value is String && value.isEmpty)) {
        map.remove(field);
      } else {
        map[field] = value;
      }
    });
    _previewLive();
  }

  Widget _buildCompositeSlotTile(
    BuildContext context,
    WidgetBindingSlotSpec slot,
  ) {
    final l10n = AppLocalizations.of(context);
    final slotMap = _slots[slot.slotKey] ?? const <String, dynamic>{};
    final currentBinding =
        (slotMap['binding'] as String?) ??
        _bindings[slot.slotKey] ??
        slot.defaultSignalId;
    final expanded = _expandedSlot == slot.slotKey;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _SignalPickerField(
                    label: DashboardWidgetCatalog.slotLabel(l10n, slot.slotKey),
                    value: currentBinding,
                    onChanged: (signalId) {
                      setState(() {
                        _bindings[slot.slotKey] = signalId;
                        _slots.putIfAbsent(
                          slot.slotKey,
                          () => <String, dynamic>{},
                        )['binding'] = signalId;
                      });
                      _previewLive();
                    },
                  ),
                ),
                IconButton(
                  tooltip: l10n.editSlot,
                  onPressed: () => setState(
                    () => _expandedSlot = expanded ? null : slot.slotKey,
                  ),
                  icon: Icon(expanded ? Icons.expand_less : Icons.tune),
                ),
              ],
            ),
            if (expanded) ...<Widget>[
              const SizedBox(height: 10),
              TextFormField(
                key: ValueKey<String>('slot-label-${slot.slotKey}'),
                initialValue: slotMap['label'] as String? ?? '',
                decoration: InputDecoration(labelText: l10n.slotLabel),
                onChanged: (value) =>
                    _updateSlotSetting(slot.slotKey, 'label', value.trim()),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: ValueKey<String>('slot-unit-${slot.slotKey}'),
                initialValue: slotMap['unit'] as String? ?? '',
                decoration: InputDecoration(labelText: l10n.slotUnit),
                onChanged: (value) =>
                    _updateSlotSetting(slot.slotKey, 'unit', value.trim()),
              ),
              const SizedBox(height: 10),
              _ResponsivePair(
                first: TextFormField(
                  key: ValueKey<String>('slot-min-${slot.slotKey}'),
                  initialValue: (slotMap['min'] ?? '').toString(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.slotMin),
                  onChanged: (value) => _updateSlotSetting(
                    slot.slotKey,
                    'min',
                    value.trim().isEmpty
                        ? null
                        : (double.tryParse(value.trim()) ?? double.nan),
                  ),
                ),
                second: TextFormField(
                  key: ValueKey<String>('slot-max-${slot.slotKey}'),
                  initialValue: (slotMap['max'] ?? '').toString(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.slotMax),
                  onChanged: (value) => _updateSlotSetting(
                    slot.slotKey,
                    'max',
                    value.trim().isEmpty
                        ? null
                        : (double.tryParse(value.trim()) ?? double.nan),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilterChip(
                    selected: slotMap['showName'] as bool? ?? true,
                    label: Text(l10n.showSlotName),
                    onSelected: (v) =>
                        _updateSlotSetting(slot.slotKey, 'showName', v),
                  ),
                  FilterChip(
                    selected: slotMap['showValue'] as bool? ?? true,
                    label: Text(l10n.showSlotValue),
                    onSelected: (v) =>
                        _updateSlotSetting(slot.slotKey, 'showValue', v),
                  ),
                  FilterChip(
                    selected: slotMap['showUnit'] as bool? ?? true,
                    label: Text(l10n.showSlotUnit),
                    onSelected: (v) =>
                        _updateSlotSetting(slot.slotKey, 'showUnit', v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ResponsivePair(
                first: TextFormField(
                  key: ValueKey<String>('slot-warning-${slot.slotKey}'),
                  initialValue: (slotMap['warningAt'] ?? '').toString(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.warningThreshold),
                  onChanged: (value) => _updateSlotSetting(
                    slot.slotKey,
                    'warningAt',
                    value.trim().isEmpty
                        ? null
                        : (double.tryParse(value.trim()) ?? double.nan),
                  ),
                ),
                second: TextFormField(
                  key: ValueKey<String>('slot-critical-${slot.slotKey}'),
                  initialValue: (slotMap['criticalAt'] ?? '').toString(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.criticalThreshold),
                  onChanged: (value) => _updateSlotSetting(
                    slot.slotKey,
                    'criticalAt',
                    value.trim().isEmpty
                        ? null
                        : (double.tryParse(value.trim()) ?? double.nan),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.alertEnabled),
                value: slotMap['alertEnabled'] as bool? ?? false,
                onChanged: (v) =>
                    _updateSlotSetting(slot.slotKey, 'alertEnabled', v),
              ),
              if (slotMap['alertEnabled'] as bool? ?? false) ...<Widget>[
                const SizedBox(height: 6),
                _ResponsivePair(
                  first: TextFormField(
                    key: ValueKey<String>('slot-alert-min-${slot.slotKey}'),
                    initialValue: (slotMap['alertMin'] ?? '').toString(),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(labelText: l10n.alertMinimum),
                    onChanged: (value) => _updateSlotSetting(
                      slot.slotKey,
                      'alertMin',
                      value.trim().isEmpty
                          ? null
                          : (double.tryParse(value.trim()) ?? double.nan),
                    ),
                  ),
                  second: TextFormField(
                    key: ValueKey<String>('slot-alert-max-${slot.slotKey}'),
                    initialValue: (slotMap['alertMax'] ?? '').toString(),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(labelText: l10n.alertMaximum),
                    onChanged: (value) => _updateSlotSetting(
                      slot.slotKey,
                      'alertMax',
                      value.trim().isEmpty
                          ? null
                          : (double.tryParse(value.trim()) ?? double.nan),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final hex in DashboardWidgetCatalog.accentSwatches)
                    _ColorSwatchDot(
                      hex: hex,
                      selected:
                          (slotMap['accent'] as String? ?? '')
                              .trim()
                              .toUpperCase() ==
                          hex.toUpperCase(),
                      onTap: () => _updateSlotSetting(
                        slot.slotKey,
                        'accent',
                        (slotMap['accent'] as String? ?? '')
                                    .trim()
                                    .toUpperCase() ==
                                hex.toUpperCase()
                            ? null
                            : hex,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDisplayTab(
    BuildContext context,
    DashboardWidgetSpec spec,
  ) {
    final l10n = AppLocalizations.of(context);
    final caps = spec.capabilities;

    return <Widget>[
      if (caps.supportsDisplayFlags) ...<Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilterChip(
              selected: _showName,
              label: Text(l10n.showName),
              onSelected: (value) {
                setState(() => _showName = value);
                _previewLive();
              },
            ),
            FilterChip(
              selected: _showValue,
              label: Text(l10n.showValue),
              onSelected: (value) {
                setState(() => _showValue = value);
                _previewLive();
              },
            ),
            if (caps.supportsUnitOverride)
              FilterChip(
                selected: _showUnit,
                label: Text(l10n.showUnit),
                onSelected: (value) {
                  setState(() => _showUnit = value);
                  _previewLive();
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      if (caps.supportsNumericRange) ...<Widget>[
        _ResponsiveNumberRow(
          minController: _minController,
          maxController: _maxController,
          precisionController: caps.supportsPrecision
              ? _precisionController
              : null,
        ),
        const SizedBox(height: 12),
      ],
      if (caps.supportsRedline) ...<Widget>[
        TextField(
          controller: _redlineController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(labelText: l10n.redlineThreshold),
        ),
        const SizedBox(height: 12),
      ],
      if (_type == 'numeric_value') ...<Widget>[
        DropdownButtonFormField<String>(
          initialValue: _align,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.widgetAlign),
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem(value: 'left', child: Text(l10n.alignLeft)),
            DropdownMenuItem(value: 'center', child: Text(l10n.alignCenter)),
            DropdownMenuItem(value: 'right', child: Text(l10n.alignRight)),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _align = value);
            _previewLive();
          },
        ),
        const SizedBox(height: 12),
      ],
      if (_type == 'horizontal_bar' ||
          _type == 'vertical_bar' ||
          _type == 'linear_bar') ...<Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showTicks,
          title: Text(l10n.gaugeTicks),
          onChanged: (value) {
            setState(() => _showTicks = value);
            _previewLive();
          },
        ),
        DropdownButtonFormField<String>(
          initialValue: _barOrientation,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.barOrientation),
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem(
              value: 'auto',
              child: Text(l10n.barOrientationAuto),
            ),
            DropdownMenuItem(
              value: 'horizontal',
              child: Text(l10n.barOrientationHorizontal),
            ),
            DropdownMenuItem(
              value: 'vertical',
              child: Text(l10n.barOrientationVertical),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _barOrientation = value);
            _previewLive();
          },
        ),
        const SizedBox(height: 12),
      ],
      if (_type == 'arc_gauge' || _type == 'semi_gauge') ...<Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showTicks,
          title: Text(l10n.gaugeTicks),
          onChanged: (value) {
            setState(() => _showTicks = value);
            _previewLive();
          },
        ),
        DropdownButtonFormField<String>(
          initialValue: _needleStyle,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.needleStyle),
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem(value: 'outer', child: Text(l10n.needleOuter)),
            DropdownMenuItem(value: 'center', child: Text(l10n.needleCenter)),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _needleStyle = value);
            _previewLive();
          },
        ),
        const SizedBox(height: 12),
      ],
      if (caps.supportsAutoScale) ...<Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _autoScale,
          title: Text(l10n.chartAutoScale),
          onChanged: (value) {
            setState(() => _autoScale = value);
            _previewLive();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showChartAxis,
          title: Text(l10n.showChartAxis),
          onChanged: (value) {
            setState(() => _showChartAxis = value);
            _previewLive();
          },
        ),
      ],
      if (caps.supportsAccentColor) ...<Widget>[
        const SizedBox(height: 8),
        Text(l10n.widgetAccent, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: DashboardWidgetCatalog.accentSwatches
              .map(
                (hex) => _ColorSwatchDot(
                  hex: hex,
                  selected:
                      _accentController.text.trim().toUpperCase() ==
                      hex.toUpperCase(),
                  onTap: () => setState(() => _accentController.text = hex),
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _accentController,
          decoration: InputDecoration(
            labelText: l10n.widgetAccent,
            hintText: '#6BD6FF',
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildAlertsTab(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const numberType = TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    );
    return <Widget>[
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _alertEnabled,
        title: Text(l10n.alertEnabled),
        subtitle: Text(l10n.alertDescription),
        onChanged: (value) {
          setState(() => _alertEnabled = value);
          _previewLive();
        },
      ),
      if (_alertEnabled) ...<Widget>[
        const SizedBox(height: 8),
        _ResponsivePair(
          first: TextField(
            controller: _alertMinController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.alertMinimum),
          ),
          second: TextField(
            controller: _alertMaxController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.alertMaximum),
          ),
        ),
      ],
      const SizedBox(height: 16),
      _ResponsivePair(
        first: TextField(
          controller: _warningAtController,
          keyboardType: numberType,
          decoration: InputDecoration(labelText: l10n.warningThreshold),
        ),
        second: TextField(
          controller: _criticalAtController,
          keyboardType: numberType,
          decoration: InputDecoration(labelText: l10n.criticalThreshold),
        ),
      ),
    ];
  }

  List<Widget> _buildLayoutTab(BuildContext context, DashboardItem item) {
    final l10n = AppLocalizations.of(context);
    final metrics = widget.editor.lastMetrics;

    return <Widget>[
      _GridStepperRow(
        label: l10n.positionX,
        value: item.rect.x,
        enabled: !item.locked,
        onDecrement: () => _updateRect(x: item.rect.x - 1),
        onIncrement: () => _updateRect(x: item.rect.x + 1),
      ),
      _GridStepperRow(
        label: l10n.positionY,
        value: item.rect.y,
        enabled: !item.locked,
        onDecrement: () => _updateRect(y: item.rect.y - 1),
        onIncrement: () => _updateRect(y: item.rect.y + 1),
      ),
      _GridStepperRow(
        label: l10n.sizeWidth,
        value: item.rect.w,
        enabled: !item.locked,
        onDecrement: () => _updateRect(w: item.rect.w - 1),
        onIncrement: () => _updateRect(w: item.rect.w + 1),
      ),
      _GridStepperRow(
        label: l10n.sizeHeight,
        value: item.rect.h,
        enabled: !item.locked,
        onDecrement: () => _updateRect(h: item.rect.h - 1),
        onIncrement: () => _updateRect(h: item.rect.h + 1),
      ),
      const SizedBox(height: 12),
      if (metrics != null)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: item.locked
                  ? null
                  : () => widget.editor.dispatch(
                      CenterItemCommand(
                        itemId: item.id,
                        metrics: metrics,
                        horizontal: true,
                      ),
                      recordUndo: !widget.editor.hasActiveInspectorTransaction,
                    ),
              icon: const Icon(Icons.align_horizontal_center, size: 18),
              label: Text(l10n.centerHorizontally),
            ),
            OutlinedButton.icon(
              onPressed: item.locked
                  ? null
                  : () => widget.editor.dispatch(
                      CenterItemCommand(
                        itemId: item.id,
                        metrics: metrics,
                        vertical: true,
                      ),
                      recordUndo: !widget.editor.hasActiveInspectorTransaction,
                    ),
              icon: const Icon(Icons.align_vertical_center, size: 18),
              label: Text(l10n.centerVertically),
            ),
          ],
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          ActionChip(
            avatar: const Icon(Icons.vertical_align_bottom, size: 16),
            label: Text(l10n.sendToBack),
            onPressed: () => widget.editor.dispatch(
              ReorderItemLayerCommand(
                itemId: item.id,
                direction: LayerMoveDirection.toBack,
              ),
              recordUndo: !widget.editor.hasActiveInspectorTransaction,
            ),
          ),
          ActionChip(
            avatar: const Icon(Icons.arrow_downward, size: 16),
            label: Text(l10n.moveBackward),
            onPressed: () => widget.editor.dispatch(
              ReorderItemLayerCommand(
                itemId: item.id,
                direction: LayerMoveDirection.backward,
              ),
              recordUndo: !widget.editor.hasActiveInspectorTransaction,
            ),
          ),
          ActionChip(
            avatar: const Icon(Icons.arrow_upward, size: 16),
            label: Text(l10n.moveForward),
            onPressed: () => widget.editor.dispatch(
              ReorderItemLayerCommand(
                itemId: item.id,
                direction: LayerMoveDirection.forward,
              ),
              recordUndo: !widget.editor.hasActiveInspectorTransaction,
            ),
          ),
          ActionChip(
            avatar: const Icon(Icons.vertical_align_top, size: 16),
            label: Text(l10n.bringToFront),
            onPressed: () => widget.editor.dispatch(
              ReorderItemLayerCommand(
                itemId: item.id,
                direction: LayerMoveDirection.toFront,
              ),
              recordUndo: !widget.editor.hasActiveInspectorTransaction,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _lockAspect,
        title: Text(l10n.keepSquare),
        onChanged: (value) {
          setState(() => _lockAspect = value);
          _previewLive();
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _locked,
        title: Text(l10n.lockPosition),
        onChanged: (value) {
          setState(() => _locked = value);
          widget.editor.dispatch(
            UpdateItemCommand(itemId: item.id, locked: value),
            recordUndo: !widget.editor.hasActiveInspectorTransaction,
          );
        },
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: () {
              widget.editor.dispatch(
                DuplicateItemCommand(item.id, metrics: metrics),
                recordUndo: !widget.editor.hasActiveInspectorTransaction,
              );
              if (widget.isModal) (widget.onCommit ?? widget.onClose)?.call();
            },
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: Text(l10n.duplicateWidget),
          ),
          FilledButton.tonalIcon(
            onPressed: () {
              widget.editor.dispatch(
                RemoveItemCommand(item.id),
                recordUndo: !widget.editor.hasActiveInspectorTransaction,
              );
              if (widget.isModal) (widget.onCommit ?? widget.onClose)?.call();
            },
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(l10n.removeWidget),
          ),
        ],
      ),
    ];
  }
}

class _SignalPickerField extends StatelessWidget {
  const _SignalPickerField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final def = SignalCatalog.byId(value);
    final signalTitle = DashboardWidgetCatalog.signalName(l10n, value);
    final displayText = def != null && def.unit.isNotEmpty
        ? '$signalTitle (${def.unit})'
        : signalTitle;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final selected = await showSingleSignalPickerSheet(
          context: context,
          selectedSignalId: value,
        );
        if (selected != null) onChanged(selected);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.search, size: 18),
        ),
        child: Text(
          displayText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _ResponsiveNumberRow extends StatelessWidget {
  const _ResponsiveNumberRow({
    required this.minController,
    required this.maxController,
    this.precisionController,
  });

  final TextEditingController minController;
  final TextEditingController maxController;
  final TextEditingController? precisionController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const numberType = TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fields = <Widget>[
          TextField(
            controller: minController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetMin),
          ),
          TextField(
            key: const ValueKey<String>('dashboard-item-max-field'),
            controller: maxController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetMax),
          ),
          if (precisionController != null)
            TextField(
              controller: precisionController,
              keyboardType: numberType,
              decoration: InputDecoration(labelText: l10n.widgetPrecision),
            ),
        ];

        if (constraints.maxWidth < 420) {
          return Column(
            children: <Widget>[
              for (var i = 0; i < fields.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 12),
                fields[i],
              ],
            ],
          );
        }

        return Row(
          children: <Widget>[
            for (var i = 0; i < fields.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: fields[i]),
            ],
          ],
        );
      },
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  const _ResponsivePair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            children: <Widget>[first, const SizedBox(height: 12), second],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: first),
            const SizedBox(width: 10),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _GridStepperRow extends StatelessWidget {
  const _GridStepperRow({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final int value;
  final bool enabled;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label)),
          IconButton.outlined(
            tooltip: '$label -1',
            onPressed: enabled ? onDecrement : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          IconButton.outlined(
            tooltip: '$label +1',
            onPressed: enabled ? onIncrement : null,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatchDot extends StatelessWidget {
  const _ColorSwatchDot({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = DashboardWidgetCatalog.parseHexColor(
      hex,
      Theme.of(context).colorScheme.primary,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: hex,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.outline,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(
                      Icons.check,
                      size: 16,
                      color: color.computeLuminance() > 0.5
                          ? Colors.black
                          : Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

const double _invalidNumber = -9.999e99;

double _parseNumber(String value, double fallback) => value.trim().isEmpty
    ? fallback
    : (double.tryParse(value.trim()) ?? double.nan);

double? _parseOptionalFinite(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final parsed = double.tryParse(trimmed);
  if (parsed == null || !parsed.isFinite) return _invalidNumber;
  return parsed;
}

bool _matchesOptionalNumber(String text, double? value) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return true;
  if (value == null) return false;
  final parsed = double.tryParse(trimmed);
  return parsed != null && (parsed - value).abs() < 0.0001;
}
