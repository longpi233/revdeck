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
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final speedDef = contextData.signalDefinitionFor('speed');
    final coolantDef = contextData.signalDefinitionFor('coolant');
    final loadDef = contextData.signalDefinitionFor('load');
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
              label: DashboardWidgetCatalog.signalName(
                contextData.l10n,
                contextData.signalIdFor('rpm'),
              ),
              value: rpm?.value,
              unit: rpm?.unit ?? rpmDef?.unit ?? 'rpm',
              min: rpmDef?.defaultMin ?? 0,
              max: rpmDef?.defaultMax ?? 8000,
              redline: rpmDef?.criticalThreshold,
              color: primaryAccent,
            ),
          ),
          Positioned(
            right: 0,
            top: constraints.maxHeight * 0.12,
            width: constraints.maxWidth * 0.42,
            height: constraints.maxHeight * 0.82,
            child: _ClusterDial(
              label: DashboardWidgetCatalog.signalName(
                contextData.l10n,
                contextData.signalIdFor('speed'),
              ),
              value: speed?.value,
              unit: speed?.unit ?? speedDef?.unit ?? 'km/h',
              min: speedDef?.defaultMin ?? 0,
              max: speedDef?.defaultMax ?? 240,
              color: theme.colorScheme.tertiary,
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: DashboardWidgetCatalog.signalName(
                contextData.l10n,
                contextData.signalIdFor('coolant'),
              ),
              value: coolant?.value,
              unit: coolant?.unit ?? coolantDef?.unit ?? '°C',
              min: coolantDef?.defaultMin ?? 40,
              max: coolantDef?.defaultMax ?? 130,
              color: theme.colorScheme.secondary,
              compact: true,
            ),
          ),
          Positioned(
            right: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: DashboardWidgetCatalog.signalName(
                contextData.l10n,
                contextData.signalIdFor('load'),
              ),
              value: load?.value,
              unit: load?.unit ?? loadDef?.unit ?? '%',
              min: loadDef?.defaultMin ?? 0,
              max: loadDef?.defaultMax ?? 100,
              color: theme.colorScheme.secondary,
              compact: true,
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
                  Text(
                    speed?.value?.toStringAsFixed(0) ?? '--',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text(speed?.unit ?? speedDef?.unit ?? 'km/h'),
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
  });

  final String label;
  final double? value;
  final String unit;
  final double min;
  final double max;
  final double? redline;
  final Color color;
  final bool compact;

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
                if (!compact) Text(label, style: theme.textTheme.labelSmall),
                Text(
                  value?.toStringAsFixed(0) ?? '--',
                  style:
                      (compact
                              ? theme.textTheme.labelLarge
                              : theme.textTheme.headlineSmall)
                          ?.copyWith(fontWeight: FontWeight.w800, color: color),
                ),
                if (!compact) Text(unit, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
