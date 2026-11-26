import 'package:obd_dashboard/domain/dashboard/dashboard_settings_validator.dart';
import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardWidgetCreation {
  const DashboardWidgetCreation({
    required this.type,
    required this.bindings,
    required this.settings,
    required this.rect,
  });

  final String type;
  final Map<String, String> bindings;
  final Map<String, dynamic> settings;
  final DashboardRect rect;
}

enum DashboardItemEditAction {
  save,
  delete,
  duplicate,
  bringToFront,
  sendToBack,
}

class DashboardItemEditResult {
  const DashboardItemEditResult({required this.action, this.item});

  final DashboardItemEditAction action;
  final DashboardItem? item;
}

const _compositePickerSentinel = '__composite_templates__';
const _summarySettingKeys = <String>[
  'showRouteSteps',
  'showNextTurnDistance',
  'showRemainingTime',
  'showRemainingDistance',
  'showDuration',
  'showDistance',
  'showAverageSpeed',
  'showMaximumSpeed',
  'showSampleCount',
];

Future<DashboardWidgetCreation?> showDashboardWidgetPicker(
  BuildContext context,
) async {
  final l10n = AppLocalizations.of(context);
  final selected = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Text(
              l10n.basicWidgets,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ...DashboardWidgetCatalog.basic.map(
            (definition) => ListTile(
              leading: Icon(definition.icon),
              title: Text(
                DashboardWidgetCatalog.widgetName(l10n, definition.type),
              ),
              onTap: () => Navigator.of(context).pop(definition.type),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.dashboard_customize_outlined),
            title: Text(l10n.combinationClusters),
            subtitle: Text(l10n.combinationClustersDescription),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pop(_compositePickerSentinel),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || selected == null) return null;
  if (selected == _compositePickerSentinel) {
    final template = await _showCompositeTemplatePicker(context);
    if (template == null) return null;
    return DashboardWidgetCreation(
      type: 'composite_gauge',
      bindings: DashboardWidgetCatalog.defaultBindings('composite_gauge'),
      settings: DashboardWidgetCatalog.defaultSettings(
        'composite_gauge',
        templateId: template,
      ),
      rect: DashboardWidgetCatalog.defaultRect('composite_gauge'),
    );
  }
  return DashboardWidgetCreation(
    type: selected,
    bindings: DashboardWidgetCatalog.defaultBindings(selected),
    settings: DashboardWidgetCatalog.defaultSettings(selected),
    rect: DashboardWidgetCatalog.defaultRect(selected),
  );
}

Future<String?> _showCompositeTemplatePicker(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Text(
              l10n.chooseClusterStyle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ...DashboardWidgetCatalog.compositeTemplates.map(
            (template) => Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: SizedBox(
                  width: 72,
                  height: 48,
                  child: _ClusterPreview(templateId: template.id),
                ),
                title: Text(
                  DashboardWidgetCatalog.templateName(l10n, template.id),
                ),
                subtitle: Text(
                  DashboardWidgetCatalog.templateDescription(
                    l10n,
                    template.id,
                  ),
                ),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => Navigator.of(context).pop(template.id),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClusterPreview extends StatelessWidget {
  const _ClusterPreview({required this.templateId});

  final String templateId;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final background = Theme.of(context).colorScheme.surfaceContainerHighest;
    final decoration = BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(10),
    );
    return switch (templateId) {
      'audi_sport' => DecoratedBox(
        decoration: decoration,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            Container(width: 5, height: 34, color: color),
            Text('88', style: Theme.of(context).textTheme.titleMedium),
            Container(width: 5, height: 34, color: color),
          ],
        ),
      ),
      'twin_dial' => DecoratedBox(
        decoration: decoration,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            Icon(Icons.circle_outlined, color: color, size: 30),
            Icon(Icons.circle_outlined, color: color, size: 30),
          ],
        ),
      ),
      'digital_dash' => DecoratedBox(
        decoration: decoration,
        child: Row(
          children: <Widget>[
            const SizedBox(width: 6),
            Container(width: 5, height: 34, color: color),
            Expanded(
              child: Center(
                child: Text(
                  '88',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            Container(width: 5, height: 34, color: color),
            const SizedBox(width: 6),
          ],
        ),
      ),
      _ => DecoratedBox(
        decoration: decoration,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 5,
              top: 8,
              child: Icon(Icons.circle_outlined, color: color),
            ),
            Positioned(
              right: 5,
              top: 8,
              child: Icon(Icons.circle_outlined, color: color),
            ),
            const Center(child: Text('88')),
          ],
        ),
      ),
    };
  }
}

Future<DashboardItemEditResult?> showDashboardItemEditor(
  BuildContext context,
  DashboardItem item,
) {
  return showModalBottomSheet<DashboardItemEditResult>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _DashboardItemEditorSheet(item: item),
  );
}

class _DashboardItemEditorSheet extends StatefulWidget {
  const _DashboardItemEditorSheet({required this.item});

  final DashboardItem item;

  @override
  State<_DashboardItemEditorSheet> createState() =>
      _DashboardItemEditorSheetState();
}

class _DashboardItemEditorSheetState extends State<_DashboardItemEditorSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _unitController;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late final TextEditingController _precisionController;
  late final TextEditingController _alertMinController;
  late final TextEditingController _alertMaxController;
  late final TextEditingController _accentController;
  late final TextEditingController _statusNormalController;
  late final TextEditingController _statusWarningController;
  late final TextEditingController _statusCriticalController;
  late final TextEditingController _statusWarningAtController;
  late final TextEditingController _statusCriticalAtController;
  late final TextEditingController _valueColorController;
  late final TextEditingController _labelColorController;
  late final TextEditingController _backgroundColorController;
  late final TextEditingController _borderColorController;
  late final TextEditingController _warningColorController;

  late String _type;
  late String _binding;
  late String _rpmBinding;
  late String _speedBinding;
  late String _coolantBinding;
  late String _loadBinding;
  late String _template;
  late bool _showName;
  late bool _showValue;
  late bool _showUnit;
  late bool _alertEnabled;
  late bool _autoScale;
  late bool _locked;
  late bool _lockAspect;
  late bool _showTicks;
  late bool _outerNeedle;
  late bool _showChartAxis;
  late String _align;
  late Map<String, Map<String, dynamic>> _slotSettings;
  late Map<String, bool> _summarySettings;
  String? _validationError;

  Map<String, Map<String, dynamic>> _readSlotSettings(Object? raw) {
    if (raw is! Map) return <String, Map<String, dynamic>>{};
    return raw.map(
      (key, value) => MapEntry(
        key.toString(),
        value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{},
      ),
    );
  }

  List<String> get _slotKeys =>
      DashboardWidgetCatalog.templateSlots(_template);

  Map<String, dynamic> _slotDefaults(String slot) {
    return switch (slot) {
      'rpm' => <String, dynamic>{
        'binding': 'engine_rpm',
        'min': 0,
        'max': 8000,
        'showName': true,
        'showValue': true,
        'showUnit': true,
        'label': '',
        'unit': 'rpm',
      },
      'speed' => <String, dynamic>{
        'binding': 'vehicle_speed',
        'min': 0,
        'max': 240,
        'showName': true,
        'showValue': true,
        'showUnit': true,
        'label': '',
        'unit': 'km/h',
      },
      'coolant' => <String, dynamic>{
        'binding': 'coolant_temperature',
        'min': 40,
        'max': 130,
        'showName': true,
        'showValue': true,
        'showUnit': true,
        'label': '',
        'unit': '°C',
      },
      'load' => <String, dynamic>{
        'binding': 'engine_load',
        'min': 0,
        'max': 100,
        'showName': true,
        'showValue': true,
        'showUnit': true,
        'label': '',
        'unit': '%',
      },
      _ => <String, dynamic>{
        'binding': 'battery_voltage',
        'min': 0,
        'max': 16,
        'showName': false,
        'showValue': true,
        'showUnit': true,
        'label': '',
        'unit': 'V',
      },
    };
  }

  String? _expandedSlot;

  void _toggleSlot(String slot) {
    setState(() => _expandedSlot = _expandedSlot == slot ? null : slot);
  }

  bool get _isNavigation => _type == 'navigation_summary';
  bool get _isTrip => _type == 'trip_summary';
  bool get _isText => _type == 'text_label';
  bool get _isComposite => _type == 'composite_gauge';
  bool get _hasNumericRange =>
      !_isNavigation &&
      !_isTrip &&
      !_isText &&
      !_isComposite &&
      _type != 'status_badge';
  bool get _hasBinding => !_isNavigation && !_isTrip && !_isText;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _labelController = TextEditingController(
      text: item.settings['label'] as String? ?? '',
    );
    _unitController = TextEditingController(
      text: item.settings['unit'] as String? ?? '',
    );
    _minController = TextEditingController(
      text: (item.settings['min'] ?? '').toString(),
    );
    _maxController = TextEditingController(
      text: (item.settings['max'] ?? '').toString(),
    );
    _precisionController = TextEditingController(
      text: (item.settings['precision'] ?? 0).toString(),
    );
    _alertMinController = TextEditingController(
      text: (item.settings['alertMin'] ?? '').toString(),
    );
    _alertMaxController = TextEditingController(
      text: (item.settings['alertMax'] ?? '').toString(),
    );
    _accentController = TextEditingController(
      text: item.style['accent'] as String? ?? '',
    );
    _statusNormalController = TextEditingController(
      text: item.settings['statusNormalText'] as String? ?? 'OK',
    );
    _statusWarningController = TextEditingController(
      text: item.settings['statusWarningText'] as String? ?? 'Warning',
    );
    _statusCriticalController = TextEditingController(
      text: item.settings['statusCriticalText'] as String? ?? 'Critical',
    );
    _statusWarningAtController = TextEditingController(
      text: (item.settings['statusWarningAt'] ?? '').toString(),
    );
    _statusCriticalAtController = TextEditingController(
      text: (item.settings['statusCriticalAt'] ?? '').toString(),
    );
    _valueColorController = TextEditingController(
      text: item.style['value'] as String? ?? '',
    );
    _labelColorController = TextEditingController(
      text: item.style['label'] as String? ?? '',
    );
    _backgroundColorController = TextEditingController(
      text: item.style['background'] as String? ?? '',
    );
    _borderColorController = TextEditingController(
      text: item.style['border'] as String? ?? '',
    );
    _warningColorController = TextEditingController(
      text: item.style['alarm'] as String? ?? '',
    );

    _type = item.type;
    _binding = item.bindings['value'] ?? 'engine_rpm';
    _rpmBinding = item.bindings['rpm'] ?? 'engine_rpm';
    _speedBinding = item.bindings['speed'] ?? 'vehicle_speed';
    _coolantBinding = item.bindings['coolant'] ?? 'coolant_temperature';
    _loadBinding = item.bindings['load'] ?? 'engine_load';
    _template = item.settings['template'] as String? ?? 'classic_quad';
    _showName = item.settings['showName'] as bool? ?? true;
    _showValue = item.settings['showValue'] as bool? ?? true;
    _showUnit = item.settings['showUnit'] as bool? ?? true;
    _alertEnabled = item.settings['alertEnabled'] as bool? ?? false;
    _autoScale = item.settings['autoScale'] as bool? ?? true;
    _locked = item.locked;
    _lockAspect = item.settings['lockAspect'] as bool? ?? false;
    _showTicks = item.settings['showTicks'] as bool? ?? true;
    _outerNeedle = item.settings['needleStyle'] != 'center';
    _showChartAxis = item.settings['showChartAxis'] as bool? ?? true;
    _align = item.settings['align'] as String? ?? 'left';
    _slotSettings = _readSlotSettings(item.settings['slots']);
    _summarySettings = <String, bool>{};
    for (final key in _summarySettingKeys) {
      _summarySettings[key] = item.settings[key] is bool
          ? item.settings[key] as bool
          : true;
    }
    for (final slot in _slotKeys) {
      final legacyBinding = switch (slot) {
        'rpm' => _rpmBinding,
        'speed' => _speedBinding,
        'coolant' => _coolantBinding,
        'load' => _loadBinding,
        _ => 'battery_voltage',
      };
      _slotSettings[slot] = <String, dynamic>{
        ..._slotDefaults(slot),
        ...?_slotSettings[slot],
        'binding': _slotSettings[slot]?['binding'] as String? ?? legacyBinding,
      };
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _unitController.dispose();
    _minController.dispose();
    _maxController.dispose();
    _precisionController.dispose();
    _alertMinController.dispose();
    _alertMaxController.dispose();
    _accentController.dispose();
    _statusNormalController.dispose();
    _statusWarningController.dispose();
    _statusCriticalController.dispose();
    _statusWarningAtController.dispose();
    _statusCriticalAtController.dispose();
    _valueColorController.dispose();
    _labelColorController.dispose();
    _backgroundColorController.dispose();
    _borderColorController.dispose();
    _warningColorController.dispose();
    super.dispose();
  }

  String _slotDisplayName(AppLocalizations l10n, String slot) {
    return switch (slot) {
      'rpm' => l10n.engineRpm,
      'speed' => l10n.vehicleSpeed,
      'coolant' => l10n.coolantTemperature,
      'load' => l10n.engineLoad,
      _ => l10n.widgetNumericValue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final knownTypes = <String>[
      ...DashboardWidgetCatalog.basic.map((definition) => definition.type),
      'composite_gauge',
    ];
    if (!knownTypes.contains(_type)) knownTypes.add(_type);

    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.editWidget,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: l10n.sendToBack,
                          onPressed: () => Navigator.of(context).pop(
                            const DashboardItemEditResult(
                              action: DashboardItemEditAction.sendToBack,
                            ),
                          ),
                          icon: const Icon(Icons.vertical_align_bottom),
                        ),
                        IconButton(
                          tooltip: l10n.bringToFront,
                          onPressed: () => Navigator.of(context).pop(
                            const DashboardItemEditResult(
                              action: DashboardItemEditAction.bringToFront,
                            ),
                          ),
                          icon: const Icon(Icons.vertical_align_top),
                        ),
                        IconButton(
                          tooltip: l10n.duplicateWidget,
                          onPressed: () => Navigator.of(context).pop(
                            const DashboardItemEditResult(
                              action: DashboardItemEditAction.duplicate,
                            ),
                          ),
                          icon: const Icon(Icons.copy_outlined),
                        ),
                        IconButton(
                          tooltip: l10n.removeWidget,
                          onPressed: () => Navigator.of(context).pop(
                            const DashboardItemEditResult(
                              action: DashboardItemEditAction.delete,
                            ),
                          ),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              key: const ValueKey<String>('dashboard-item-editor-form'),
              padding: const EdgeInsets.all(20),
              children: <Widget>[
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
                      _expandedSlot = null;
                      if (_type == 'composite_gauge') {
                        _template = 'classic_quad';
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (_isComposite) ...<Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _template,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.clusterTemplate,
                    ),
                    items: DashboardWidgetCatalog.compositeTemplates
                        .map(
                          (definition) => DropdownMenuItem<String>(
                            value: definition.id,
                            child: Text(
                              DashboardWidgetCatalog.templateName(
                                l10n,
                                definition.id,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _template = value;
                        _expandedSlot = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.slotSettings,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  ..._slotKeys.map((slot) {
                    final expanded = _expandedSlot == slot;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: <Widget>[
                          ListTile(
                            dense: true,
                            title: Text(_slotDisplayName(l10n, slot)),
                            subtitle: Text(
                              DashboardWidgetCatalog.signalName(
                                l10n,
                                (_slotSettings[slot]?['binding'] as String?) ??
                                    (_slotDefaults(slot)['binding'] as String),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            // Inline expansion instead of a nested modal
                            // dialog: the dialog opened invisibly on some
                            // devices (barrier only, no content), and inline
                            // fields also keep edits immediately visible.
                            trailing: Icon(
                              expanded ? Icons.expand_less : Icons.tune,
                            ),
                            onTap: () => _toggleSlot(slot),
                          ),
                          if (expanded)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: _CompositeSlotFields(
                                key: ValueKey<String>('slot-fields-$slot'),
                                slot: slot,
                                initial: <String, dynamic>{
                                  ..._slotDefaults(slot),
                                  ...?_slotSettings[slot],
                                },
                                onChanged: (result) => setState(
                                  () => _slotSettings[slot] = result,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                  FilterChip(
                    selected: _locked,
                    label: Text(l10n.lockPosition),
                    onSelected: (value) => setState(() => _locked = value),
                  ),
                ] else if (_isNavigation) ...<Widget>[
                  TextField(
                    controller: _labelController,
                    decoration: InputDecoration(labelText: l10n.customName),
                  ),
                  const SizedBox(height: 8),
                  _SummaryFeatureToggles(
                    showTitle: _showName,
                    onShowTitleChanged: (value) =>
                        setState(() => _showName = value),
                    values: _summarySettings,
                    options: <String, String>{
                      'showRouteSteps': l10n.nextTurn,
                      'showNextTurnDistance': l10n.turnDistance,
                      'showRemainingTime': l10n.timeRemaining,
                      'showRemainingDistance': l10n.distanceRemaining,
                    },
                    onChanged: (key, value) =>
                        setState(() => _summarySettings[key] = value),
                  ),
                ] else if (_isTrip) ...<Widget>[
                  TextField(
                    controller: _labelController,
                    decoration: InputDecoration(labelText: l10n.customName),
                  ),
                  const SizedBox(height: 8),
                  _SummaryFeatureToggles(
                    showTitle: _showName,
                    onShowTitleChanged: (value) =>
                        setState(() => _showName = value),
                    values: _summarySettings,
                    options: <String, String>{
                      'showDuration': l10n.tripDuration,
                      'showDistance': l10n.tripDistance,
                      'showAverageSpeed': l10n.averageSpeed,
                      'showMaximumSpeed': l10n.maximumSpeed,
                      'showSampleCount': l10n.sampleCount,
                    },
                    onChanged: (key, value) =>
                        setState(() => _summarySettings[key] = value),
                  ),
                ] else ...<Widget>[
                  if (_hasBinding)
                    _SignalPicker(
                      label: l10n.binding,
                      value: _binding,
                      onChanged: (value) => setState(() => _binding = value),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _labelController,
                    decoration: InputDecoration(labelText: l10n.customName),
                  ),
                  const SizedBox(height: 12),
                  if (!_isText)
                    TextField(
                      controller: _unitController,
                      decoration: InputDecoration(labelText: l10n.customUnit),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilterChip(
                        selected: _showName,
                        label: Text(l10n.showName),
                        onSelected: (value) =>
                            setState(() => _showName = value),
                      ),
                      FilterChip(
                        selected: _showValue,
                        label: Text(l10n.showValue),
                        onSelected: (value) =>
                            setState(() => _showValue = value),
                      ),
                      FilterChip(
                        selected: _showUnit,
                        label: Text(l10n.showUnit),
                        onSelected: (value) =>
                            setState(() => _showUnit = value),
                      ),
                      FilterChip(
                        selected: _locked,
                        label: Text(l10n.lockPosition),
                        onSelected: (value) => setState(() => _locked = value),
                      ),
                      FilterChip(
                        selected: _lockAspect,
                        label: Text(l10n.keepSquare),
                        onSelected: (value) =>
                            setState(() => _lockAspect = value),
                      ),
                    ],
                  ),
                  if (_hasNumericRange) ...<Widget>[
                    const SizedBox(height: 12),
                    _NumberFields(
                      minController: _minController,
                      maxController: _maxController,
                      precisionController: _precisionController,
                    ),
                  ],
                  if (_type == 'numeric_value') ...<Widget>[
                    DropdownButtonFormField<String>(
                      initialValue: _align,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.widgetAlign,
                      ),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'left', child: Text(l10n.alignLeft)),
                        DropdownMenuItem(
                          value: 'center',
                          child: Text(l10n.alignCenter),
                        ),
                        DropdownMenuItem(value: 'right', child: Text(l10n.alignRight)),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _align = value);
                      },
                    ),
                  ],
                  if (_type == 'arc_gauge' ||
                      _type == 'semi_gauge') ...<Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _showTicks,
                      title: Text(l10n.gaugeTicks),
                      onChanged: (value) => setState(() => _showTicks = value),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _outerNeedle ? 'outer' : 'center',
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.needleStyle),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                          value: 'outer',
                          child: Text(l10n.needleOuter),
                        ),
                        DropdownMenuItem(
                          value: 'center',
                          child: Text(l10n.needleCenter),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _outerNeedle = value != 'center'),
                    ),
                  ],
                  if (_type == 'sparkline') ...<Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _autoScale,
                      title: Text(l10n.chartAutoScale),
                      onChanged: (value) => setState(() => _autoScale = value),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _showChartAxis,
                      title: Text(l10n.showChartAxis),
                      onChanged: (value) =>
                          setState(() => _showChartAxis = value),
                    ),
                  ],
                  if (_type == 'status_badge') ...<Widget>[
                    TextField(
                      controller: _statusNormalController,
                      decoration: InputDecoration(
                        labelText: l10n.statusNormalText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _statusWarningController,
                      decoration: InputDecoration(
                        labelText: l10n.statusWarningText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _statusCriticalController,
                      decoration: InputDecoration(
                        labelText: l10n.statusCriticalText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ThresholdFields(
                      warningController: _statusWarningAtController,
                      criticalController: _statusCriticalAtController,
                    ),
                  ],
                  if (!_isText) ...<Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _alertEnabled,
                      title: Text(l10n.alertEnabled),
                      subtitle: Text(l10n.alertDescription),
                      onChanged: (value) =>
                          setState(() => _alertEnabled = value),
                    ),
                    if (_alertEnabled && _hasNumericRange)
                      _AlertFields(
                        minController: _alertMinController,
                        maxController: _alertMaxController,
                      ),
                  ],
                  const SizedBox(height: 12),
                  _ColorFields(
                    accentController: _accentController,
                    valueController: _valueColorController,
                    labelController: _labelColorController,
                    backgroundController: _backgroundColorController,
                    borderController: _borderColorController,
                    warningController: _warningColorController,
                  ),
                ],
              ],
            ),
          ),
          if (_validationError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                _validationError!,
                key: const ValueKey('dashboard-settings-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: Text(l10n.saveDashboard),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _save() {
    final item = widget.item;
    final settings = <String, dynamic>{...item.settings};
    final style = <String, dynamic>{...item.style};

    if (!_isNavigation && !_isTrip && !_isComposite) {
      settings
        ..['label'] = _labelController.text.trim()
        ..['showName'] = _showName
        ..['showValue'] = _showValue
        ..['showUnit'] = _showUnit
        ..['lockAspect'] = _lockAspect;
      if (!_isText) settings['unit'] = _unitController.text.trim();
    }
    if (_isNavigation || _isTrip) {
      // The summaries expose a custom name and a show-title toggle too;
      // previously these edits were rendered but silently dropped on save.
      settings
        ..['label'] = _labelController.text.trim()
        ..['showName'] = _showName;
    }
    if (_hasNumericRange) {
      settings
        ..['min'] = _parseNumber(_minController.text, 0)
        ..['max'] = _parseNumber(_maxController.text, 100)
        ..['precision'] = _parseNumber(_precisionController.text, 0);
    }
    if (_type == 'numeric_value') {
      settings['align'] = _align;
    }
    if (_type == 'sparkline') {
      settings
        ..['autoScale'] = _autoScale
        ..['showChartAxis'] = _showChartAxis;
    }
    if (_type == 'arc_gauge' || _type == 'semi_gauge') {
      settings
        ..['showTicks'] = _showTicks
        ..['needleStyle'] = _outerNeedle ? 'outer' : 'center';
    }
    if (_type == 'status_badge') {
      settings
        ..['statusNormalText'] = _statusNormalController.text.trim()
        ..['statusWarningText'] = _statusWarningController.text.trim()
        ..['statusCriticalText'] = _statusCriticalController.text.trim()
        ..['statusWarningAt'] = _parseNumber(
          _statusWarningAtController.text,
          80,
        )
        ..['statusCriticalAt'] = _parseNumber(
          _statusCriticalAtController.text,
          95,
        );
    }
    for (final entry in _summarySettings.entries) {
      if (_isNavigation || _isTrip) settings[entry.key] = entry.value;
    }
    if (_isComposite) {
      settings
        ..['template'] = _template
        ..['slots'] = _slotSettings.map(
          (key, value) => MapEntry(key, <String, dynamic>{...value}),
        );
    }

    final alertMin = _alertMinController.text.trim().isEmpty
        ? null
        : _parseNumber(_alertMinController.text, 0);
    final alertMax = _alertMaxController.text.trim().isEmpty
        ? null
        : _parseNumber(_alertMaxController.text, 100);
    if (_hasNumericRange && alertMin != null) {
      settings['alertMin'] = alertMin;
    } else {
      settings.remove('alertMin');
    }
    if (_hasNumericRange && alertMax != null) {
      settings['alertMax'] = alertMax;
    } else {
      settings.remove('alertMax');
    }
    settings['alertEnabled'] = _alertEnabled && _hasNumericRange;

    final issues = const DashboardSettingsValidator().validate(settings);
    if (issues.isNotEmpty) {
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        ).invalidDashboardSettings,
      );
      return;
    }

    void setStyle(String key, TextEditingController controller) {
      final value = controller.text.trim();
      if (value.isEmpty) {
        style.remove(key);
      } else {
        style[key] = value;
      }
    }

    setStyle('accent', _accentController);
    setStyle('value', _valueColorController);
    setStyle('label', _labelColorController);
    setStyle('background', _backgroundColorController);
    setStyle('border', _borderColorController);
    setStyle('alarm', _warningColorController);

    final bindings = <String, String>{...item.bindings};
    if (_isComposite) {
      for (final entry in _slotSettings.entries) {
        final binding = entry.value['binding'];
        if (binding is String && binding.isNotEmpty) {
          bindings[entry.key] = binding;
        }
      }
      bindings['value'] = bindings['speed'] ?? _speedBinding;
    } else if (_hasBinding) {
      bindings['value'] = _binding;
    }
    Navigator.of(context).pop(
      DashboardItemEditResult(
        action: DashboardItemEditAction.save,
        item: item.copyWith(
          type: _type,
          bindings: bindings,
          settings: settings,
          style: style,
          locked: _locked,
          visible: true,
        ),
      ),
    );
  }
}

class _SummaryFeatureToggles extends StatelessWidget {
  const _SummaryFeatureToggles({
    required this.showTitle,
    required this.onShowTitleChanged,
    required this.values,
    required this.options,
    required this.onChanged,
  });

  final bool showTitle;
  final ValueChanged<bool> onShowTitleChanged;
  final Map<String, bool> values;
  final Map<String, String> options;
  final void Function(String key, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: showTitle,
          title: Text(l10n.showName),
          onChanged: onShowTitleChanged,
        ),
        ...options.entries.map(
          (entry) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: values[entry.key] ?? true,
            title: Text(entry.value),
            onChanged: (value) => onChanged(entry.key, value),
          ),
        ),
      ],
    );
  }
}

class _PairNumberFields extends StatelessWidget {
  const _PairNumberFields({
    required this.firstController,
    required this.secondController,
    required this.firstLabel,
    required this.secondLabel,
    this.onFirstChanged,
    this.onSecondChanged,
  });

  final TextEditingController firstController;
  final TextEditingController secondController;
  final String firstLabel;
  final String secondLabel;
  final ValueChanged<String>? onFirstChanged;
  final ValueChanged<String>? onSecondChanged;

  @override
  Widget build(BuildContext context) {
    const numberType = TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    );
    final fields = <Widget>[
      TextField(
        controller: firstController,
        keyboardType: numberType,
        onChanged: onFirstChanged,
        decoration: InputDecoration(labelText: firstLabel),
      ),
      TextField(
        controller: secondController,
        keyboardType: numberType,
        onChanged: onSecondChanged,
        decoration: InputDecoration(labelText: secondLabel),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            children: <Widget>[
              fields[0],
              const SizedBox(height: 12),
              fields[1],
            ],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: fields[0]),
            const SizedBox(width: 12),
            Expanded(child: fields[1]),
          ],
        );
      },
    );
  }
}

class _AlertFields extends StatelessWidget {
  const _AlertFields({
    required this.minController,
    required this.maxController,
  });

  final TextEditingController minController;
  final TextEditingController maxController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _PairNumberFields(
      firstController: minController,
      secondController: maxController,
      firstLabel: l10n.alertMinimum,
      secondLabel: l10n.alertMaximum,
    );
  }
}

class _ThresholdFields extends StatelessWidget {
  const _ThresholdFields({
    required this.warningController,
    required this.criticalController,
  });

  final TextEditingController warningController;
  final TextEditingController criticalController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _PairNumberFields(
      firstController: warningController,
      secondController: criticalController,
      firstLabel: l10n.statusWarningAt,
      secondLabel: l10n.statusCriticalAt,
    );
  }
}

class _ColorFields extends StatelessWidget {
  const _ColorFields({
    required this.accentController,
    required this.valueController,
    required this.labelController,
    required this.backgroundController,
    required this.borderController,
    required this.warningController,
  });

  final TextEditingController accentController;
  final TextEditingController valueController;
  final TextEditingController labelController;
  final TextEditingController backgroundController;
  final TextEditingController borderController;
  final TextEditingController warningController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fields = <Widget>[
      TextField(
        controller: accentController,
        decoration: InputDecoration(labelText: l10n.widgetAccent),
      ),
      TextField(
        controller: valueController,
        decoration: InputDecoration(labelText: l10n.valueColor),
      ),
      TextField(
        controller: labelController,
        decoration: InputDecoration(labelText: l10n.labelColor),
      ),
      TextField(
        controller: backgroundController,
        decoration: InputDecoration(labelText: l10n.backgroundColor),
      ),
      TextField(
        controller: borderController,
        decoration: InputDecoration(labelText: l10n.borderColor),
      ),
      TextField(
        controller: warningController,
        decoration: InputDecoration(labelText: l10n.warningColor),
      ),
    ];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l10n.widgetAccent),
      children: <Widget>[
        ...fields.map(
          (field) =>
              Padding(padding: const EdgeInsets.only(bottom: 8), child: field),
        ),
      ],
    );
  }
}

/// Inline per-slot editor shown inside the item sheet when a cluster slot is
/// expanded. Edits are emitted immediately so they survive sheet rebuilds and
/// never depend on a nested modal route.
class _CompositeSlotFields extends StatefulWidget {
  const _CompositeSlotFields({
    required this.slot,
    required this.initial,
    required this.onChanged,
    super.key,
  });

  final String slot;
  final Map<String, dynamic> initial;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<_CompositeSlotFields> createState() => _CompositeSlotFieldsState();
}

class _CompositeSlotFieldsState extends State<_CompositeSlotFields> {
  late final TextEditingController _labelController;
  late final TextEditingController _unitController;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late String _binding;
  late bool _showName;
  late bool _showValue;
  late bool _showUnit;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _binding = initial['binding'] as String? ?? 'engine_rpm';
    _labelController = TextEditingController(
      text: initial['label'] as String? ?? '',
    );
    _unitController = TextEditingController(
      text: initial['unit'] as String? ?? '',
    );
    _minController = TextEditingController(text: '${initial['min'] ?? 0}');
    _maxController = TextEditingController(text: '${initial['max'] ?? 100}');
    _showName = initial['showName'] as bool? ?? true;
    _showValue = initial['showValue'] as bool? ?? true;
    _showUnit = initial['showUnit'] as bool? ?? true;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _unitController.dispose();
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  String _title(AppLocalizations l10n) {
    return switch (widget.slot) {
      'rpm' => l10n.engineRpm,
      'speed' => l10n.vehicleSpeed,
      'coolant' => l10n.coolantTemperature,
      'load' => l10n.engineLoad,
      _ => l10n.widgetNumericValue,
    };
  }

  void _emit() {
    widget.onChanged(<String, dynamic>{
      'binding': _binding,
      'label': _labelController.text.trim(),
      'unit': _unitController.text.trim(),
      'min': _parseNumber(_minController.text, 0),
      'max': _parseNumber(_maxController.text, 100),
      'showName': _showName,
      'showValue': _showValue,
      'showUnit': _showUnit,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '${l10n.editSlot}: ${_title(l10n)}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 12),
        _SignalPicker(
          label: l10n.binding,
          value: _binding,
          onChanged: (value) {
            setState(() => _binding = value);
            _emit();
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _labelController,
          decoration: InputDecoration(labelText: l10n.slotLabel),
          onChanged: (_) => _emit(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _unitController,
          decoration: InputDecoration(labelText: l10n.slotUnit),
          onChanged: (_) => _emit(),
        ),
        const SizedBox(height: 12),
        _PairNumberFields(
          firstController: _minController,
          secondController: _maxController,
          firstLabel: l10n.slotMin,
          secondLabel: l10n.slotMax,
          onFirstChanged: (_) => _emit(),
          onSecondChanged: (_) => _emit(),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showName,
          title: Text(l10n.showSlotName),
          onChanged: (value) {
            setState(() => _showName = value);
            _emit();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: _showValue,
          title: Text(l10n.showSlotValue),
          onChanged: (value) {
            setState(() => _showValue = value);
            _emit();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: _showUnit,
          title: Text(l10n.showSlotUnit),
          onChanged: (value) {
            setState(() => _showUnit = value);
            _emit();
          },
        ),
      ],
    );
  }
}

class _SignalPicker extends StatelessWidget {
  const _SignalPicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  static const signals = <String>[
    'engine_rpm',
    'vehicle_speed',
    'coolant_temperature',
    'engine_load',
    'intake_air_temperature',
    'battery_voltage',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      initialValue: signals.contains(value) ? value : signals.first,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: signals
          .map(
            (signal) => DropdownMenuItem<String>(
              value: signal,
              child: Text(
                DashboardWidgetCatalog.signalName(l10n, signal),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(growable: false),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _NumberFields extends StatelessWidget {
  const _NumberFields({
    required this.minController,
    required this.maxController,
    required this.precisionController,
  });

  final TextEditingController minController;
  final TextEditingController maxController;
  final TextEditingController precisionController;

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
          TextField(
            controller: precisionController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetPrecision),
          ),
        ];

        // Three decorated text fields do not have enough horizontal room on
        // narrow phones. Stack them before Flutter has to negotiate an
        // intrinsic width, so editing a value such as 10000 cannot produce a
        // RenderFlex overflow.
        if (constraints.maxWidth < 420) {
          return Column(
            children: <Widget>[
              fields[0],
              const SizedBox(height: 12),
              fields[1],
              const SizedBox(height: 12),
              fields[2],
            ],
          );
        }

        return Row(
          children: <Widget>[
            Expanded(child: fields[0]),
            const SizedBox(width: 12),
            Expanded(child: fields[1]),
            const SizedBox(width: 12),
            Expanded(child: fields[2]),
          ],
        );
      },
    );
  }
}

double _parseNumber(String value, double fallback) => value.trim().isEmpty
    ? fallback
    : (double.tryParse(value.trim()) ?? double.nan);
