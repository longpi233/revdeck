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
                  template.id == 'audi_sport'
                      ? l10n.clusterAudiSportDescription
                      : l10n.clusterClassicQuadDescription,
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
    if (templateId == 'audi_sport') {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            Container(width: 5, height: 34, color: color),
            Text('88', style: Theme.of(context).textTheme.titleMedium),
            Container(width: 5, height: 34, color: color),
          ],
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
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
    );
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
  String? _validationError;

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
    super.dispose();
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
                      if (_type == 'composite_gauge') {
                        _template = 'classic_quad';
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (_type == 'composite_gauge') ...<Widget>[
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
                      if (value != null) {
                        setState(() => _template = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  _SignalPicker(
                    label: l10n.engineRpm,
                    value: _rpmBinding,
                    onChanged: (value) => setState(() => _rpmBinding = value),
                  ),
                  const SizedBox(height: 12),
                  _SignalPicker(
                    label: l10n.vehicleSpeed,
                    value: _speedBinding,
                    onChanged: (value) => setState(() => _speedBinding = value),
                  ),
                  const SizedBox(height: 12),
                  _SignalPicker(
                    label: l10n.coolantTemperature,
                    value: _coolantBinding,
                    onChanged: (value) =>
                        setState(() => _coolantBinding = value),
                  ),
                  const SizedBox(height: 12),
                  _SignalPicker(
                    label: l10n.engineLoad,
                    value: _loadBinding,
                    onChanged: (value) => setState(() => _loadBinding = value),
                  ),
                ] else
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
                      onSelected: (value) => setState(() => _showName = value),
                    ),
                    FilterChip(
                      selected: _showValue,
                      label: Text(l10n.showValue),
                      onSelected: (value) => setState(() => _showValue = value),
                    ),
                    FilterChip(
                      selected: _showUnit,
                      label: Text(l10n.showUnit),
                      onSelected: (value) => setState(() => _showUnit = value),
                    ),
                    FilterChip(
                      selected: _locked,
                      label: Text(l10n.lockPosition),
                      onSelected: (value) => setState(() => _locked = value),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _NumberFields(
                  minController: _minController,
                  maxController: _maxController,
                  precisionController: _precisionController,
                ),
                if (_type == 'sparkline')
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _autoScale,
                    title: Text(l10n.chartAutoScale),
                    onChanged: (value) => setState(() => _autoScale = value),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _alertEnabled,
                  title: Text(l10n.alertEnabled),
                  subtitle: Text(l10n.alertDescription),
                  onChanged: (value) => setState(() => _alertEnabled = value),
                ),
                if (_alertEnabled)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fields = <Widget>[
                        TextField(
                          controller: _alertMinController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.alertMinimum,
                          ),
                        ),
                        TextField(
                          controller: _alertMaxController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.alertMaximum,
                          ),
                        ),
                      ];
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
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _accentController,
                  decoration: InputDecoration(labelText: l10n.widgetAccent),
                ),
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
    final settings = <String, dynamic>{
      ...item.settings,
      'label': _labelController.text.trim(),
      'unit': _unitController.text.trim(),
      'min': _parseNumber(_minController.text, 0),
      'max': _parseNumber(_maxController.text, 100),
      'precision': _parseNumber(_precisionController.text, 0),
      'showName': _showName,
      'showValue': _showValue,
      'showUnit': _showUnit,
      'alertEnabled': _alertEnabled,
      'autoScale': _autoScale,
    };
    final alertMin = _alertMinController.text.trim().isEmpty
        ? null
        : _parseNumber(_alertMinController.text, 0);
    final alertMax = _alertMaxController.text.trim().isEmpty
        ? null
        : _parseNumber(_alertMaxController.text, 100);
    if (alertMin == null) {
      settings.remove('alertMin');
    } else {
      settings['alertMin'] = alertMin;
    }
    if (alertMax == null) {
      settings.remove('alertMax');
    } else {
      settings['alertMax'] = alertMax;
    }
    final issues = const DashboardSettingsValidator().validate(settings);
    if (issues.isNotEmpty) {
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        ).invalidDashboardSettings,
      );
      return;
    }
    if (_type == 'composite_gauge') {
      settings['template'] = _template;
    }
    final bindings = _type == 'composite_gauge'
        ? <String, String>{
            'rpm': _rpmBinding,
            'speed': _speedBinding,
            'coolant': _coolantBinding,
            'load': _loadBinding,
            'value': _speedBinding,
          }
        : <String, String>{...item.bindings, 'value': _binding};
    Navigator.of(context).pop(
      DashboardItemEditResult(
        action: DashboardItemEditAction.save,
        item: item.copyWith(
          type: _type,
          bindings: bindings,
          settings: settings,
          style: <String, dynamic>{
            ...item.style,
            'accent': _accentController.text.trim(),
          },
          locked: _locked,
          visible: true,
        ),
      ),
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
