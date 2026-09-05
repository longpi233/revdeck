import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

const double dashboardWidgetCornerRadius = 18;

BorderRadius dashboardWidgetBorderRadiusForSize(Size size) {
  final shortest = math.max(0.0, math.min(size.width, size.height));
  return BorderRadius.circular(
    math.min(dashboardWidgetCornerRadius, shortest / 2),
  );
}

class DashboardWidgetContext {
  const DashboardWidgetContext({
    required this.item,
    required this.telemetry,
    required this.historyFor,
    required this.l10n,
  });

  final DashboardItem item;
  final TelemetrySnapshot telemetry;
  final List<double> Function(String signalId) historyFor;
  final AppLocalizations l10n;

  String signalIdFor(String slot) => item.bindings[slot] ?? slot;
  TelemetrySample? sampleFor(String slot) => telemetry[signalIdFor(slot)];
  List<double> historyForSlot(String slot) => historyFor(signalIdFor(slot));

  bool settingBool(String key, {bool fallback = true}) {
    final value = item.settings[key];
    return value is bool ? value : fallback;
  }

  bool get showName => settingBool('showName');
  bool get showValue => settingBool('showValue');
  bool get showUnit => settingBool('showUnit');

  String labelFor({String? fallback, String slot = 'value'}) {
    final custom = item.settings['label'] as String?;
    if (custom != null && custom.trim().isNotEmpty) return custom.trim();
    final key = item.settings['labelKey'] as String?;
    final localized = switch (key) {
      'engineRpm' => l10n.engineRpm,
      'vehicleSpeed' => l10n.vehicleSpeed,
      'coolantTemperature' => l10n.coolantTemperature,
      'engineLoad' => l10n.engineLoad,
      'intakeAirTemperature' => l10n.intakeAirTemperature,
      'batteryVoltage' => l10n.batteryVoltage,
      'navigation' => l10n.navigation,
      _ => null,
    };
    if (localized != null) return localized;
    final signal = item.bindings[slot];
    if (signal != null) return DashboardWidgetCatalog.signalName(l10n, signal);
    return fallback ?? DashboardWidgetCatalog.widgetName(l10n, item.type);
  }

  String unitFor(String slot) {
    final custom = item.settings['unit'] as String?;
    if (custom != null && custom.trim().isNotEmpty) return custom.trim();
    return sampleFor(slot)?.unit ?? '';
  }

  bool isAlerting(double? value, double min, double max) {
    if (value == null || !settingBool('alertEnabled', fallback: false)) {
      return false;
    }
    final lower = _numberOrNull(item.settings['alertMin']) ?? min;
    final upper = _numberOrNull(item.settings['alertMax']) ?? max;
    return value < lower || value > upper;
  }

  Color valueColor(
    BuildContext context,
    double? value,
    double min,
    double max,
  ) {
    final theme = Theme.of(context);
    if (value == null) return theme.colorScheme.outline;
    if (isAlerting(value, min, max)) {
      return _parseColor(item.style['alarm'], theme.colorScheme.error);
    }
    final critical = _numberOrNull(item.style['criticalAt']);
    final warning = _numberOrNull(item.style['warningAt']);
    final criticalColor = _parseColor(
      item.style['critical'],
      theme.colorScheme.error,
    );
    final warningColor = _parseColor(
      item.style['warning'],
      theme.colorScheme.tertiary,
    );
    final accentColor = _parseColor(
      item.style['accent'],
      theme.colorScheme.primary,
    );
    if (critical != null && value >= critical) return criticalColor;
    if (warning != null && value >= warning) return warningColor;
    return accentColor;
  }
}

class DashboardWidgetRegistry {
  const DashboardWidgetRegistry();

  Widget build(BuildContext context, DashboardWidgetContext widgetContext) {
    return switch (widgetContext.item.type) {
      'numeric_value' => _NumericValueWidget(contextData: widgetContext),
      'arc_gauge' => _GaugeWidget(contextData: widgetContext),
      'semi_gauge' => _GaugeWidget(contextData: widgetContext, semi: true),
      'horizontal_bar' ||
      'linear_bar' => _BarWidget(contextData: widgetContext),
      'vertical_bar' => _BarWidget(contextData: widgetContext, vertical: true),
      'sparkline' => _SparklineWidget(contextData: widgetContext),
      'status_badge' => _StatusBadgeWidget(contextData: widgetContext),
      'navigation_summary' => _NavigationSummaryWidget(
        contextData: widgetContext,
      ),
      'trip_summary' => _TripSummaryWidget(contextData: widgetContext),
      'text_label' => _TextLabelWidget(contextData: widgetContext),
      'spacer' => const SizedBox.expand(),
      'composite_gauge' => _CompositeWidget(
        contextData: widgetContext,
        registry: this,
        useTemplate: true,
      ),
      'container' => _CompositeWidget(
        contextData: widgetContext,
        registry: this,
      ),
      _ => _UnknownWidget(contextData: widgetContext),
    };
  }
}

class _WidgetSurface extends StatelessWidget {
  const _WidgetSurface({
    required this.child,
    this.color,
    this.alerting = false,
  });

  final Widget child;
  final Color? color;
  final bool alerting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
        );
        final shortest = math.min(size.width, size.height);
        final padding = shortest < 34
            ? 2.0
            : shortest < 64
            ? 5.0
            : 8.0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color:
                color ??
                theme.colorScheme.surfaceContainerHighest.withAlpha(220),
            borderRadius: dashboardWidgetBorderRadiusForSize(size),
            border: Border.all(
              color: alerting
                  ? theme.colorScheme.error
                  : theme.colorScheme.outlineVariant,
              width: alerting ? 2 : 1,
            ),
            boxShadow: alerting
                ? <BoxShadow>[
                    BoxShadow(
                      color: theme.colorScheme.error.withAlpha(80),
                      blurRadius: 10,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          padding: EdgeInsets.all(padding),
          child: child,
        );
      },
    );
  }
}

class _NumericValueWidget extends StatelessWidget {
  const _NumericValueWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = _number(contextData.item.settings['min'], 0);
    final max = _number(contextData.item.settings['max'], 100);
    final color = contextData.valueColor(context, value, min, max);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit = contextData.unitFor('value');
    return _WidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showName = contextData.showName && constraints.maxHeight >= 28;
          final showUnit =
              contextData.showUnit &&
              unit.isNotEmpty &&
              constraints.maxHeight >= 34;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (showName)
                Text(
                  contextData.labelFor(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              if (contextData.showValue)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value == null ? '--' : value.toStringAsFixed(precision),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                  ),
                )
              else
                const Spacer(),
              if (showUnit)
                Text(
                  unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: color),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GaugeWidget extends StatelessWidget {
  const _GaugeWidget({required this.contextData, this.semi = false});

  final DashboardWidgetContext contextData;
  final bool semi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = _number(contextData.item.settings['min'], 0);
    final max = _number(contextData.item.settings['max'], 100);
    final color = contextData.valueColor(context, value, min, max);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit = contextData.unitFor('value');
    return _WidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(
            painter: _GaugePainter(
              value: value,
              min: min,
              max: max,
              color: color,
              trackColor: theme.colorScheme.surfaceContainerLow,
              warningColor: theme.colorScheme.error,
              redline: _numberOrNull(contextData.item.settings['redline']),
              semi: semi,
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  math.min(constraints.maxWidth, constraints.maxHeight) < 70;
              return Column(
                mainAxisAlignment: semi
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.center,
                children: <Widget>[
                  if (contextData.showName && !compact)
                    Text(
                      contextData.labelFor(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                  if (contextData.showValue)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value == null
                              ? '--'
                              : value.toStringAsFixed(precision),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (contextData.showUnit && unit.isNotEmpty && !compact)
                    Text(unit, style: theme.textTheme.bodySmall),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BarWidget extends StatelessWidget {
  const _BarWidget({required this.contextData, this.vertical = false});

  final DashboardWidgetContext contextData;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = _number(contextData.item.settings['min'], 0);
    final max = _number(contextData.item.settings['max'], 100);
    final color = contextData.valueColor(context, value, min, max);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit = contextData.unitFor('value');
    final normalized = value == null
        ? 0.0
        : ((value - min) / math.max(0.0001, max - min)).clamp(0.0, 1.0);
    final reading = value == null
        ? '--'
        : '${value.toStringAsFixed(precision)}${contextData.showUnit && unit.isNotEmpty ? ' $unit' : ''}';
    return _WidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      child: LayoutBuilder(
        builder: (context, constraints) => vertical
            ? _buildVertical(
                context,
                constraints,
                normalized.toDouble(),
                color,
                reading,
              )
            : _buildHorizontal(
                context,
                constraints,
                normalized.toDouble(),
                color,
                reading,
              ),
      ),
    );
  }

  Widget _buildHorizontal(
    BuildContext context,
    BoxConstraints constraints,
    double progress,
    Color color,
    String reading,
  ) {
    final theme = Theme.of(context);
    final painter = _BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
    );
    if (constraints.maxHeight < 28) {
      return CustomPaint(painter: painter, size: Size.infinite);
    }
    if (constraints.maxHeight < 58) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: painter),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Row(
              children: <Widget>[
                if (contextData.showName)
                  Expanded(
                    child: Text(
                      contextData.labelFor(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (contextData.showValue)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        reading,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (contextData.showName)
              Expanded(
                child: Text(
                  contextData.labelFor(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              )
            else
              const Spacer(),
            if (contextData.showValue)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    reading,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        SizedBox(height: 18, child: CustomPaint(painter: painter)),
      ],
    );
  }

  Widget _buildVertical(
    BuildContext context,
    BoxConstraints constraints,
    double progress,
    Color color,
    String reading,
  ) {
    final theme = Theme.of(context);
    final painter = _BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
      vertical: true,
    );
    if (constraints.maxWidth < 44 || constraints.maxHeight < 76) {
      return CustomPaint(painter: painter, size: Size.infinite);
    }
    if (constraints.maxWidth < 74 || constraints.maxHeight < 130) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: painter),
          if (contextData.showValue)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    reading,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (contextData.showName)
          Text(
            contextData.labelFor(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall,
          ),
        const SizedBox(height: 5),
        Expanded(child: CustomPaint(painter: painter)),
        if (contextData.showValue) ...<Widget>[
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              reading,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ],
    );
  }
}

class _SparklineWidget extends StatelessWidget {
  const _SparklineWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = contextData
        .historyForSlot('value')
        .where((v) => v.isFinite)
        .toList(growable: false);
    final sample = contextData.sampleFor('value');
    final configuredMin = _number(contextData.item.settings['min'], 0);
    final configuredMax = _number(contextData.item.settings['max'], 100);
    final autoScale = contextData.settingBool('autoScale');
    final values = history.length == 1
        ? <double>[history.first, history.first]
        : history;
    var chartMin = configuredMin;
    var chartMax = configuredMax;
    if (autoScale && values.isNotEmpty) {
      chartMin = values.reduce(math.min);
      chartMax = values.reduce(math.max);
      final range = math.max(1.0, chartMax - chartMin);
      chartMin -= range * 0.12;
      chartMax += range * 0.12;
    }
    final color = contextData.valueColor(
      context,
      sample?.value,
      configuredMin,
      configuredMax,
    );
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit = contextData.unitFor('value');
    final valueText = sample?.value == null
        ? '--'
        : '${sample!.value!.toStringAsFixed(precision)}${contextData.showUnit && unit.isNotEmpty ? ' $unit' : ''}';
    return _WidgetSurface(
      alerting: contextData.isAlerting(
        sample?.value,
        configuredMin,
        configuredMax,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showHeader =
              constraints.maxHeight >= 44 &&
              (contextData.showName || contextData.showValue);
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned.fill(
                top: showHeader ? 22 : 0,
                child: CustomPaint(
                  painter: _SparklinePainter(
                    values: values,
                    min: chartMin,
                    max: chartMax,
                    color: color,
                    trackColor: theme.colorScheme.outlineVariant,
                  ),
                ),
              ),
              if (showHeader)
                Align(
                  alignment: Alignment.topCenter,
                  child: Row(
                    children: <Widget>[
                      if (contextData.showName)
                        Expanded(
                          child: Text(
                            contextData.labelFor(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall,
                          ),
                        )
                      else
                        const Spacer(),
                      if (contextData.showValue)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              valueText,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (values.length < 2)
                Center(
                  child: Text(
                    contextData.l10n.waitingForTelemetry,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBadgeWidget extends StatelessWidget {
  const _StatusBadgeWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final color = sample == null || !sample.isUsable
        ? theme.colorScheme.outline
        : theme.colorScheme.primary;
    return _WidgetSurface(
      child: Row(
        children: <Widget>[
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: 8),
          if (contextData.showName)
            Expanded(child: Text(contextData.labelFor(fallback: 'Status')))
          else
            const Spacer(),
          if (contextData.showValue)
            Text(sample?.quality.name ?? contextData.l10n.waitingForTelemetry),
        ],
      ),
    );
  }
}

class _NavigationSummaryWidget extends StatelessWidget {
  const _NavigationSummaryWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _WidgetSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.navigation,
                color: theme.colorScheme.primary,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  contextData.labelFor(fallback: contextData.l10n.navigation),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                contextData.l10n.navigationUnavailable,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripSummaryWidget extends StatelessWidget {
  const _TripSummaryWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _WidgetSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.route, color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  contextData.labelFor(fallback: contextData.l10n.recordings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                contextData.l10n.waitingForTelemetry,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextLabelWidget extends StatelessWidget {
  const _TextLabelWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    return _WidgetSurface(
      child: Center(
        child: Text(
          contextData.item.settings['text'] as String? ??
              contextData.labelFor(),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _CompositeWidget extends StatelessWidget {
  const _CompositeWidget({
    required this.contextData,
    required this.registry,
    this.useTemplate = false,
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
      return _UnknownWidget(contextData: contextData);
    }
    return _WidgetSurface(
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
    return _WidgetSurface(
      child: templateId == 'audi_sport'
          ? _AudiSportCluster(contextData: contextData)
          : _ClassicQuadCluster(contextData: contextData),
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
              label: contextData.l10n.engineRpm,
              value: rpm?.value,
              unit: rpm?.unit ?? 'rpm',
              min: 0,
              max: 8000,
              color: theme.colorScheme.primary,
            ),
          ),
          Positioned(
            right: 0,
            top: constraints.maxHeight * 0.12,
            width: constraints.maxWidth * 0.42,
            height: constraints.maxHeight * 0.82,
            child: _ClusterDial(
              label: contextData.l10n.vehicleSpeed,
              value: speed?.value,
              unit: speed?.unit ?? 'km/h',
              min: 0,
              max: 240,
              color: theme.colorScheme.tertiary,
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: contextData.l10n.coolantTemperature,
              value: coolant?.value,
              unit: coolant?.unit ?? '°C',
              min: 40,
              max: 130,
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
              label: contextData.l10n.engineLoad,
              value: load?.value,
              unit: load?.unit ?? '%',
              min: 0,
              max: 100,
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
                    ),
                  ),
                  Text(speed?.unit ?? 'km/h'),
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
    final rpmProgress = ((rpm?.value ?? 0) / 8000).clamp(0.0, 1.0);
    final speedProgress = ((speed?.value ?? 0) / 240).clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 44,
          child: CustomPaint(
            painter: _BentBarPainter(
              progress: rpmProgress.toDouble(),
              color: theme.colorScheme.primary,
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
            painter: _BentBarPainter(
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
                  ),
                ),
                Text(speed?.unit ?? 'km/h'),
                const SizedBox(height: 8),
                Text(
                  '${rpm?.value?.toStringAsFixed(0) ?? '--'} ${rpm?.unit ?? 'rpm'}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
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
    this.compact = false,
  });

  final String label;
  final double? value;
  final String unit;
  final double min;
  final double max;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        CustomPaint(
          painter: _GaugePainter(
            value: value,
            min: min,
            max: max,
            color: color,
            trackColor: theme.colorScheme.surfaceContainerLow,
            warningColor: theme.colorScheme.error,
            redline: null,
            semi: false,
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

class _UnknownWidget extends StatelessWidget {
  const _UnknownWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _WidgetSurface(
      color: theme.colorScheme.errorContainer.withAlpha(180),
      child: Center(
        child: Text(
          DashboardWidgetCatalog.widgetName(
            contextData.l10n,
            contextData.item.type,
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.trackColor,
    required this.warningColor,
    required this.redline,
    required this.semi,
  });

  final double? value;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;
  final Color warningColor;
  final double? redline;
  final bool semi;

  @override
  void paint(Canvas canvas, Size size) {
    final center = semi
        ? Offset(size.width / 2, size.height * 0.72)
        : Offset(size.width / 2, size.height / 2);
    final radius = math.max(
      0.0,
      math.min(size.width / 2, semi ? size.height * 0.64 : size.height / 2) - 8,
    );
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = semi ? math.pi : math.pi * 0.75;
    final sweep = semi ? math.pi : math.pi * 1.5;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(3, radius * 0.09)
      ..color = trackColor;
    canvas.drawArc(rect, start, sweep, false, track);
    final normalized = value == null
        ? 0.0
        : ((value! - min) / math.max(0.0001, max - min)).clamp(0.0, 1.0);
    if (value != null) {
      final progress = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = track.strokeWidth
        ..color = color;
      canvas.drawArc(rect, start, sweep * normalized, false, progress);
      final angle = start + sweep * normalized;
      final needle = Paint()
        ..color = color
        ..strokeWidth = math.max(1.5, radius * 0.025)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.72,
        needle,
      );
      canvas.drawCircle(center, math.max(2, radius * 0.05), needle);
    }
    if (redline != null) {
      final redlineProgress = ((redline! - min) / math.max(0.0001, max - min))
          .clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        start + sweep * redlineProgress - 0.015,
        0.03,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = warningColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.redline != redline ||
        oldDelegate.semi != semi;
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.vertical = false,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(math.min(size.width, size.height) / 2);
    final trackRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(trackRect, Paint()..color = trackColor);
    final fillRect = vertical
        ? Rect.fromLTWH(
            0,
            size.height * (1 - progress),
            size.width,
            size.height * progress,
          )
        : Rect.fromLTWH(0, 0, size.width * progress, size.height);
    canvas.save();
    canvas.clipRRect(trackRect);
    canvas.drawRect(fillRect, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.vertical != vertical;
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.min,
    required this.max,
    required this.color,
    required this.trackColor,
  });

  final List<double> values;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final gridPaint = Paint()
      ..color = trackColor.withAlpha(90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var index = 1; index < 4; index++) {
      final y = size.height * index / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (values.length < 2) return;
    final path = Path();
    final range = math.max(0.0001, max - min);
    for (var index = 0; index < values.length; index++) {
      final x = size.width * index / (values.length - 1);
      final normalized = ((values[index] - min) / range).clamp(0.0, 1.0);
      final y = size.height * (1 - normalized);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color.withAlpha(90), color.withAlpha(4)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.min != min ||
      oldDelegate.max != max ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

class _BentBarPainter extends CustomPainter {
  const _BentBarPainter({
    required this.progress,
    required this.color,
    required this.mirror,
  });

  final double progress;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final path = Path()
      ..moveTo(size.width * 0.72, 0)
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.28,
        size.width * 0.28,
        size.height * 0.55,
      )
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.82,
        size.width * 0.78,
        size.height,
      );
    final width = math.max(6.0, size.width * 0.22).toDouble();
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withAlpha(42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    if (mirror) canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BentBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror;
}

double _number(Object? value, double fallback) =>
    value is num && value.isFinite ? value.toDouble() : fallback;

double? _numberOrNull(Object? value) =>
    value is num && value.isFinite ? value.toDouble() : null;

int _integer(Object? value, int fallback) =>
    value is num && value.isFinite ? value.toInt().clamp(0, 6) : fallback;

Color _parseColor(Object? value, Color fallback) {
  if (value is! String) return fallback;
  final normalized = value.replaceFirst('#', '');
  final hex = normalized.length == 6 ? 'FF$normalized' : normalized;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}
