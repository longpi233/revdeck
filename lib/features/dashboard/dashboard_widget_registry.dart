import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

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

  double? valueFor(String slot) => sampleFor(slot)?.value;

  List<double> historyForSlot(String slot) => historyFor(signalIdFor(slot));

  String labelFor({String? fallback}) {
    final key = item.settings['labelKey'] as String?;
    return switch (key) {
      'engineRpm' => l10n.engineRpm,
      'vehicleSpeed' => l10n.vehicleSpeed,
      'coolantTemperature' => l10n.coolantTemperature,
      'engineLoad' => l10n.engineLoad,
      'intakeAirTemperature' => l10n.intakeAirTemperature,
      'batteryVoltage' => l10n.batteryVoltage,
      'navigation' => l10n.navigation,
      _ => fallback ?? item.type,
    };
  }
}

class DashboardWidgetRegistry {
  const DashboardWidgetRegistry();

  Widget build(BuildContext context, DashboardWidgetContext widgetContext) {
    final type = widgetContext.item.type;
    return switch (type) {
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
      'container' || 'composite_gauge' => _CompositeWidget(
        contextData: widgetContext,
        registry: this,
      ),
      _ => _UnknownWidget(contextData: widgetContext),
    };
  }
}

class _WidgetSurface extends StatelessWidget {
  const _WidgetSurface({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color:
            color ?? theme.colorScheme.surfaceContainerHighest.withAlpha(220),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(8),
      child: child,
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
    final color = _valueColor(context, value, min, max, contextData.item.style);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit =
        contextData.item.settings['unit'] as String? ?? sample?.unit ?? '';
    return _WidgetSurface(
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              contextData.labelFor(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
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
            ),
            Text(
              unit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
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
    final color = _valueColor(context, value, min, max, contextData.item.style);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit =
        contextData.item.settings['unit'] as String? ?? sample?.unit ?? '';
    final redline = _numberOrNull(contextData.item.settings['redline']);
    return _WidgetSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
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
                  redline: redline,
                  semi: semi,
                ),
              ),
              Column(
                mainAxisAlignment: semi
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    contextData.labelFor(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value == null ? '--' : value.toStringAsFixed(precision),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(unit, style: theme.textTheme.bodySmall),
                ],
              ),
            ],
          );
        },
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
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = _number(contextData.item.settings['min'], 0);
    final max = _number(contextData.item.settings['max'], 100);
    final color = _valueColor(context, value, min, max, contextData.item.style);
    final precision = _integer(contextData.item.settings['precision'], 0);
    final unit =
        contextData.item.settings['unit'] as String? ?? sample?.unit ?? '';
    final normalized = value == null
        ? 0.0
        : ((value - min) / math.max(0.0001, max - min)).clamp(0.0, 1.0);
    final label = Text(
      contextData.labelFor(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelLarge,
    );
    final reading = Text(
      value == null ? '--' : '${value.toStringAsFixed(precision)} $unit',
      style: theme.textTheme.bodySmall?.copyWith(color: color),
    );
    return _WidgetSurface(
      child: vertical
          ? Column(
              children: <Widget>[
                label,
                const SizedBox(height: 8),
                Expanded(
                  child: CustomPaint(
                    painter: _BarPainter(
                      progress: normalized.toDouble(),
                      color: color,
                      trackColor: theme.colorScheme.surfaceContainerLow,
                      vertical: true,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                reading,
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 44;
                final bar = SizedBox(
                  height: compact ? 12 : 18,
                  child: CustomPaint(
                    painter: _BarPainter(
                      progress: normalized.toDouble(),
                      color: color,
                      trackColor: theme.colorScheme.surfaceContainerLow,
                    ),
                  ),
                );
                if (compact) return bar;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: label),
                        reading,
                      ],
                    ),
                    const Spacer(),
                    bar,
                  ],
                );
              },
            ),
    );
  }
}

class _SparklineWidget extends StatelessWidget {
  const _SparklineWidget({required this.contextData});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final values = contextData.historyForSlot('value');
    final sample = contextData.sampleFor('value');
    final min = _number(contextData.item.settings['min'], 0);
    final max = _number(contextData.item.settings['max'], 100);
    final color = _valueColor(
      context,
      sample?.value,
      min,
      max,
      contextData.item.style,
    );
    return _WidgetSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(contextData.labelFor(), style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Expanded(
            child: CustomPaint(
              painter: _SparklinePainter(
                values: values,
                min: min,
                max: max,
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
          Expanded(child: Text(contextData.labelFor(fallback: 'Status'))),
          Text(sample?.quality.name ?? 'no data'),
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
                  contextData.l10n.navigation,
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
                  contextData.l10n.recordings,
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
  const _CompositeWidget({required this.contextData, required this.registry});

  final DashboardWidgetContext contextData;
  final DashboardWidgetRegistry registry;

  @override
  Widget build(BuildContext context) {
    if (contextData.item.children.isEmpty) {
      return _UnknownWidget(
        contextData: contextData,
        message: 'Composite has no children',
      );
    }
    return _WidgetSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            fit: StackFit.expand,
            children: contextData.item.children
                .map((child) {
                  final local = child.rect;
                  final left = constraints.maxWidth * local.x / 100;
                  final top = constraints.maxHeight * local.y / 100;
                  final width = constraints.maxWidth * local.w / 100;
                  final height = constraints.maxHeight * local.h / 100;
                  final childContext = DashboardWidgetContext(
                    item: child,
                    telemetry: contextData.telemetry,
                    historyFor: contextData.historyFor,
                    l10n: contextData.l10n,
                  );
                  return Positioned(
                    left: left,
                    top: top,
                    width: width,
                    height: height,
                    child: registry.build(context, childContext),
                  );
                })
                .toList(growable: false),
          );
        },
      ),
    );
  }
}

class _UnknownWidget extends StatelessWidget {
  const _UnknownWidget({required this.contextData, this.message});

  final DashboardWidgetContext contextData;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _WidgetSurface(
      color: theme.colorScheme.errorContainer.withAlpha(180),
      child: Center(
        child: Text(
          message ?? 'Unknown widget: ${contextData.item.type}',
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
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.max(0.0, math.min(size.width, size.height) / 2 - 14);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = semi ? math.pi : math.pi * 0.75;
    final sweep = semi ? math.pi : math.pi * 1.5;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(5, radius * 0.10)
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
    }
    if (redline != null) {
      final redlineProgress = ((redline! - min) / math.max(0.0001, max - min))
          .clamp(0.0, 1.0);
      final mark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = warningColor;
      canvas.drawArc(
        rect,
        start + sweep * redlineProgress - 0.015,
        0.03,
        false,
        mark,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.color != color ||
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
    final track = Paint()..color = trackColor;
    final fill = Paint()..color = color;
    final trackRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(trackRect, track);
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
    canvas.drawRect(fillRect, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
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
    final baseline = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      baseline,
    );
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
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.min != min ||
      oldDelegate.max != max;
}

double _number(Object? value, double fallback) =>
    value is num ? value.toDouble() : fallback;

double? _numberOrNull(Object? value) => value is num ? value.toDouble() : null;

int _integer(Object? value, int fallback) =>
    value is num ? value.toInt().clamp(0, 6) : fallback;

Color _valueColor(
  BuildContext context,
  double? value,
  double min,
  double max,
  Map<String, dynamic> style,
) {
  final theme = Theme.of(context);
  if (value == null) return theme.colorScheme.outline;
  final critical = _numberOrNull(style['criticalAt']);
  final warning = _numberOrNull(style['warningAt']);
  final criticalColor = _parseColor(style['critical'], theme.colorScheme.error);
  final warningColor = _parseColor(
    style['warning'],
    theme.colorScheme.tertiary,
  );
  final accentColor = _parseColor(style['accent'], theme.colorScheme.primary);
  if (critical != null && value >= critical) return criticalColor;
  if (warning != null && value >= warning) return warningColor;
  return accentColor;
}

Color _parseColor(Object? value, Color fallback) {
  if (value is! String) return fallback;
  final normalized = value.replaceFirst('#', '');
  final hex = normalized.length == 6 ? 'FF$normalized' : normalized;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}
