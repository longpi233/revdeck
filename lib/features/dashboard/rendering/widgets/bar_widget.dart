import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';

class BarWidget extends StatelessWidget {
  const BarWidget({required this.contextData, this.vertical, super.key});

  final DashboardWidgetContext contextData;
  final bool? vertical;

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
    final alerting = contextData.isAlerting(value, min, max);
    final warningAt = contextData.styleDoubleOrNull('warningAt');
    final criticalAt = contextData.styleDoubleOrNull('criticalAt');
    final isElevatedState =
        alerting ||
        (value != null &&
            ((criticalAt != null && value >= criticalAt) ||
                (warningAt != null && value >= warningAt)));
    final precision = contextData.resolvedPrecision();
    final unit = contextData.unitFor('value');
    final normalized = value == null
        ? 0.0
        : ((value - min) / span).clamp(0.0, 1.0);
    final warningProgress = warningAt == null ? null : (warningAt - min) / span;
    final criticalProgress = criticalAt == null
        ? null
        : (criticalAt - min) / span;
    final reading = value == null
        ? '--'
        : '${value.toStringAsFixed(precision)}${contextData.showUnit && unit.isNotEmpty ? ' $unit' : ''}';
    final orientation = contextData.item.settings['barOrientation'] as String?;

    return DashboardWidgetSurface(
      alerting: alerting,
      qualityLabel: contextData.qualityBadgeFor(sample),
      semanticLabel: contextData.semanticDescription(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isVertical = switch (orientation) {
            'vertical' => true,
            'horizontal' => false,
            _ => vertical ?? (constraints.maxHeight > constraints.maxWidth),
          };
          return isVertical
              ? _buildVertical(
                  context,
                  constraints,
                  normalized.toDouble(),
                  color,
                  reading,
                  isElevatedState,
                  warningProgress,
                  criticalProgress,
                )
              : _buildHorizontal(
                  context,
                  constraints,
                  normalized.toDouble(),
                  color,
                  reading,
                  isElevatedState,
                  warningProgress,
                  criticalProgress,
                );
        },
      ),
    );
  }

  String _formatScaleLabel(double value, double min, double max, int divisions) {
    final digits = scaleTickDecimals(
      min,
      max,
      divisions,
      contextData.resolvedPrecision(),
    );
    return value.toStringAsFixed(digits);
  }

  List<double> _scaleValues(double min, double max, int divisions) {
    return List<double>.generate(
      divisions + 1,
      (index) => min + (max - min) * (index / divisions),
      growable: false,
    );
  }

  Widget _overlayPill(
    BuildContext context,
    Widget child, {
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 4,
      vertical: 1.5,
    ),
  }) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withAlpha(215),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  Widget _buildHorizontal(
    BuildContext context,
    BoxConstraints constraints,
    double progress,
    Color color,
    String reading,
    bool isElevatedState,
    double? warningProgress,
    double? criticalProgress,
  ) {
    final theme = Theme.of(context);
    final showTicks = contextData.settingBool('showTicks');
    final painter = BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
      showTicks: showTicks,
      tickColor: theme.colorScheme.onSurface,
      warningProgress: warningProgress,
      criticalProgress: criticalProgress,
      warningColor: theme.colorScheme.tertiary,
      criticalColor: theme.colorScheme.error,
    );
    if (constraints.maxHeight < 16) {
      return CustomPaint(painter: painter, size: Size.infinite);
    }
    if (constraints.maxHeight < 52) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: painter),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                if (contextData.showName)
                  Flexible(
                    flex: 3,
                    child: _overlayPill(
                      context,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          contextData.labelFor(),
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (contextData.showName && contextData.showValue)
                  const SizedBox(width: 4),
                if (contextData.showValue)
                  Flexible(
                    flex: 2,
                    child: _overlayPill(
                      context,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          reading,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isElevatedState
                                ? color
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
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
    final min = contextData.resolvedMin();
    final max = contextData.resolvedMax();
    final scaleDivisions = constraints.maxWidth >= 150 ? 4 : 2;
    final showScaleNumbers =
        showTicks && constraints.maxHeight >= 66 && constraints.maxWidth >= 80;
    final tickLabels = showScaleNumbers
        ? _scaleValues(min, max, scaleDivisions)
        : const <double>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (contextData.showName)
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      contextData.labelFor(),
                      maxLines: 1,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              )
            else
              const Spacer(),
            if (contextData.showValue) ...<Widget>[
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    reading,
                    maxLines: 1,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isElevatedState
                          ? color
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: math.min(22.0, constraints.maxHeight * 0.42),
              width: double.infinity,
              child: CustomPaint(painter: painter),
            ),
          ),
        ),
        if (showScaleNumbers) ...<Widget>[
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: tickLabels
                .map(
                  (v) => Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatScaleLabel(v, min, max, scaleDivisions),
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ],
    );
  }

  Widget _buildVertical(
    BuildContext context,
    BoxConstraints constraints,
    double progress,
    Color color,
    String reading,
    bool isElevatedState,
    double? warningProgress,
    double? criticalProgress,
  ) {
    final theme = Theme.of(context);
    final showTicks = contextData.settingBool('showTicks');
    final painter = BarPainter(
      progress: progress,
      color: color,
      trackColor: theme.colorScheme.surfaceContainerLow,
      vertical: true,
      showTicks: showTicks,
      tickColor: theme.colorScheme.onSurface,
      warningProgress: warningProgress,
      criticalProgress: criticalProgress,
      warningColor: theme.colorScheme.tertiary,
      criticalColor: theme.colorScheme.error,
    );
    if (constraints.maxWidth < 18 || constraints.maxHeight < 34) {
      return CustomPaint(painter: painter, size: Size.infinite);
    }

    final rotateReading = constraints.maxWidth < 46;
    if (constraints.maxWidth < 56 || constraints.maxHeight < 68) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: painter),
          Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                if (contextData.showName)
                  Flexible(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: _overlayPill(
                        context,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 3,
                        ),
                        RotatedBox(
                          quarterTurns: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              contextData.labelFor(),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (contextData.showName && contextData.showValue)
                  const SizedBox(height: 3),
                if (contextData.showValue)
                  Flexible(
                    flex: 2,
                    child: _overlayPill(
                      context,
                      padding: rotateReading
                          ? const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 2,
                            )
                          : const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1.5,
                            ),
                      rotateReading
                          ? RotatedBox(
                              quarterTurns: 3,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  reading,
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isElevatedState
                                        ? color
                                        : theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                reading,
                                maxLines: 1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isElevatedState
                                      ? color
                                      : theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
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

    final min = contextData.resolvedMin();
    final max = contextData.resolvedMax();
    final showScaleNumbers =
        showTicks && constraints.maxWidth >= 82 && constraints.maxHeight >= 96;
    final scaleDivisions = constraints.maxHeight >= 150 ? 4 : 2;
    final tickLabels = showScaleNumbers
        ? _scaleValues(min, max, scaleDivisions).reversed.toList(growable: false)
        : const <double>[];
    final sleekBarWidth = math
        .min(24.0, constraints.maxWidth * 0.30)
        .clamp(12.0, 24.0)
        .toDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              if (contextData.showName)
                Expanded(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          contextData.labelFor(),
                          maxLines: 1,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              if (contextData.showValue) ...<Widget>[
                const SizedBox(height: 4),
                Flexible(
                  fit: FlexFit.loose,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      reading,
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isElevatedState
                            ? color
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showScaleNumbers) ...<Widget>[
          const SizedBox(width: 4),
          SizedBox(
            width: 28,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: tickLabels
                  .map(
                    (v) => Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatScaleLabel(v, min, max, scaleDivisions),
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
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
        const SizedBox(width: 4),
        SizedBox(
          width: sleekBarWidth,
          height: double.infinity,
          child: CustomPaint(painter: painter),
        ),
      ],
    );
  }
}
