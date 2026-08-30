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
) async {
  final l10n = AppLocalizations.of(context);
  final labelController = TextEditingController(
    text: item.settings['label'] as String? ?? '',
  );
  final unitController = TextEditingController(
    text: item.settings['unit'] as String? ?? '',
  );
  final minController = TextEditingController(
    text: (item.settings['min'] ?? '').toString(),
  );
  final maxController = TextEditingController(
    text: (item.settings['max'] ?? '').toString(),
  );
  final precisionController = TextEditingController(
    text: (item.settings['precision'] ?? 0).toString(),
  );
  final alertMinController = TextEditingController(
    text: (item.settings['alertMin'] ?? '').toString(),
  );
  final alertMaxController = TextEditingController(
    text: (item.settings['alertMax'] ?? '').toString(),
  );
  final accentController = TextEditingController(
    text: item.style['accent'] as String? ?? '',
  );
  var type = item.type;
  var binding = item.bindings['value'] ?? 'engine_rpm';
  var rpmBinding = item.bindings['rpm'] ?? 'engine_rpm';
  var speedBinding = item.bindings['speed'] ?? 'vehicle_speed';
  var coolantBinding = item.bindings['coolant'] ?? 'coolant_temperature';
  var loadBinding = item.bindings['load'] ?? 'engine_load';
  var template = item.settings['template'] as String? ?? 'classic_quad';
  var showName = item.settings['showName'] as bool? ?? true;
  var showValue = item.settings['showValue'] as bool? ?? true;
  var showUnit = item.settings['showUnit'] as bool? ?? true;
  var alertEnabled = item.settings['alertEnabled'] as bool? ?? false;
  var autoScale = item.settings['autoScale'] as bool? ?? true;
  var locked = item.locked;

  try {
    return await showModalBottomSheet<DashboardItemEditResult>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final knownTypes = <String>[
            ...DashboardWidgetCatalog.basic.map(
              (definition) => definition.type,
            ),
            'composite_gauge',
          ];
          if (!knownTypes.contains(type)) knownTypes.add(type);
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
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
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
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        initialValue: type,
                        decoration: InputDecoration(labelText: l10n.widgetType),
                        items: knownTypes
                            .map(
                              (candidate) => DropdownMenuItem<String>(
                                value: candidate,
                                child: Text(
                                  DashboardWidgetCatalog.widgetName(
                                    l10n,
                                    candidate,
                                  ),
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value == null) return;
                          setSheetState(() {
                            type = value;
                            if (type == 'composite_gauge') {
                              template = 'classic_quad';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (type == 'composite_gauge') ...<Widget>[
                        DropdownButtonFormField<String>(
                          initialValue: template,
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
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (value) {
                            if (value != null) {
                              setSheetState(() => template = value);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        _SignalPicker(
                          label: l10n.engineRpm,
                          value: rpmBinding,
                          onChanged: (value) =>
                              setSheetState(() => rpmBinding = value),
                        ),
                        const SizedBox(height: 12),
                        _SignalPicker(
                          label: l10n.vehicleSpeed,
                          value: speedBinding,
                          onChanged: (value) =>
                              setSheetState(() => speedBinding = value),
                        ),
                        const SizedBox(height: 12),
                        _SignalPicker(
                          label: l10n.coolantTemperature,
                          value: coolantBinding,
                          onChanged: (value) =>
                              setSheetState(() => coolantBinding = value),
                        ),
                        const SizedBox(height: 12),
                        _SignalPicker(
                          label: l10n.engineLoad,
                          value: loadBinding,
                          onChanged: (value) =>
                              setSheetState(() => loadBinding = value),
                        ),
                      ] else
                        _SignalPicker(
                          label: l10n.binding,
                          value: binding,
                          onChanged: (value) =>
                              setSheetState(() => binding = value),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: labelController,
                        decoration: InputDecoration(labelText: l10n.customName),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: unitController,
                        decoration: InputDecoration(labelText: l10n.customUnit),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilterChip(
                            selected: showName,
                            label: Text(l10n.showName),
                            onSelected: (value) =>
                                setSheetState(() => showName = value),
                          ),
                          FilterChip(
                            selected: showValue,
                            label: Text(l10n.showValue),
                            onSelected: (value) =>
                                setSheetState(() => showValue = value),
                          ),
                          FilterChip(
                            selected: showUnit,
                            label: Text(l10n.showUnit),
                            onSelected: (value) =>
                                setSheetState(() => showUnit = value),
                          ),
                          FilterChip(
                            selected: locked,
                            label: Text(l10n.lockPosition),
                            onSelected: (value) =>
                                setSheetState(() => locked = value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _NumberFields(
                        minController: minController,
                        maxController: maxController,
                        precisionController: precisionController,
                      ),
                      if (type == 'sparkline')
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: autoScale,
                          title: Text(l10n.chartAutoScale),
                          onChanged: (value) =>
                              setSheetState(() => autoScale = value),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: alertEnabled,
                        title: Text(l10n.alertEnabled),
                        subtitle: Text(l10n.alertDescription),
                        onChanged: (value) =>
                            setSheetState(() => alertEnabled = value),
                      ),
                      if (alertEnabled)
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: alertMinController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: l10n.alertMinimum,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: alertMaxController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: l10n.alertMaximum,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: accentController,
                        decoration: InputDecoration(
                          labelText: l10n.widgetAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          final settings = <String, dynamic>{
                            ...item.settings,
                            'label': labelController.text.trim(),
                            'unit': unitController.text.trim(),
                            'min': _parseNumber(minController.text, 0),
                            'max': _parseNumber(maxController.text, 100),
                            'precision':
                                int.tryParse(precisionController.text) ?? 0,
                            'showName': showName,
                            'showValue': showValue,
                            'showUnit': showUnit,
                            'alertEnabled': alertEnabled,
                            'autoScale': autoScale,
                          };
                          final alertMin = double.tryParse(
                            alertMinController.text,
                          );
                          final alertMax = double.tryParse(
                            alertMaxController.text,
                          );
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
                          if (type == 'composite_gauge') {
                            settings['template'] = template;
                          }
                          final bindings = type == 'composite_gauge'
                              ? <String, String>{
                                  'rpm': rpmBinding,
                                  'speed': speedBinding,
                                  'coolant': coolantBinding,
                                  'load': loadBinding,
                                  'value': speedBinding,
                                }
                              : <String, String>{
                                  ...item.bindings,
                                  'value': binding,
                                };
                          Navigator.of(context).pop(
                            DashboardItemEditResult(
                              action: DashboardItemEditAction.save,
                              item: item.copyWith(
                                type: type,
                                bindings: bindings,
                                settings: settings,
                                style: <String, dynamic>{
                                  ...item.style,
                                  'accent': accentController.text.trim(),
                                },
                                locked: locked,
                                visible: true,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check),
                        label: Text(l10n.saveDashboard),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  } finally {
    labelController.dispose();
    unitController.dispose();
    minController.dispose();
    maxController.dispose();
    precisionController.dispose();
    alertMinController.dispose();
    alertMaxController.dispose();
    accentController.dispose();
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
      decoration: InputDecoration(labelText: label),
      items: signals
          .map(
            (signal) => DropdownMenuItem<String>(
              value: signal,
              child: Text(DashboardWidgetCatalog.signalName(l10n, signal)),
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
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: minController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetMin),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: maxController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetMax),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: precisionController,
            keyboardType: numberType,
            decoration: InputDecoration(labelText: l10n.widgetPrecision),
          ),
        ),
      ],
    );
  }
}

double _parseNumber(String value, double fallback) =>
    double.tryParse(value) ?? fallback;
