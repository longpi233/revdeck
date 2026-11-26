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

  Map<String, dynamic> slotSettings(String slot) {
    final raw = item.settings['slots'];
    if (raw is! Map) return const <String, dynamic>{};
    final value = raw[slot];
    return value is Map
        ? Map<String, dynamic>.from(value)
        : const <String, dynamic>{};
  }

  String signalIdFor(String slot) {
    final configured = slotSettings(slot)['binding'];
    if (configured is String && configured.trim().isNotEmpty) {
      return configured;
    }
    return item.bindings[slot] ?? (slot == 'center' ? 'battery_voltage' : slot);
  }

  TelemetrySample? sampleFor(String slot) => telemetry[signalIdFor(slot)];
  List<double> historyForSlot(String slot) => historyFor(signalIdFor(slot));

  bool settingBool(String key, {bool fallback = true}) {
    final value = item.settings[key];
    return value is bool ? value : fallback;
  }

  bool get showName => settingBool('showName');
  bool get showValue => settingBool('showValue');
  bool get showUnit => settingBool('showUnit');

  bool slotBool(String slot, String key, {bool fallback = true}) {
    final value = slotSettings(slot)[key];
    return value is bool ? value : fallback;
  }

  String labelFor({String? fallback, String slot = 'value'}) {
    final slotLabel = slotSettings(slot)['label'];
    if (slotLabel is String && slotLabel.trim().isNotEmpty) {
      return slotLabel.trim();
    }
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
    // Binding-free widgets (navigation / trip summaries) must never fall back
    // to a signal name as their title: they have no meaningful binding and
    // would otherwise display an unrelated telemetry label.
    const bindingFreeTypes = <String>{
      'navigation_summary',
      'trip_summary',
      'text_label',
    };
    if (bindingFreeTypes.contains(item.type)) {
      return fallback ?? DashboardWidgetCatalog.widgetName(l10n, item.type);
    }
    final signal = signalIdFor(slot);
    if (signal.isNotEmpty) {
      return DashboardWidgetCatalog.signalName(l10n, signal);
    }
    return fallback ?? DashboardWidgetCatalog.widgetName(l10n, item.type);
  }

  String unitFor(String slot) {
    final slotUnit = slotSettings(slot)['unit'];
    if (slotUnit is String && slotUnit.trim().isNotEmpty) {
      return slotUnit.trim();
    }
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

  Color styleColor(BuildContext context, String key, Color fallback) =>
      _parseColor(item.style[key], fallback);

  Color labelColor(BuildContext context) => styleColor(
    context,
    'label',
    Theme.of(context).colorScheme.onSurfaceVariant,
  );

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
    return _parseColor(item.style['value'], accentColor);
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
    this.contextData,
    this.color,
    this.alerting = false,
  });

  final Widget child;
  final DashboardWidgetContext? contextData;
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
        final background =
            color ??
            contextData?.styleColor(
              context,
              'background',
              theme.colorScheme.surfaceContainerHighest.withAlpha(220),
            );
        final border =
            contextData?.styleColor(
              context,
              alerting ? 'alarm' : 'border',
              alerting
                  ? theme.colorScheme.error
                  : theme.colorScheme.outlineVariant,
            ) ??
            (alerting
                ? theme.colorScheme.error
                : theme.colorScheme.outlineVariant);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: background,
            borderRadius: dashboardWidgetBorderRadiusForSize(size),
            border: Border.all(color: border, width: alerting ? 2 : 1),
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
    final alignment = switch (contextData.item.settings['align'] as String?) {
      'center' => Alignment.center,
      'right' => Alignment.centerRight,
      _ => Alignment.centerLeft,
    };
    return _WidgetSurface(
      contextData: contextData,
      alerting: contextData.isAlerting(value, min, max),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showName = contextData.showName && constraints.maxHeight >= 28;
          final showUnit =
              contextData.showUnit &&
              unit.isNotEmpty &&
              constraints.maxHeight >= 34;
          return Column(
            crossAxisAlignment: switch (alignment) {
              Alignment.center => CrossAxisAlignment.center,
              Alignment.centerRight => CrossAxisAlignment.end,
              _ => CrossAxisAlignment.start,
            },
            children: <Widget>[
              if (showName)
                Text(
                  contextData.labelFor(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: contextData.labelColor(context),
                  ),
                ),
              if (contextData.showValue)
                Expanded(
                  child: Align(
                    alignment: alignment,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: alignment,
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
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: contextData.labelColor(context),
                  ),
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
      contextData: contextData,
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
              warningColor: contextData.styleColor(
                context,
                'warning',
                theme.colorScheme.error,
              ),
              redline: _numberOrNull(contextData.item.settings['redline']),
              semi: semi,
              showTicks: contextData.settingBool('showTicks'),
              tickColor: theme.colorScheme.onSurfaceVariant,
              needleStyle:
                  contextData.item.settings['needleStyle'] as String? ??
                  'outer',
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  math.min(constraints.maxWidth, constraints.maxHeight) < 70;
              // Keep the reading inside the needle-free inner zone so the
              // needle can never overlap the digits.
              final boxWidth =
                  constraints.maxWidth * (semi ? 0.82 : 0.54);
              final boxHeight = semi
                  ? constraints.maxHeight * 0.34
                  : constraints.maxHeight * 0.44;
              final reading = Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (contextData.showName && !compact)
                    Text(
                      contextData.labelFor(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: contextData.labelColor(context),
                      ),
                    ),
                  if (contextData.showValue)
                    Text(
                      value == null ? '--' : value.toStringAsFixed(precision),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  if (contextData.showUnit && unit.isNotEmpty && !compact)
                    Text(
                      unit,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: contextData.labelColor(context),
                      ),
                    ),
                ],
              );
              return Align(
                alignment: semi ? Alignment.bottomCenter : Alignment.center,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: semi ? constraints.maxHeight * 0.06 : 0,
                  ),
                  child: SizedBox(
                    width: math.max(1, boxWidth),
                    height: math.max(1, boxHeight),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: reading,
                    ),
                  ),
                ),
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
      contextData: contextData,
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
    if (constraints.maxHeight >= 86) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (contextData.showName)
            Text(
              contextData.labelFor(),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: contextData.labelColor(context),
              ),
            ),
          const Spacer(),
          SizedBox(height: 20, child: CustomPaint(painter: painter)),
          if (contextData.showValue) ...<Widget>[
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                reading,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: color),
              ),
            ),
          ],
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
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: contextData.labelColor(context),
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
    if (constraints.maxWidth < 34 || constraints.maxHeight < 64) {
      return CustomPaint(painter: painter, size: Size.infinite);
    }
    // Fixed-height rows with FittedBox keep the name and reading visible at
    // every size above the minimum: narrow widgets simply shrink the text
    // instead of dropping the label.
    final nameHeight = constraints.maxHeight >= 110 ? 16.0 : 13.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (contextData.showName)
          SizedBox(
            height: nameHeight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text(
                contextData.labelFor(),
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: contextData.labelColor(context),
                ),
              ),
            ),
          ),
        SizedBox(height: contextData.showName ? 4 : 0),
        Expanded(child: CustomPaint(painter: painter)),
        if (contextData.showValue) ...<Widget>[
          const SizedBox(height: 4),
          SizedBox(
            height: 15,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text(
                reading,
                style: theme.textTheme.bodySmall?.copyWith(color: color),
              ),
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
      contextData: contextData,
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
          final showAxis =
              contextData.settingBool('showChartAxis') &&
              constraints.maxWidth >= 160 &&
              constraints.maxHeight >= 90;
          final chartTop = showHeader ? 22.0 : 0.0;
          const axisWidth = 32.0;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned.fill(
                left: showAxis ? axisWidth : 0,
                top: chartTop,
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
              if (showAxis)
                Positioned(
                  left: 0,
                  top: chartTop,
                  width: axisWidth - 4,
                  bottom: 0,
                  child: _SparklineAxisLabels(min: chartMin, max: chartMax),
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
    final value = sample?.value;
    final warningAt = _number(contextData.item.settings['statusWarningAt'], 80);
    final criticalAt = _number(
      contextData.item.settings['statusCriticalAt'],
      95,
    );
    final usable = sample?.isUsable == true && value != null && value.isFinite;
    final critical = usable && value >= criticalAt;
    final warning = usable && value >= warningAt;
    final color = !usable
        ? theme.colorScheme.outline
        : critical
        ? contextData.styleColor(context, 'critical', theme.colorScheme.error)
        : warning
        ? contextData.styleColor(context, 'warning', theme.colorScheme.tertiary)
        : contextData.styleColor(context, 'value', theme.colorScheme.primary);
    final statusText = !usable
        ? contextData.l10n.dataUnavailable
        : critical
        ? (contextData.item.settings['statusCriticalText'] as String? ??
              'Critical')
        : warning
        ? (contextData.item.settings['statusWarningText'] as String? ??
              'Warning')
        : (contextData.item.settings['statusNormalText'] as String? ?? 'OK');
    return _WidgetSurface(
      contextData: contextData,
      alerting: critical,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxHeight < 34 || constraints.maxWidth < 110;
          return Row(
            children: <Widget>[
              Icon(Icons.circle, size: compact ? 9 : 12, color: color),
              SizedBox(width: compact ? 4 : 8),
              if (contextData.showName && !compact)
                Expanded(
                  child: Text(
                    contextData.labelFor(
                      fallback: contextData.l10n.widgetStatusBadge,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: contextData.labelColor(context),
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
                      statusText,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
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
    // Navigation needs no data binding: the rows are driven purely by the
    // feature toggles until a navigation provider supplies real values.
    final rows = <MapEntry<String, String>>[
      if (contextData.settingBool('showRouteSteps'))
        MapEntry('--', contextData.l10n.nextTurn),
      if (contextData.settingBool('showNextTurnDistance'))
        MapEntry('--', contextData.l10n.turnDistance),
      if (contextData.settingBool('showRemainingTime'))
        MapEntry('--', contextData.l10n.timeRemaining),
      if (contextData.settingBool('showRemainingDistance'))
        MapEntry('--', contextData.l10n.distanceRemaining),
    ];
    return _WidgetSurface(
      contextData: contextData,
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
            child: rows.isEmpty
                ? Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      contextData.l10n.navigationUnavailable,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                // Show as many rows as the available height allows so tiny
                // widgets never overflow.
                : LayoutBuilder(
                    builder: (context, inner) {
                      final capacity = math.max(
                        1,
                        (inner.maxHeight / 16).floor(),
                      );
                      final visible = rows.take(capacity).toList(
                        growable: false,
                      );
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          for (final row in visible)
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    row.value,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Text(
                                  row.key,
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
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
    // Trip summary aggregates the current session: values appear once the
    // recording pipeline is wired; the rows respect the feature toggles.
    final rows = <MapEntry<String, String>>[
      if (contextData.settingBool('showDuration'))
        MapEntry('--', contextData.l10n.tripDuration),
      if (contextData.settingBool('showDistance'))
        MapEntry('--', contextData.l10n.tripDistance),
      if (contextData.settingBool('showAverageSpeed'))
        MapEntry('--', contextData.l10n.averageSpeed),
      if (contextData.settingBool('showMaximumSpeed'))
        MapEntry('--', contextData.l10n.maximumSpeed),
      if (contextData.settingBool('showSampleCount'))
        MapEntry('--', contextData.l10n.sampleCount),
    ];
    return _WidgetSurface(
      contextData: contextData,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.route, color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  contextData.labelFor(
                    fallback: contextData.l10n.widgetTripSummary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
          Expanded(
            child: rows.isEmpty
                ? Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      contextData.l10n.waitingForTelemetry,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                // Show as many rows as the available height allows so tiny
                // widgets never overflow.
                : LayoutBuilder(
                    builder: (context, inner) {
                      final capacity = math.max(
                        1,
                        (inner.maxHeight / 16).floor(),
                      );
                      final visible = rows.take(capacity).toList(
                        growable: false,
                      );
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          for (final row in visible)
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    row.value,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Text(
                                  row.key,
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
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
      contextData: contextData,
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
      contextData: contextData,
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
      contextData: contextData,
      child: switch (templateId) {
        'audi_sport' => _AudiSportCluster(contextData: contextData),
        'twin_dial' => _TwinDialCluster(contextData: contextData),
        'digital_dash' => _DigitalDashCluster(contextData: contextData),
        _ => _ClassicQuadCluster(contextData: contextData),
      },
    );
  }
}

Map<String, dynamic> _clusterSlotDefaults(String slot) {
  return switch (slot) {
    'rpm' => <String, dynamic>{
      'min': 0.0,
      'max': 8000.0,
      'showName': true,
      'showValue': true,
      'showUnit': true,
    },
    'speed' => <String, dynamic>{
      'min': 0.0,
      'max': 240.0,
      'showName': true,
      'showValue': true,
      'showUnit': true,
    },
    'coolant' => <String, dynamic>{
      'min': 40.0,
      'max': 130.0,
      'showName': true,
      'showValue': true,
      'showUnit': true,
    },
    'load' => <String, dynamic>{
      'min': 0.0,
      'max': 100.0,
      'showName': true,
      'showValue': true,
      'showUnit': true,
    },
    _ => <String, dynamic>{
      'min': 0.0,
      'max': 16.0,
      'showName': false,
      'showValue': true,
      'showUnit': true,
    },
  };
}

Map<String, dynamic> _clusterSlot(
  DashboardWidgetContext contextData,
  String slot,
) => <String, dynamic>{
  ..._clusterSlotDefaults(slot),
  ...contextData.slotSettings(slot),
};

class _ClassicQuadCluster extends StatelessWidget {
  const _ClassicQuadCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final rpmConfig = _clusterSlot(contextData, 'rpm');
    final speedConfig = _clusterSlot(contextData, 'speed');
    final coolantConfig = _clusterSlot(contextData, 'coolant');
    final loadConfig = _clusterSlot(contextData, 'load');
    final centerConfig = _clusterSlot(contextData, 'center');
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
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
              label: contextData.labelFor(
                slot: 'rpm',
                fallback: contextData.l10n.engineRpm,
              ),
              value: rpm?.value,
              unit: contextData.unitFor('rpm'),
              min: _number(rpmConfig['min'], 0),
              max: _number(rpmConfig['max'], 8000),
              color: contextData.valueColor(
                context,
                rpm?.value,
                _number(rpmConfig['min'], 0),
                _number(rpmConfig['max'], 8000),
              ),
              showName: rpmConfig['showName'] == true,
              showValue: rpmConfig['showValue'] == true,
              showUnit: rpmConfig['showUnit'] == true,
            ),
          ),
          Positioned(
            right: 0,
            top: constraints.maxHeight * 0.12,
            width: constraints.maxWidth * 0.42,
            height: constraints.maxHeight * 0.82,
            child: _ClusterDial(
              label: contextData.labelFor(
                slot: 'speed',
                fallback: contextData.l10n.vehicleSpeed,
              ),
              value: speed?.value,
              unit: contextData.unitFor('speed'),
              min: _number(speedConfig['min'], 0),
              max: _number(speedConfig['max'], 240),
              color: contextData.valueColor(
                context,
                speed?.value,
                _number(speedConfig['min'], 0),
                _number(speedConfig['max'], 240),
              ),
              showName: speedConfig['showName'] == true,
              showValue: speedConfig['showValue'] == true,
              showUnit: speedConfig['showUnit'] == true,
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: contextData.labelFor(
                slot: 'coolant',
                fallback: contextData.l10n.coolantTemperature,
              ),
              value: coolant?.value,
              unit: contextData.unitFor('coolant'),
              min: _number(coolantConfig['min'], 40),
              max: _number(coolantConfig['max'], 130),
              color: contextData.valueColor(
                context,
                coolant?.value,
                _number(coolantConfig['min'], 40),
                _number(coolantConfig['max'], 130),
              ),
              compact: true,
              showName: coolantConfig['showName'] == true,
              showValue: coolantConfig['showValue'] == true,
              showUnit: coolantConfig['showUnit'] == true,
            ),
          ),
          Positioned(
            right: constraints.maxWidth * 0.35,
            top: 0,
            width: constraints.maxWidth * 0.14,
            height: constraints.maxHeight * 0.38,
            child: _ClusterDial(
              label: contextData.labelFor(
                slot: 'load',
                fallback: contextData.l10n.engineLoad,
              ),
              value: load?.value,
              unit: contextData.unitFor('load'),
              min: _number(loadConfig['min'], 0),
              max: _number(loadConfig['max'], 100),
              color: contextData.valueColor(
                context,
                load?.value,
                _number(loadConfig['min'], 0),
                _number(loadConfig['max'], 100),
              ),
              compact: true,
              showName: loadConfig['showName'] == true,
              showValue: loadConfig['showValue'] == true,
              showUnit: loadConfig['showUnit'] == true,
            ),
          ),
          Positioned(
            left: constraints.maxWidth * 0.38,
            top: constraints.maxHeight * 0.42,
            width: constraints.maxWidth * 0.24,
            height: constraints.maxHeight * 0.42,
            child: _ClusterReading(
              label: contextData.labelFor(
                slot: 'center',
                fallback: contextData.l10n.batteryVoltage,
              ),
              value: center?.value,
              unit: contextData.unitFor('center'),
              color: contextData.valueColor(
                context,
                center?.value,
                _number(centerConfig['min'], 0),
                _number(centerConfig['max'], 16),
              ),
              showName: centerConfig['showName'] == true,
              showValue: centerConfig['showValue'] == true,
              showUnit: centerConfig['showUnit'] == true,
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
    final rpmConfig = _clusterSlot(contextData, 'rpm');
    final speedConfig = _clusterSlot(contextData, 'speed');
    final coolantConfig = _clusterSlot(contextData, 'coolant');
    final loadConfig = _clusterSlot(contextData, 'load');
    final centerConfig = _clusterSlot(contextData, 'center');
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
    final rpmMin = _number(rpmConfig['min'], 0);
    final rpmMax = _number(rpmConfig['max'], 8000);
    final speedMin = _number(speedConfig['min'], 0);
    final speedMax = _number(speedConfig['max'], 240);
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
              progress: _progress(rpm?.value, rpmMin, rpmMax),
              color: contextData.valueColor(
                context,
                rpm?.value,
                rpmMin,
                rpmMax,
              ),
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
              progress: _progress(speed?.value, speedMin, speedMax),
              color: contextData.valueColor(
                context,
                speed?.value,
                speedMin,
                speedMax,
              ),
              mirror: true,
            ),
          ),
        ),
        // Center column: auxiliary coolant/load mini bars above the main
        // reading so the Audi-style cluster carries real secondary info
        // instead of a lonely voltage number. The fixed logical width plus
        // the outer FittedBox keeps the block stable across sizes.
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 52),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 180,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (coolantConfig['showValue'] == true)
                      _MiniBar(
                        label: contextData.labelFor(
                          slot: 'coolant',
                          fallback: contextData.l10n.coolantTemperature,
                        ),
                        value: coolant?.value,
                        unit: contextData.unitFor('coolant'),
                        min: _number(coolantConfig['min'], 40),
                        max: _number(coolantConfig['max'], 130),
                        color: contextData.valueColor(
                          context,
                          coolant?.value,
                          _number(coolantConfig['min'], 40),
                          _number(coolantConfig['max'], 130),
                        ),
                        showLabel: coolantConfig['showName'] == true,
                        showUnit: coolantConfig['showUnit'] == true,
                      ),
                    if (loadConfig['showValue'] == true)
                      Padding(
                        padding: EdgeInsets.only(
                          top: coolantConfig['showValue'] == true ? 6 : 0,
                        ),
                        child: _MiniBar(
                          label: contextData.labelFor(
                            slot: 'load',
                            fallback: contextData.l10n.engineLoad,
                          ),
                          value: load?.value,
                          unit: contextData.unitFor('load'),
                          min: _number(loadConfig['min'], 0),
                          max: _number(loadConfig['max'], 100),
                          color: contextData.valueColor(
                            context,
                            load?.value,
                            _number(loadConfig['min'], 0),
                            _number(loadConfig['max'], 100),
                          ),
                          showLabel: loadConfig['showName'] == true,
                          showUnit: loadConfig['showUnit'] == true,
                        ),
                      ),
                    if (centerConfig['showValue'] == true)
                      Padding(
                        padding: EdgeInsets.only(
                          top: coolantConfig['showValue'] == true ||
                                  loadConfig['showValue'] == true
                              ? 6
                              : 0,
                        ),
                        child: _ClusterReading(
                          label: contextData.labelFor(
                            slot: 'center',
                            fallback: contextData.l10n.batteryVoltage,
                          ),
                          value: center?.value,
                          unit: contextData.unitFor('center'),
                          color: contextData.valueColor(
                            context,
                            center?.value,
                            _number(centerConfig['min'], 0),
                            _number(centerConfig['max'], 16),
                          ),
                          showName: centerConfig['showName'] == true,
                          showValue: centerConfig['showValue'] == true,
                          showUnit: centerConfig['showUnit'] == true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (rpmConfig['showValue'] == true && rpm?.value != null)
          Positioned(
            left: 48,
            bottom: 8,
            child: _ClusterEdgeValue(
              value: rpm!.value!,
              unit: contextData.unitFor('rpm'),
              color: contextData.valueColor(context, rpm.value, rpmMin, rpmMax),
              alignment: Alignment.bottomLeft,
            ),
          ),
        if (speedConfig['showValue'] == true && speed?.value != null)
          Positioned(
            right: 48,
            bottom: 8,
            child: _ClusterEdgeValue(
              value: speed!.value!,
              unit: contextData.unitFor('speed'),
              color: contextData.valueColor(
                context,
                speed.value,
                speedMin,
                speedMax,
              ),
              alignment: Alignment.bottomRight,
            ),
          ),
        if (rpmConfig['showName'] == true)
          Positioned(
            left: 48,
            top: 8,
            child: Text(
              contextData.labelFor(
                slot: 'rpm',
                fallback: contextData.l10n.engineRpm,
              ),
              style: theme.textTheme.labelSmall,
            ),
          ),
        if (speedConfig['showName'] == true)
          Positioned(
            right: 48,
            top: 8,
            child: Text(
              contextData.labelFor(
                slot: 'speed',
                fallback: contextData.l10n.vehicleSpeed,
              ),
              style: theme.textTheme.labelSmall,
            ),
          ),
      ],
    );
  }
}

/// Compact labelled progress row used inside cluster templates. The fixed
/// logical width lets the host FittedBox scale the whole block uniformly.
class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.label,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.color,
    this.showLabel = true,
    this.showUnit = true,
  });

  final String label;
  final double? value;
  final String unit;
  final double min;
  final double max;
  final Color color;
  final bool showLabel;
  final bool showUnit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalized = _progress(value, min, max);
    final valueText = value == null
        ? '--'
        : value!.toStringAsFixed(0) +
              (showUnit && unit.trim().isNotEmpty ? ' ${unit.trim()}' : '');
    return SizedBox(
      width: 170,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (showLabel)
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                const Spacer(),
              Text(
                valueText,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 5,
            child: CustomPaint(
              painter: _BarPainter(
                progress: normalized,
                color: color,
                trackColor: theme.colorScheme.surfaceContainerLow,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin vertical gauge column used by the digital cockpit template.
class _VerticalMiniBar extends StatelessWidget {
  const _VerticalMiniBar({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 18,
      child: CustomPaint(
        painter: _BarPainter(
          progress: progress,
          color: color,
          trackColor: theme.colorScheme.surfaceContainerLow,
          vertical: true,
        ),
      ),
    );
  }
}

/// Twin full-round dials inspired by classic BMW/Mercedes clusters, with a
/// shared auxiliary column in the middle.
class _TwinDialCluster extends StatelessWidget {
  const _TwinDialCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final rpmConfig = _clusterSlot(contextData, 'rpm');
    final speedConfig = _clusterSlot(contextData, 'speed');
    final coolantConfig = _clusterSlot(contextData, 'coolant');
    final loadConfig = _clusterSlot(contextData, 'load');
    final centerConfig = _clusterSlot(contextData, 'center');
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
    return LayoutBuilder(
      builder: (context, constraints) {
        final dialSize = math.min(
          constraints.maxHeight * 0.94,
          constraints.maxWidth * 0.42,
        );
        Widget dial({
          required String slot,
          required String fallback,
          required double? value,
          required Map<String, dynamic> config,
          required double defaultMin,
          required double defaultMax,
        }) {
          final min = _number(config['min'], defaultMin);
          final max = _number(config['max'], defaultMax);
          return SizedBox(
            width: dialSize,
            height: dialSize,
            child: _ClusterDial(
              label: contextData.labelFor(
                slot: slot,
                fallback: fallback,
              ),
              value: value,
              unit: contextData.unitFor(slot),
              min: min,
              max: max,
              color: contextData.valueColor(context, value, min, max),
              showName: config['showName'] == true,
              showValue: config['showValue'] == true,
              showUnit: config['showUnit'] == true,
            ),
          );
        }

        return Row(
          children: <Widget>[
            dial(
              slot: 'rpm',
              fallback: contextData.l10n.engineRpm,
              value: rpm?.value,
              config: rpmConfig,
              defaultMin: 0,
              defaultMax: 8000,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 180,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (coolantConfig['showValue'] == true)
                          _MiniBar(
                            label: contextData.labelFor(
                              slot: 'coolant',
                              fallback: contextData.l10n.coolantTemperature,
                            ),
                            value: coolant?.value,
                            unit: contextData.unitFor('coolant'),
                            min: _number(coolantConfig['min'], 40),
                            max: _number(coolantConfig['max'], 130),
                            color: contextData.valueColor(
                              context,
                              coolant?.value,
                              _number(coolantConfig['min'], 40),
                              _number(coolantConfig['max'], 130),
                            ),
                            showLabel: coolantConfig['showName'] == true,
                            showUnit: coolantConfig['showUnit'] == true,
                          ),
                        if (loadConfig['showValue'] == true)
                          Padding(
                            padding: EdgeInsets.only(
                              top: coolantConfig['showValue'] == true ? 6 : 0,
                            ),
                            child: _MiniBar(
                              label: contextData.labelFor(
                                slot: 'load',
                                fallback: contextData.l10n.engineLoad,
                              ),
                              value: load?.value,
                              unit: contextData.unitFor('load'),
                              min: _number(loadConfig['min'], 0),
                              max: _number(loadConfig['max'], 100),
                              color: contextData.valueColor(
                                context,
                                load?.value,
                                _number(loadConfig['min'], 0),
                                _number(loadConfig['max'], 100),
                              ),
                              showLabel: loadConfig['showName'] == true,
                              showUnit: loadConfig['showUnit'] == true,
                            ),
                          ),
                        if (centerConfig['showValue'] == true)
                          Padding(
                            padding: EdgeInsets.only(
                              top: coolantConfig['showValue'] == true ||
                                      loadConfig['showValue'] == true
                                  ? 8
                                  : 0,
                            ),
                            child: _ClusterReading(
                              label: contextData.labelFor(
                                slot: 'center',
                                fallback: contextData.l10n.batteryVoltage,
                              ),
                              value: center?.value,
                              unit: contextData.unitFor('center'),
                              color: contextData.valueColor(
                                context,
                                center?.value,
                                _number(centerConfig['min'], 0),
                                _number(centerConfig['max'], 16),
                              ),
                              showName: centerConfig['showName'] == true,
                              showValue: centerConfig['showValue'] == true,
                              showUnit: centerConfig['showUnit'] == true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            dial(
              slot: 'speed',
              fallback: contextData.l10n.vehicleSpeed,
              value: speed?.value,
              config: speedConfig,
              defaultMin: 0,
              defaultMax: 240,
            ),
          ],
        );
      },
    );
  }
}

/// Digital cockpit inspired by Tesla / VW ID clusters: a huge central speed
/// reading flanked by two slim vertical gauges and a bottom status strip.
class _DigitalDashCluster extends StatelessWidget {
  const _DigitalDashCluster({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rpmConfig = _clusterSlot(contextData, 'rpm');
    final speedConfig = _clusterSlot(contextData, 'speed');
    final coolantConfig = _clusterSlot(contextData, 'coolant');
    final loadConfig = _clusterSlot(contextData, 'load');
    final centerConfig = _clusterSlot(contextData, 'center');
    final rpm = contextData.sampleFor('rpm');
    final speed = contextData.sampleFor('speed');
    final coolant = contextData.sampleFor('coolant');
    final load = contextData.sampleFor('load');
    final center = contextData.sampleFor('center');
    final rpmMin = _number(rpmConfig['min'], 0);
    final rpmMax = _number(rpmConfig['max'], 8000);
    final loadMin = _number(loadConfig['min'], 0);
    final loadMax = _number(loadConfig['max'], 100);
    final speedMin = _number(speedConfig['min'], 0);
    final speedMax = _number(speedConfig['max'], 240);
    final speedColor = contextData.valueColor(
      context,
      speed?.value,
      speedMin,
      speedMax,
    );
    String chip(String label, double? value, String unit, bool showValue) {
      if (!showValue) return '';
      final text = value == null
          ? '--'
          : value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1);
      final suffix = unit.trim().isEmpty ? '' : ' ${unit.trim()}';
      return '$label $text$suffix';
    }

    final chips = <String>[
      chip(
        contextData.labelFor(
          slot: 'coolant',
          fallback: contextData.l10n.coolantTemperature,
        ),
        coolant?.value,
        contextData.unitFor('coolant'),
        coolantConfig['showValue'] == true,
      ),
      chip(
        contextData.labelFor(
          slot: 'center',
          fallback: contextData.l10n.batteryVoltage,
        ),
        center?.value,
        contextData.unitFor('center'),
        centerConfig['showValue'] == true,
      ),
    ].where((text) => text.isNotEmpty).toList(growable: false);
    return Column(
      children: <Widget>[
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _VerticalMiniBar(
                  progress: _progress(rpm?.value, rpmMin, rpmMax),
                  color: contextData.valueColor(
                    context,
                    rpm?.value,
                    rpmMin,
                    rpmMax,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (speedConfig['showName'] == true)
                      Text(
                        contextData.labelFor(
                          slot: 'speed',
                          fallback: contextData.l10n.vehicleSpeed,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          letterSpacing: 2,
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        speed?.value == null
                            ? '--'
                            : speed!.value!.toStringAsFixed(0),
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: speedColor,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2,
                        ),
                      ),
                    ),
                    if (speedConfig['showUnit'] == true)
                      Text(
                        contextData.unitFor('speed'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          letterSpacing: 2,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _VerticalMiniBar(
                  progress: _progress(load?.value, loadMin, loadMax),
                  color: contextData.valueColor(
                    context,
                    load?.value,
                    loadMin,
                    loadMax,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: chips
                  .map(
                    (text) => Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
      ],
    );
  }
}

double _progress(double? value, double min, double max) {
  if (value == null || !value.isFinite) return 0;
  return ((value - min) / math.max(0.0001, max - min)).clamp(0.0, 1.0);
}

class _ClusterReading extends StatelessWidget {
  const _ClusterReading({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.showName,
    required this.showValue,
    required this.showUnit,
  });

  final String label;
  final double? value;
  final String unit;
  final Color color;
  final bool showName;
  final bool showValue;
  final bool showUnit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showName) Text(label, style: theme.textTheme.labelSmall),
          if (showValue)
            Text(
              value?.toStringAsFixed(1) ?? '--',
              style: theme.textTheme.displaySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          if (showUnit && unit.isNotEmpty)
            Text(unit, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _ClusterEdgeValue extends StatelessWidget {
  const _ClusterEdgeValue({
    required this.value,
    required this.unit,
    required this.color,
    required this.alignment,
  });

  final double value;
  final String unit;
  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: Text(
      '${value.toStringAsFixed(0)} ${unit.trim()}',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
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
    this.showName = true,
    this.showValue = true,
    this.showUnit = true,
  });

  final String label;
  final double? value;
  final String unit;
  final double min;
  final double max;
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
          painter: _GaugePainter(
            value: value,
            min: min,
            max: max,
            color: color,
            trackColor: theme.colorScheme.surfaceContainerLow,
            warningColor: theme.colorScheme.error,
            redline: null,
            semi: false,
            showTicks: true,
            tickColor: theme.colorScheme.onSurfaceVariant,
            needleStyle: 'outer',
          ),
        ),
        // Keep the dial reading inside the needle-free inner zone.
        Center(
          child: LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              width: math.max(1, constraints.maxWidth * 0.52),
              height: math.max(1, constraints.maxHeight * 0.42),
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
                    if (!compact && showUnit && unit.isNotEmpty)
                      Text(unit, style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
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
      contextData: contextData,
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
    this.showTicks = true,
    this.needleStyle = 'outer',
    required this.tickColor,
  });

  final double? value;
  final double min;
  final double max;
  final Color color;
  final Color trackColor;
  final Color warningColor;
  final double? redline;
  final bool semi;
  final bool showTicks;
  final String needleStyle;

  /// High-contrast color for tick marks and tick labels. Must not reuse the
  /// track color: on dark surfaces the track is intentionally dim, which made
  /// tick numbers unreadable.
  final Color tickColor;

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
    if (showTicks && radius >= 24) {
      final tickRange = max - min;
      for (var index = 0; index <= 10; index++) {
        final angle = start + sweep * index / 10;
        final direction = Offset(math.cos(angle), math.sin(angle));
        final major = index % 2 == 0;
        final innerRadius = radius - (major ? 10.0 : 6.0);
        canvas.drawLine(
          center + direction * innerRadius,
          center + direction * (radius - 1),
          Paint()
            ..color = tickColor.withAlpha(major ? 200 : 140)
            ..strokeWidth = major ? 1.8 : 1.0,
        );
        if (major && radius >= 48) {
          final label = TextPainter(
            text: TextSpan(
              text: _formatGaugeTick(min + tickRange * index / 10),
              style: TextStyle(
                color: tickColor.withAlpha(235),
                fontSize: math.max(7, math.min(10, radius / 9)),
                fontWeight: FontWeight.w600,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: 28);
          final labelOffset =
              center +
              direction * (radius - 18) -
              Offset(label.width / 2, label.height / 2);
          label.paint(canvas, labelOffset);
        }
      }
    }
    final normalized = value == null
        ? 0.0
        : ((value! - min) / math.max(0.0001, max - min)).clamp(0.0, 1.0);
    if (redline != null) {
      final redlineProgress = ((redline! - min) / math.max(0.0001, max - min))
          .clamp(0.0, 1.0);
      if (redlineProgress < 1) {
        // Classic red zone: the arc from the redline value up to the maximum.
        canvas.drawArc(
          rect,
          start + sweep * redlineProgress,
          sweep * (1 - redlineProgress),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.butt
            ..strokeWidth = track.strokeWidth
            ..color = warningColor.withAlpha(220),
        );
      }
    }
    if (value != null) {
      final progress = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = track.strokeWidth
        ..color = color;
      canvas.drawArc(rect, start, sweep * normalized, false, progress);
      final angle = start + sweep * normalized;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final needle = Paint()
        ..color = color
        ..strokeWidth = math.max(2, radius * 0.03)
        ..strokeCap = StrokeCap.round;
      if (needleStyle == 'center') {
        // Full needle from the hub, like a traditional cluster.
        canvas.drawLine(
          center + direction * (radius * 0.1),
          center + direction * radius * 0.78,
          needle,
        );
        canvas.drawCircle(center, math.max(2, radius * 0.055), needle);
        canvas.drawCircle(
          center,
          math.max(1, radius * 0.02),
          Paint()..color = trackColor,
        );
      } else {
        // Outer band needle: only the outer half, so the center reading is
        // never covered.
        canvas.drawLine(
          center + direction * radius * 0.55,
          center + direction * radius * 0.88,
          needle,
        );
        canvas.drawCircle(
          center + direction * radius * 0.55,
          math.max(1.2, radius * 0.018),
          needle,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.tickColor != tickColor ||
        oldDelegate.redline != redline ||
        oldDelegate.semi != semi ||
        oldDelegate.showTicks != showTicks ||
        oldDelegate.needleStyle != needleStyle;
  }
}

String _formatGaugeTick(double value) {
  if (value.abs() >= 1000) return value.toStringAsFixed(0);
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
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

class _SparklineAxisLabels extends StatelessWidget {
  const _SparklineAxisLabels({required this.min, required this.max});

  final double min;
  final double max;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontSize: 8,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final middle = min + (max - min) / 2;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        _axisText(_formatChartTick(max), style),
        _axisText(_formatChartTick(middle), style),
        _axisText(_formatChartTick(min), style),
      ],
    );
  }

  Widget _axisText(String text, TextStyle? style) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerRight,
    child: Text(text, maxLines: 1, style: style),
  );
}

String _formatChartTick(double value) {
  if (value.abs() >= 1000) return value.toStringAsFixed(0);
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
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
