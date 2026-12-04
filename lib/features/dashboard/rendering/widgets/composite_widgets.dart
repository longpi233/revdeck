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
    final parentBindings = contextData.resolvedBindings;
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
                  parentBindings: parentBindings,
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

    bool slotAlerting(String slot, double defaultMin, double defaultMax) {
      final def = contextData.signalDefinitionFor(slot);
      final minVal = contextData.slotDouble(
        slot,
        'min',
        def?.defaultMin ?? defaultMin,
      );
      final candidateMax = contextData.slotDouble(
        slot,
        'max',
        def?.defaultMax ?? defaultMax,
      );
      final maxVal = candidateMax > minVal ? candidateMax : minVal + 1;
      return contextData.isSlotAlerting(
        slot,
        contextData.sampleFor(slot)?.value,
        minVal,
        maxVal,
      );
    }

    final hasCenterConfig =
        contextData.item.bindings.containsKey('center') ||
        contextData.slotSettings('center').isNotEmpty;
    final hasCoolantAndLoad = templateId != 'audi_sport';
    final hasCenterSlot =
        (templateId == 'classic_quad' && hasCenterConfig) ||
        ((templateId == 'twin_dial' || templateId == 'digital_dash') &&
            contextData.sampleFor('center') != null);
    final alerting =
        slotAlerting('rpm', 0, 8000) ||
        slotAlerting('speed', 0, 240) ||
        (hasCoolantAndLoad &&
            (slotAlerting('coolant', 40, 130) || slotAlerting('load', 0, 100))) ||
        (hasCenterSlot && slotAlerting('center', 0, 100));

    return DashboardWidgetSurface(
      alerting: alerting,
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
    final hasCenterConfig =
        contextData.item.bindings.containsKey('center') ||
        contextData.slotSettings('center').isNotEmpty;
    final centerSlotKey = hasCenterConfig ? 'center' : 'speed';
    final centerSample = hasCenterConfig ? centerSlot : speed;
    final primaryAccent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmMin = contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0);
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      rpmDef?.defaultMax ?? 8000,
    );
    final rpmCritical =
        contextData.slotDoubleOrNull('rpm', 'criticalAt') ??
        rpmDef?.criticalThreshold;
    final rpmColor = contextData.slotValueColor(
      context,
      'rpm',
      rpm?.value,
      rpmMin,
      rpmMax,
      fallbackAccent: primaryAccent,
      quality: rpm?.quality,
      defaultWarning: rpmDef?.warningThreshold,
      defaultCritical: rpmCritical,
    );
    final speedMin = contextData.slotDouble(
      'speed',
      'min',
      speedDef?.defaultMin ?? 0,
    );
    final speedMax = contextData.slotDouble(
      'speed',
      'max',
      speedDef?.defaultMax ?? 240,
    );
    final speedColor = contextData.slotValueColor(
      context,
      'speed',
      speed?.value,
      speedMin,
      speedMax,
      fallbackAccent: theme.colorScheme.tertiary,
      quality: speed?.quality,
      defaultWarning: speedDef?.warningThreshold,
      defaultCritical: speedDef?.criticalThreshold,
    );
    final coolantMin = contextData.slotDouble(
      'coolant',
      'min',
      coolantDef?.defaultMin ?? 40,
    );
    final coolantMax = contextData.slotDouble(
      'coolant',
      'max',
      coolantDef?.defaultMax ?? 130,
    );
    final coolantColor = contextData.slotValueColor(
      context,
      'coolant',
      coolant?.value,
      coolantMin,
      coolantMax,
      fallbackAccent: theme.colorScheme.secondary,
      quality: coolant?.quality,
      defaultWarning: coolantDef?.warningThreshold,
      defaultCritical: coolantDef?.criticalThreshold,
    );
    final loadMin = contextData.slotDouble(
      'load',
      'min',
      loadDef?.defaultMin ?? 0,
    );
    final loadMax = contextData.slotDouble(
      'load',
      'max',
      loadDef?.defaultMax ?? 100,
    );
    final loadColor = contextData.slotValueColor(
      context,
      'load',
      load?.value,
      loadMin,
      loadMax,
      fallbackAccent: theme.colorScheme.secondary,
      quality: load?.quality,
      defaultWarning: loadDef?.warningThreshold,
      defaultCritical: loadDef?.criticalThreshold,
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
              min: rpmMin,
              max: rpmMax,
              redline: rpmCritical,
              color: rpmColor,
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
              min: speedMin,
              max: speedMax,
              redline: contextData.slotDoubleOrNull('speed', 'criticalAt'),
              color: speedColor,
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
              min: coolantMin,
              max: coolantMax,
              redline:
                  contextData.slotDoubleOrNull('coolant', 'criticalAt') ??
                  coolantDef?.criticalThreshold,
              color: coolantColor,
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
              min: loadMin,
              max: loadMax,
              redline: contextData.slotDoubleOrNull('load', 'criticalAt'),
              color: loadColor,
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
                        fallback: hasCenterConfig
                            ? ''
                            : (speedDef?.unit ?? 'km/h'),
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
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final speedDef = contextData.signalDefinitionFor('speed');
    final rpmMin = contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0);
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      rpmDef?.defaultMax ?? 8000,
    );
    final speedMin = contextData.slotDouble(
      'speed',
      'min',
      speedDef?.defaultMin ?? 0,
    );
    final speedMax = contextData.slotDouble(
      'speed',
      'max',
      speedDef?.defaultMax ?? 240,
    );
    final rpmProgress = normalizedRangeProgress(rpm?.value, rpmMin, rpmMax);
    final speedProgress = normalizedRangeProgress(
      speed?.value,
      speedMin,
      speedMax,
    );
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmColor = contextData.slotValueColor(
      context,
      'rpm',
      rpm?.value,
      rpmMin,
      rpmMax,
      fallbackAccent: accent,
      quality: rpm?.quality,
      defaultWarning: rpmDef?.warningThreshold,
      defaultCritical: rpmDef?.criticalThreshold,
    );
    final speedColor = contextData.slotValueColor(
      context,
      'speed',
      speed?.value,
      speedMin,
      speedMax,
      fallbackAccent: theme.colorScheme.tertiary,
      quality: speed?.quality,
      defaultWarning: speedDef?.warningThreshold,
      defaultCritical: speedDef?.criticalThreshold,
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
              color: rpmColor,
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
              color: speedColor,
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
                if (contextData.slotBool('speed', 'showValue'))
                  Text(
                    speed?.value?.toStringAsFixed(0) ?? '--',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                if (contextData.slotBool('speed', 'showUnit'))
                  Text(contextData.slotUnitFor('speed', fallback: 'km/h')),
                if (contextData.slotBool('rpm', 'showValue') ||
                    contextData.slotBool('rpm', 'showUnit')) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (contextData.slotBool('rpm', 'showValue'))
                        rpm?.value?.toStringAsFixed(0) ?? '--',
                      if (contextData.slotBool('rpm', 'showUnit'))
                        contextData.slotUnitFor('rpm', fallback: 'rpm'),
                    ].join(' '),
                    style: theme.textTheme.titleMedium?.copyWith(color: rpmColor),
                  ),
                ],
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
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final speedDef = contextData.signalDefinitionFor('speed');
    final coolantDef = contextData.signalDefinitionFor('coolant');
    final loadDef = contextData.signalDefinitionFor('load');
    final rpmMin = contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0);
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      rpmDef?.defaultMax ?? 8000,
    );
    final rpmSpan = rpmMax > rpmMin ? (rpmMax - rpmMin) : 1.0;
    final rpmProgress = normalizedRangeProgress(rpm?.value, rpmMin, rpmMax);
    final coolantMin = contextData.slotDouble(
      'coolant',
      'min',
      coolantDef?.defaultMin ?? 40,
    );
    final coolantMax = contextData.slotDouble(
      'coolant',
      'max',
      coolantDef?.defaultMax ?? 130,
    );
    final coolantProgress = normalizedRangeProgress(
      coolant?.value,
      coolantMin,
      coolantMax,
    );
    final loadMin = contextData.slotDouble(
      'load',
      'min',
      loadDef?.defaultMin ?? 0,
    );
    final loadMax = contextData.slotDouble(
      'load',
      'max',
      loadDef?.defaultMax ?? 100,
    );
    final loadProgress = normalizedRangeProgress(
      load?.value,
      loadMin,
      loadMax,
    );
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmWarning =
        contextData.slotDoubleOrNull('rpm', 'warningAt') ??
        rpmDef?.warningThreshold ??
        (rpmMin + rpmSpan * 0.68);
    final rpmCritical =
        contextData.slotDoubleOrNull('rpm', 'criticalAt') ??
        rpmDef?.criticalThreshold ??
        (rpmMin + rpmSpan * 0.82);
    final rpmBarColor = contextData.slotValueColor(
      context,
      'rpm',
      rpm?.value,
      rpmMin,
      rpmMax,
      fallbackAccent: accent,
      quality: rpm?.quality,
      defaultWarning: rpmWarning,
      defaultCritical: rpmCritical,
    );
    final speedColor = contextData.slotValueColor(
      context,
      'speed',
      speed?.value,
      contextData.slotDouble('speed', 'min', speedDef?.defaultMin ?? 0),
      contextData.slotDouble('speed', 'max', speedDef?.defaultMax ?? 240),
      fallbackAccent: theme.colorScheme.onSurface,
      quality: speed?.quality,
      defaultWarning: speedDef?.warningThreshold,
      defaultCritical: speedDef?.criticalThreshold,
    );
    final coolantColor = contextData.slotValueColor(
      context,
      'coolant',
      coolant?.value,
      coolantMin,
      coolantMax,
      fallbackAccent: theme.colorScheme.secondary,
      quality: coolant?.quality,
      defaultWarning: coolantDef?.warningThreshold,
      defaultCritical: coolantDef?.criticalThreshold ?? 105,
    );
    final loadColor = contextData.slotValueColor(
      context,
      'load',
      load?.value,
      loadMin,
      loadMax,
      fallbackAccent: theme.colorScheme.tertiary,
      quality: load?.quality,
      defaultWarning: loadDef?.warningThreshold,
      defaultCritical: loadDef?.criticalThreshold,
    );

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
              warningProgress: (rpmWarning - rpmMin) / rpmSpan,
              criticalProgress: (rpmCritical - rpmMin) / rpmSpan,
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
                  if (contextData.slotBool('speed', 'showValue'))
                    Text(
                      speed?.value?.toStringAsFixed(0) ?? '--',
                      style: theme.textTheme.displayLarge?.copyWith(
                        color: speedColor,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  if (contextData.slotBool('speed', 'showUnit') ||
                      contextData.slotBool('rpm', 'showValue') ||
                      contextData.slotBool('rpm', 'showUnit'))
                    Text(
                      [
                        if (contextData.slotBool('speed', 'showUnit'))
                          contextData.slotUnitFor('speed', fallback: 'km/h'),
                        if (contextData.slotBool('rpm', 'showValue') ||
                            contextData.slotBool('rpm', 'showUnit'))
                          [
                            if (contextData.slotBool('rpm', 'showValue'))
                              rpm?.value?.toStringAsFixed(0) ?? '--',
                            if (contextData.slotBool('rpm', 'showUnit'))
                              contextData.slotUnitFor('rpm', fallback: 'rpm'),
                          ].join(' '),
                      ].join(' · '),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: rpmBarColor,
                      ),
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
                label: contextData.slotBool('coolant', 'showName')
                    ? contextData.slotLabelFor('coolant')
                    : '',
                reading: !contextData.slotBool('coolant', 'showValue')
                    ? ''
                    : (coolant?.value == null
                          ? '--'
                          : [
                              coolant!.value!.toStringAsFixed(0),
                              if (contextData.slotBool('coolant', 'showUnit'))
                                contextData.slotUnitFor(
                                  'coolant',
                                  fallback: '°C',
                                ),
                            ].join(' ')),
                progress: coolantProgress,
                color: coolantColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniVitalBar(
                label: contextData.slotBool('load', 'showName')
                    ? contextData.slotLabelFor('load')
                    : '',
                reading: !contextData.slotBool('load', 'showValue')
                    ? ''
                    : (load?.value == null
                          ? '--'
                          : '${load!.value!.toStringAsFixed(0)}${contextData.slotBool('load', 'showUnit') ? contextData.slotUnitFor('load', fallback: '%') : ''}'),
                progress: loadProgress,
                color: loadColor,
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
            if (label.isNotEmpty)
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              )
            else
              const Spacer(),
            if (reading.isNotEmpty) ...<Widget>[
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  reading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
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
    final coolantDef = contextData.signalDefinitionFor('coolant');
    final loadDef = contextData.signalDefinitionFor('load');
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmMin = contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0);
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      rpmDef?.defaultMax ?? 8000,
    );
    final rpmCritical =
        contextData.slotDoubleOrNull('rpm', 'criticalAt') ??
        rpmDef?.criticalThreshold;
    final rpmColor = contextData.slotValueColor(
      context,
      'rpm',
      rpm?.value,
      rpmMin,
      rpmMax,
      fallbackAccent: accent,
      quality: rpm?.quality,
      defaultWarning: rpmDef?.warningThreshold,
      defaultCritical: rpmCritical,
    );
    final speedMin = contextData.slotDouble(
      'speed',
      'min',
      speedDef?.defaultMin ?? 0,
    );
    final speedMax = contextData.slotDouble(
      'speed',
      'max',
      speedDef?.defaultMax ?? 240,
    );
    final speedColor = contextData.slotValueColor(
      context,
      'speed',
      speed?.value,
      speedMin,
      speedMax,
      fallbackAccent: theme.colorScheme.tertiary,
      quality: speed?.quality,
      defaultWarning: speedDef?.warningThreshold,
      defaultCritical: speedDef?.criticalThreshold,
    );
    final coolantColor = contextData.slotValueColor(
      context,
      'coolant',
      coolant?.value,
      contextData.slotDouble('coolant', 'min', coolantDef?.defaultMin ?? 40),
      contextData.slotDouble('coolant', 'max', coolantDef?.defaultMax ?? 130),
      fallbackAccent: theme.colorScheme.onSurface,
      quality: coolant?.quality,
      defaultWarning: coolantDef?.warningThreshold,
      defaultCritical: coolantDef?.criticalThreshold,
    );
    final loadColor = contextData.slotValueColor(
      context,
      'load',
      load?.value,
      contextData.slotDouble('load', 'min', loadDef?.defaultMin ?? 0),
      contextData.slotDouble('load', 'max', loadDef?.defaultMax ?? 100),
      fallbackAccent: theme.colorScheme.onSurface,
      quality: load?.quality,
      defaultWarning: loadDef?.warningThreshold,
      defaultCritical: loadDef?.criticalThreshold,
    );

    return Row(
      children: <Widget>[
        Expanded(
          flex: 4,
          child: _ClusterDial(
            label: contextData.slotLabelFor('rpm'),
            value: rpm?.value,
            unit: contextData.slotUnitFor('rpm', fallback: 'rpm'),
            min: rpmMin,
            max: rpmMax,
            redline: rpmCritical,
            color: rpmColor,
            showName: contextData.slotBool('rpm', 'showName'),
            showValue: contextData.slotBool('rpm', 'showValue'),
            showUnit: contextData.slotBool('rpm', 'showUnit'),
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
                  if (contextData.slotBool('coolant', 'showName'))
                    Text(
                      contextData.slotLabelFor('coolant'),
                      style: theme.textTheme.labelSmall,
                    ),
                  if (contextData.slotBool('coolant', 'showValue'))
                    Text(
                      coolant?.value == null
                          ? '--'
                          : [
                              coolant!.value!.toStringAsFixed(0),
                              if (contextData.slotBool('coolant', 'showUnit'))
                                contextData.slotUnitFor(
                                  'coolant',
                                  fallback: '°C',
                                ),
                            ].join(' '),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: coolantColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (contextData.slotBool('load', 'showName'))
                    Text(
                      contextData.slotLabelFor('load'),
                      style: theme.textTheme.labelSmall,
                    ),
                  if (contextData.slotBool('load', 'showValue'))
                    Text(
                      load?.value == null
                          ? '--'
                          : '${load!.value!.toStringAsFixed(0)}${contextData.slotBool('load', 'showUnit') ? contextData.slotUnitFor('load', fallback: '%') : ''}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: loadColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (center != null &&
                      contextData.slotBool('center', 'showValue')) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      center.value == null
                          ? '--'
                          : [
                              center.value!.toStringAsFixed(1),
                              if (contextData.slotBool('center', 'showUnit'))
                                contextData.slotUnitFor('center', fallback: 'V'),
                            ].join(' '),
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
            min: speedMin,
            max: speedMax,
            redline: contextData.slotDoubleOrNull('speed', 'criticalAt'),
            color: speedColor,
            showName: contextData.slotBool('speed', 'showName'),
            showValue: contextData.slotBool('speed', 'showValue'),
            showUnit: contextData.slotBool('speed', 'showUnit'),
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
    final rpmDef = contextData.signalDefinitionFor('rpm');
    final loadDef = contextData.signalDefinitionFor('load');
    final rpmMin = contextData.slotDouble('rpm', 'min', rpmDef?.defaultMin ?? 0);
    final rpmMax = contextData.slotDouble(
      'rpm',
      'max',
      rpmDef?.defaultMax ?? 8000,
    );
    final loadMin = contextData.slotDouble(
      'load',
      'min',
      loadDef?.defaultMin ?? 0,
    );
    final loadMax = contextData.slotDouble(
      'load',
      'max',
      loadDef?.defaultMax ?? 100,
    );
    final rpmProgress = normalizedRangeProgress(rpm?.value, rpmMin, rpmMax);
    final loadProgress = normalizedRangeProgress(
      load?.value,
      loadMin,
      loadMax,
    );
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.primary,
    );
    final rpmColor = contextData.slotValueColor(
      context,
      'rpm',
      rpm?.value,
      rpmMin,
      rpmMax,
      fallbackAccent: accent,
      quality: rpm?.quality,
      defaultWarning: rpmDef?.warningThreshold,
      defaultCritical: rpmDef?.criticalThreshold,
    );
    final loadColor = contextData.slotValueColor(
      context,
      'load',
      load?.value,
      loadMin,
      loadMax,
      fallbackAccent: theme.colorScheme.tertiary,
      quality: load?.quality,
      defaultWarning: loadDef?.warningThreshold,
      defaultCritical: loadDef?.criticalThreshold,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                width: 14,
                child: CustomPaint(
                  painter: BarPainter(
                    progress: rpmProgress,
                    color: rpmColor,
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
                        if (contextData.slotBool('speed', 'showValue'))
                          Text(
                            speed?.value?.toStringAsFixed(0) ?? '--',
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        if (contextData.slotBool('speed', 'showUnit'))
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
                    progress: loadProgress,
                    color: loadColor,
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
            if (contextData.slotBool('rpm', 'showValue'))
              Flexible(
                child: Text(
                  [
                    rpm?.value?.toStringAsFixed(0) ?? '--',
                    if (contextData.slotBool('rpm', 'showUnit'))
                      contextData.slotUnitFor('rpm', fallback: 'rpm'),
                  ].join(' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            if (contextData.slotBool('coolant', 'showValue'))
              Flexible(
                child: Text(
                  [
                    coolant?.value?.toStringAsFixed(0) ?? '--',
                    if (contextData.slotBool('coolant', 'showUnit'))
                      contextData.slotUnitFor('coolant', fallback: '°C'),
                  ].join(' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            if (center != null && contextData.slotBool('center', 'showValue'))
              Flexible(
                child: Text(
                  [
                    center.value?.toStringAsFixed(1) ?? '--',
                    if (contextData.slotBool('center', 'showUnit'))
                      contextData.slotUnitFor('center', fallback: 'V'),
                  ].join(' '),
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
