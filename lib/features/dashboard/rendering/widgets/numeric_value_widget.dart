import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class NumericValueWidget extends StatelessWidget {
  const NumericValueWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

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
    final alignment = switch (contextData.item.settings['align'] as String?) {
      'center' => Alignment.center,
      'right' => Alignment.centerRight,
      _ => Alignment.centerLeft,
    };
    final crossAxis = switch (alignment) {
      Alignment.center => CrossAxisAlignment.center,
      Alignment.centerRight => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.start,
    };

    return DashboardWidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      qualityLabel: contextData.qualityBadgeFor(sample),
      semanticLabel: contextData.semanticDescription(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showName = contextData.showName && constraints.maxHeight >= 28;
          final showUnit =
              contextData.showUnit &&
              unit.isNotEmpty &&
              constraints.maxHeight >= 34;
          return Column(
            crossAxisAlignment: crossAxis,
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
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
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
