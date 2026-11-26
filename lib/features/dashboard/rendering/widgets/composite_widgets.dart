import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bent_bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/gauge_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/status_widgets.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class CompositeDashboardWidget extends StatelessWidget {
  const CompositeDashboardWidget({
    required this.contextData,
    required this.registry,
    this.useTemplate = false,
    super.key,
  });

  final DashboardWidgetContext contextData;
  final DashboardWidgetRegistry registry;
  final bool useTemplate;

  @override
  Widget build(BuildContext context) {
    final template = contextData.item.settings['template'] as String?;
    if (useTemplate &&
        (template != null || contextData.item.children.isEmpty)) {
      return _CompositeTemplateWidget(
        contextData: contextData,
        templateId: template ?? 'classic_quad',
      );
    }
    if (contextData.item.children.isEmpty) {
      return UnknownDashboardWidget(contextData: contextData);
    }
    return DashboardWidgetSurface(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: contextData.item.children
              .map((child) {
                final local = child.rect;
                final childContext = DashboardWidgetContext(
                  item: child,
                  telemetry: contextData.telemetry,
                  historyFor: contextData.historyFor,
                  l10n: contextData.l10n,
                  recording: contextData.recording,
                  parentBindings: contextData.item.bindings,
                );
                return Positioned(
                  left: constraints.maxWidth * local.x / 100,
                  top: constraints.maxHeight * local.y / 100,
                  width: constraints.maxWidth * local.w / 100,
                  height: constraints.maxHeight * local.h / 100,
                  child: registry.build(context, childContext),
                );
              })
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _CompositeTemplateWidget extends StatelessWidget {
  const _CompositeTemplateWidget({
    required this.contextData,
    required this.templateId,
  });

  final DashboardWidgetContext contextData;
  final String templateId;

  @override
  Widget build(BuildContext context) {
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final semantic = [
      DashboardWidgetCatalog.templateName(contextData.l10n, templateId),
      if (speed?.value != null)
        '${contextData.l10n.vehicleSpeed} ${speed!.value!.toStringAsFixed(0)} ${speed.unit}',
      if (rpm?.value != null)
        '${contextData.l10n.engineRpm} ${rpm!.value!.toStringAsFixed(0)} ${rpm.unit}',
    ].join(', ');

    return DashboardWidgetSurface(
      semanticLabel: semantic,
      child: switch (templateId) {
        'audi_sport' => _AudiSportCluster(contextData: contextData),
        'twin_dial' => _TwinDialCluster(contextData: contextData),
        'digital_dash' => _DigitalDashCluster(contextData: contextData),
        'track_digital' => _TrackDigitalCluster(contextData: contextData),
        _ => _ClassicQuadCluster(contextData: contextData),
      },
    );
  }
}

class _ClassicQuadCluster extends StatelessWidget {
  const _ClassicQuadCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final centerSlot = contextData.sampleFor('center');
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final speedDef = contextData.signalDefinitionFor('speed');
    final coolantDef = contextData.signalDefinitionFor('coolant');
    final loadDef = contextData.signalDefinitionFor('load');
    final centerSample = centerSlot ?? speed;
    final centerSlotKey = centerSlot != null ? 'center' : 'speed';
    final primaryAccent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned(
            left: 0,
            top: constraints.maxHeight * 0.12,
            width: constraints.maxWidth * 0.42,
            height: constraints.maxHeight * 0.82,
            child: _ClusterDial(
              label: contextData.slotLabelFor('rpm'),
              value: rpm?.value,
              unit: contextData.slotUnitFor('rpm', fallback: 'rpm'),
              min: contextData.slotDouble(
                'rpm',
                'min',
                rpmDef?.defaultMin ?? 0,
              ),
              max: contextData.slotDouble(
                'rpm',
                'max',
                rpmDef?.defaultMax ?? 8000,
              ),
              redline: rpmDef?.criticalThreshold,
              color: primaryAccent,
              showName: contextData.slotBool('rpm', 'showName'),
              showValue: contextData.slotBool('rpm', 'showValue'),
              showUnit: contextData.slotBool('rpm', 'showUnit'),
            ),
          ),
          Positioned(
            right: 0,
            top: constraints.maxHeight * 0.12,
            width: constraints.maxWidth * 0.42,
            height: constraints.maxHeight * 0.82,
            child: _ClusterDial(
              label: contextData.slotLabelFor('speed'),
              value: speed?.value,
              unit: contextData.slotUnitFor('speed', fallback: 'km/h'),
              min: contextData.slotDouble(
                'speed',
                'min',
                speedDef?.defaultMin ?? 0,
              ),
              max: contextData.slotDouble(
                'speed',
                'max',
                speedDef?.defaultMax ?? 240,
              ),
              color: theme.colorScheme.tertiary,
              showName: contextData.slotBool('speed', 'showName'),
              showValue: contextData.slotBool('speed', 'showValue'),
              showUnit: contextData.slotBool('speed', 'showUnit'),
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: contextData.slotLabelFor('coolant'),
              value: coolant?.value,
              unit: contextData.slotUnitFor('coolant', fallback: '°C'),
              min: contextData.slotDouble(
                'coolant',
                'min',
                coolantDef?.defaultMin ?? 40,
              ),
              max: contextData.slotDouble(
                'coolant',
                'max',
                coolantDef?.defaultMax ?? 130,
              ),
              color: theme.colorScheme.secondary,
              compact: true,
              showValue: contextData.slotBool('coolant', 'showValue'),
            ),
          ),
          Positioned(
            right: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: contextData.slotLabelFor('load'),
              value: load?.value,
              unit: contextData.slotUnitFor('load', fallback: '%'),
              min: contextData.slotDouble(
                'load',
                'min',
                loadDef?.defaultMin ?? 0,
              ),
              max: contextData.slotDouble(
                'load',
                'max',
                loadDef?.defaultMax ?? 100,
              ),
              color: theme.colorScheme.secondary,
              compact: true,
              showValue: contextData.slotBool('load', 'showValue'),
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.38,
            top: constraints.maxHeight * 0.42,
            width: constraints.maxWidth * 0.24,
            height: constraints.maxHeight * 0.42,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (contextData.slotBool(
                    centerSlotKey,
                    'showValue',
                    fallback: true,
                  ))
                    Text(
                      centerSample?.value == null
                          ? '--'
                          : centerSample!.value!.toStringAsFixed(
                              centerSlotKey == 'center' &&
                                      contextData.signalIdFor('center') ==
                                          'battery_voltage'
                                  ? 1
                                  : 0,
                            ),
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  if (contextData.slotBool(
                    centerSlotKey,
                    'showUnit',
                    fallback: true,
                  ))
                    Text(
                      contextData.slotUnitFor(
                        centerSlotKey,
                        fallback: speedDef?.unit ?? 'km/h',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudiSportCluster extends StatelessWidget {
  const _AudiSportCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final rpmMax = contextData.signalDefinitionFor('rpm')?.defaultMax ?? 8000;
    final speedMax =
        contextData.signalDefinitionFor('speed')?.defaultMax ?? 240;
    final rpmProgress = ((rpm?.value ?? 0) / math.max(1.0, rpmMax)).clamp(
      0.0,
      1.0,
    );
    final speedProgress = ((speed?.value ?? 0) / math.max(1.0, speedMax)).clamp(
      0.0,
      1.0,
    );
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 44,
          child: CustomPaint(
            painter: BentBarPainter(
              progress: rpmProgress.toDouble(),
              color: accent,
              mirror: false,
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 44,
          child: CustomPaint(
            painter: BentBarPainter(
              progress: speedProgress.toDouble(),
              color: theme.colorScheme.tertiary,
              mirror: true,
            ),
          ),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  speed?.value?.toStringAsFixed(0) ?? '--',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                Text(speed?.unit ?? 'km/h'),
                const SizedBox(height: 8),
                Text(
                  '${rpm?.value?.toStringAsFixed(0) ?? '--'} ${rpm?.unit ?? 'rpm'}',
                  style: theme.textTheme.titleMedium?.copyWith(color: accent),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackDigitalCluster extends StatelessWidget {
  const _TrackDigitalCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final rpmMax = contextData.signalDefinitionFor('rpm')?.defaultMax ?? 8000;
    final rpmProgress = ((rpm?.value ?? 0) / math.max(1.0, rpmMax)).clamp(
      0.0,
      1.0,
    );
    final coolantProgress = (((coolant?.value ?? 40) - 40) / 90).clamp(
      0.0,
      1.0,
    );
    final loadProgress = ((load?.value ?? 0) / 100).clamp(0.0, 1.0);
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmBarColor = rpmProgress > 0.82
        ? theme.colorScheme.error
        : rpmProgress > 0.68
        ? theme.colorScheme.tertiary
        : accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 16,
          child: CustomPaint(
            painter: BarPainter(
              progress: rpmProgress.toDouble(),
              color: rpmBarColor,
              trackColor: theme.colorScheme.surfaceContainerLow,
              warningProgress: 0.68,
              criticalProgress: 0.82,
              warningColor: theme.colorScheme.tertiary,
              criticalColor: theme.colorScheme.error,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    speed?.value?.toStringAsFixed(0) ?? '--',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -2,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text(
                    '${speed?.unit ?? 'km/h'} · ${rpm?.value?.toStringAsFixed(0) ?? '--'} ${rpm?.unit ?? 'rpm'}',
                    style: theme.textTheme.labelMedium?.copyWith(color: accent),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: _MiniVitalBar(
                label: DashboardWidgetCatalog.signalName(
                  contextData.l10n,
                  contextData.signalIdFor('coolant'),
                ),
                reading: coolant?.value == null
                    ? '--'
                    : '${coolant!.value!.toStringAsFixed(0)} ${coolant.unit}',
                progress: coolantProgress.toDouble(),
                color: (coolant?.value ?? 0) >= 105
                    ? theme.colorScheme.error
                    : theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniVitalBar(
                label: DashboardWidgetCatalog.signalName(
                  contextData.l10n,
                  contextData.signalIdFor('load'),
                ),
                reading: load?.value == null
                    ? '--'
                    : '${load!.value!.toStringAsFixed(0)}${load.unit}',
                progress: loadProgress.toDouble(),
                color: theme.colorScheme.tertiary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniVitalBar extends StatelessWidget {
  const _MiniVitalBar({
    required this.label,
    required this.reading,
    required this.progress,
    required this.color,
  });

  final String label;
  final String reading;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ),
            Text(
              reading,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        SizedBox(
          height: 6,
          child: CustomPaint(
            painter: BarPainter(
              progress: progress,
              color: color,
              trackColor: theme.colorScheme.surfaceContainerLow,
            ),
          ),
        ),
      ],
    );
  }
}

class _TwinDialCluster extends StatelessWidget {
  const _TwinDialCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final speedDef = contextData.signalDefinitionFor('speed');
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );

    return Row(
      children: <Widget>[
        Expanded(
          flex: 4,
          child: _ClusterDial(
            label: contextData.slotLabelFor('rpm'),
            value: rpm?.value,
            unit: contextData.slotUnitFor('rpm', fallback: 'rpm'),
            min: contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0),
            max: contextData.slotDouble(
              'rpm',
              'max',
              rpmDef?.defaultMax ?? 8000,
            ),
            redline: rpmDef?.criticalThreshold,
            color: accent,
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    contextData.slotLabelFor('coolant'),
                    style: theme.textTheme.labelSmall,
                  ),
                  Text(
                    coolant?.value == null
                        ? '--'
                        : '${coolant!.value!.toStringAsFixed(0)} ${contextData.slotUnitFor('coolant', fallback: '°C')}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    contextData.slotLabelFor('load'),
                    style: theme.textTheme.labelSmall,
                  ),
                  Text(
                    load?.value == null
                        ? '--'
                        : '${load!.value!.toStringAsFixed(0)}${contextData.slotUnitFor('load', fallback: '%')}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (center != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      center.value == null
                          ? '--'
                          : '${center.value!.toStringAsFixed(1)} ${contextData.slotUnitFor('center', fallback: 'V')}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: _ClusterDial(
            label: contextData.slotLabelFor('speed'),
            value: speed?.value,
            unit: contextData.slotUnitFor('speed', fallback: 'km/h'),
            min: contextData.slotDouble(
              'speed',
              'min',
              speedDef?.defaultMin ?? 0,
            ),
            max: contextData.slotDouble(
              'speed',
              'max',
              speedDef?.defaultMax ?? 240,
            ),
            color: theme.colorScheme.tertiary,
          ),
        ),
      ],
    );
  }
}

class _DigitalDashCluster extends StatelessWidget {
  const _DigitalDashCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      contextData.signalDefinitionFor('rpm')?.defaultMax ?? 8000,
    );
    final loadMax = contextData.slotDouble(
      'load',
      'max',
      contextData.signalDefinitionFor('load')?.defaultMax ?? 100,
    );
    final rpmProgress = ((rpm?.value ?? 0) / math.max(1.0, rpmMax)).clamp(
      0.0,
      1.0,
    );
    final loadProgress = ((load?.value ?? 0) / math.max(1.0, loadMax)).clamp(
      0.0,
      1.0,
    );
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 14,
                child: CustomPaint(
                  painter: BarPainter(
                    progress: rpmProgress.toDouble(),
                    color: accent,
                    trackColor: theme.colorScheme.surfaceContainerLow,
                    vertical: true,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          speed?.value?.toStringAsFixed(0) ?? '--',
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        Text(
                          contextData.slotUnitFor('speed', fallback: 'km/h'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 14,
                child: CustomPaint(
                  painter: BarPainter(
                    progress: loadProgress.toDouble(),
                    color: theme.colorScheme.tertiary,
                    trackColor: theme.colorScheme.surfaceContainerLow,
                    vertical: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                '${rpm?.value?.toStringAsFixed(0) ?? '--'} ${contextData.slotUnitFor('rpm', fallback: 'rpm')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ),
            Flexible(
              child: Text(
                '${coolant?.value?.toStringAsFixed(0) ?? '--'} ${contextData.slotUnitFor('coolant', fallback: '°C')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ),
            if (center != null)
              Flexible(
                child: Text(
                  '${center.value?.toStringAsFixed(1) ?? '--'} ${contextData.slotUnitFor('center', fallback: 'V')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: accent),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ClusterDial extends StatelessWidget {
  const _ClusterDial({
    required this.label,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.color,
    this.redline,
    this.compact = false,
    this.showName = true,
    this.showValue = true,
    this.showUnit = true,
  });

  final String label;
  final double? value;
  final String unit;
  final double min;
  final double max;
  final double? redline;
  final Color color;
  final bool compact;
  final bool showName;
  final bool showValue;
  final bool showUnit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        CustomPaint(
          painter: GaugePainter(
            value: value,
            min: min,
            max: max,
            color: color,
            trackColor: theme.colorScheme.surfaceContainerLow,
            warningColor: theme.colorScheme.error,
            redline: redline,
            semi: false,
            tickColor: theme.colorScheme.outlineVariant,
          ),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (!compact && showName)
                  Text(label, style: theme.textTheme.labelSmall),
                if (showValue)
                  Text(
                    value?.toStringAsFixed(0) ?? '--',
                    style:
                        (compact
                                ? theme.textTheme.labelLarge
                                : theme.textTheme.headlineSmall)
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                  ),
                if (!compact && showUnit)
                  Text(unit, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
