import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/gauge_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class GaugeWidget extends StatelessWidget {
  const GaugeWidget({required this.contextData, this.semi = false, super.key});

  final DashboardWidgetContext contextData;
  final bool semi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = contextData.resolvedMin();
    final max = contextData.resolvedMax();
    final color = contextData.valueColor(
      context,
      value,
      min,
      max,
      quality: sample?.quality,
    );
    final precision = contextData.resolvedPrecision();
    final unit = contextData.unitFor('value');

    return DashboardWidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      qualityLabel: contextData.qualityBadgeFor(sample),
      semanticLabel: contextData.semanticDescription(),
      child: Stack(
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
              redline: contextData.settingDoubleOrNull('redline'),
              semi: semi,
              tickColor: theme.colorScheme.onSurfaceVariant,
              precision: precision,
              showTicks: contextData.settingBool('showTicks'),
              needleStyle:
                  contextData.item.settings['needleStyle'] as String? ??
                  'outer',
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
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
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
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (contextData.showUnit && unit.isNotEmpty && !compact)
                    Text(
                      unit,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
