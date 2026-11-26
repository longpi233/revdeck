import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class BarWidget extends StatelessWidget {
  const BarWidget({
    required this.contextData,
    this.vertical = false,
    super.key,
  });

  final DashboardWidgetContext contextData;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final sample = contextData.sampleFor('value');
    final value = sample?.value;
    final min = contextData.resolvedMin();
    final max = contextData.resolvedMax();
    final span = math.max(0.0001, max - min);
    final color = contextData.valueColor(
      context,
      value,
      min,
      max,
      quality: sample?.quality,
    );
    final precision = contextData.resolvedPrecision();
    final unit = contextData.unitFor('value');
    final normalized = value == null
        ? 0.0
        : ((value - min) / span).clamp(0.0, 1.0);
    final warningAt = contextData.styleDoubleOrNull('warningAt');
    final criticalAt = contextData.styleDoubleOrNull('criticalAt');
    final warningProgress = warningAt == null ? null : (warningAt - min) / span;
    final criticalProgress = criticalAt == null
        ? null
        : (criticalAt - min) / span;
    final reading = value == null
        ? '--'
        : '${value.toStringAsFixed(precision)}${contextData.showUnit && unit.isNotEmpty ? ' $unit' : ''}';

    return DashboardWidgetSurface(
      alerting: contextData.isAlerting(value, min, max),
      qualityLabel: contextData.qualityBadgeFor(sample),
      semanticLabel: contextData.semanticDescription(),
      child: LayoutBuilder(
        builder: (context, constraints) => vertical
            ? _buildVertical(
                context,
                constraints,
                normalized.toDouble(),
                color,
                reading,
                warningProgress,
                criticalProgress,
              )
            : _buildHorizontal(
                context,
                constraints,
                normalized.toDouble(),
                color,
                reading,
                warningProgress,
                criticalProgress,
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
    double? warningProgress,
    double? criticalProgress,
  ) {
    final theme = Theme.of(context);
    final painter = BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
      warningProgress: warningProgress,
      criticalProgress: criticalProgress,
      warningColor: theme.colorScheme.tertiary,
      criticalColor: theme.colorScheme.error,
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
    double? warningProgress,
    double? criticalProgress,
  ) {
    final theme = Theme.of(context);
    final painter = BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
      vertical: true,
      warningProgress: warningProgress,
      criticalProgress: criticalProgress,
      warningColor: theme.colorScheme.tertiary,
      criticalColor: theme.colorScheme.error,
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
