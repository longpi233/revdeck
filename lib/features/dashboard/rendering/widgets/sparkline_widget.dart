import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/sparkline_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class SparklineWidget extends StatelessWidget {
  const SparklineWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = contextData
        .historyForSlot('value')
        .where((v) => v.isFinite)
        .toList(growable: false);
    final sample = contextData.sampleFor('value');
    final configuredMin = contextData.resolvedMin();
    final configuredMax = contextData.resolvedMax();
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
      quality: sample?.quality,
    );
    final precision = contextData.resolvedPrecision();
    final unit = contextData.unitFor('value');
    final valueText = sample?.value == null
        ? '--'
        : '${sample!.value!.toStringAsFixed(precision)}${contextData.showUnit && unit.isNotEmpty ? ' $unit' : ''}';

    return DashboardWidgetSurface(
      alerting: contextData.isAlerting(
        sample?.value,
        configuredMin,
        configuredMax,
      ),
      qualityLabel: contextData.qualityBadgeFor(sample),
      semanticLabel: contextData.semanticDescription(),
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
                  painter: SparklinePainter(
                    values: values,
                    min: chartMin,
                    max: chartMax,
                    color: color,
                    trackColor: theme.colorScheme.onSurfaceVariant,
                    precision: precision,
                    showAxis: contextData.settingBool('showChartAxis'),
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
