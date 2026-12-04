import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

const double dashboardWidgetCornerRadius = 18;

int scaleTickDecimals(double min, double max, int divisions, int precision) {
  final span = (max - min).abs();
  final step = span / math.max(1, divisions);
  if (step <= 0 || !step.isFinite) return 0;
  if (step >= 10) return 0;
  if (step >= 1) return (span < 20 && precision > 0) ? 1 : 0;
  if (step >= 0.1) return math.max(1, precision.clamp(0, 2));
  if (step >= 0.01) return math.max(2, precision.clamp(0, 3));
  return 3;
}

double normalizedRangeProgress(double? value, double min, double max) {
  final span = max > min ? (max - min) : 1.0;
  return (((value ?? min) - min) / span).clamp(0.0, 1.0).toDouble();
}

BorderRadius dashboardWidgetBorderRadiusForSize(Size size) {
  final shortest = math.max(0.0, math.min(size.width, size.height));
  return BorderRadius.circular(
    math.min(dashboardWidgetCornerRadius, shortest / 2),
  );
}

/// Immutable rendering context passed into every dashboard widget renderer.
/// Widgets consume only this context and never access repositories, sockets,
/// or platform bridges directly.
class DashboardWidgetContext {
  const DashboardWidgetContext({
    required this.item,
    required this.telemetry,
    required this.historyFor,
    required this.l10n,
    this.recording = const RecordingSnapshot(),
    this.parentBindings = const <String, String>{},
  });

  final DashboardItem item;
  final TelemetrySnapshot telemetry;
  final List<double> Function(String signalId) historyFor;
  final AppLocalizations l10n;
  final RecordingSnapshot recording;
  final Map<String, String> parentBindings;

  /// Per-slot setting overrides for composite cluster templates.
  Map<String, dynamic> slotSettings(String slot) {
    final raw = item.settings['slots'];
    if (raw is Map) {
      final candidate = raw[slot];
      if (candidate is Map) {
        return candidate.map((key, value) => MapEntry(key.toString(), value));
      }
    }
    return const <String, dynamic>{};
  }

  /// Shared signal-ID resolution used by both [signalIdFor] and
  /// [ScopedTelemetryWidget] so telemetry subscriptions always match lookups.
  static String resolveBindingTarget(
    String rawTarget, {
    Map<String, String> parentBindings = const <String, String>{},
  }) {
    final trimmed = rawTarget.trim();
    if (trimmed.startsWith(r'$parent.')) {
      final parentSlot = trimmed.substring(r'$parent.'.length).trim();
      final inherited = parentBindings[parentSlot]?.trim();
      return (inherited != null && inherited.isNotEmpty)
          ? inherited
          : parentSlot;
    }
    return trimmed;
  }

  /// Collects every concrete telemetry signal ID referenced by [node], its
  /// per-slot overrides, and any nested composite children.
  static Set<String> collectBoundSignals(
    DashboardItem node, {
    Map<String, String> parentBindings = const <String, String>{},
  }) {
    const nonTelemetry = <String>{'navigation', 'recording', 'diagnostics'};
    final ids = <String>{};
    final resolved = _resolvedBindings(node, parentBindings);
    ids.addAll(resolved.values.where((id) => !nonTelemetry.contains(id)));
    for (final child in node.children) {
      ids.addAll(collectBoundSignals(child, parentBindings: resolved));
    }
    return ids;
  }

  Map<String, String> get resolvedBindings =>
      _resolvedBindings(item, parentBindings);

  static Map<String, String> _resolvedBindings(
    DashboardItem node,
    Map<String, String> parentBindings,
  ) {
    final resolvedOwnBindings = <String, String>{};
    void record(String slotKey, String rawTarget) {
      final resolved = resolveBindingTarget(
        rawTarget,
        parentBindings: parentBindings,
      );
      if (resolved.isEmpty) {
        resolvedOwnBindings.remove(slotKey);
      } else {
        resolvedOwnBindings[slotKey] = resolved;
      }
    }

    for (final entry in node.bindings.entries) {
      record(entry.key, entry.value);
    }
    final slots = node.settings['slots'];
    if (slots is Map) {
      for (final entry in slots.entries) {
        final slotValue = entry.value;
        if (slotValue is Map) {
          final target = slotValue['binding'];
          if (target is String && target.trim().isNotEmpty) {
            record(entry.key.toString(), target);
          }
        }
      }
    }
    return resolvedOwnBindings;
  }

  /// Resolves a binding slot key to a concrete signal ID, including
  /// per-slot overrides and `$parent.<slot>` delegation inside composite child
  /// widgets.
  String signalIdFor(String slot) {
    final configured = slotSettings(slot)['binding'];
    final raw = configured is String && configured.trim().isNotEmpty
        ? configured
        : (item.bindings[slot] ?? slot);
    return resolveBindingTarget(raw, parentBindings: parentBindings);
  }

  bool slotBool(String slot, String key, {bool fallback = true}) {
    final value = slotSettings(slot)[key];
    return value is bool ? value : fallback;
  }

  double slotDouble(String slot, String key, double fallback) {
    final value = slotSettings(slot)[key];
    return value is num && value.isFinite ? value.toDouble() : fallback;
  }

  double? slotDoubleOrNull(String slot, String key) {
    final value = slotSettings(slot)[key];
    return value is num && value.isFinite ? value.toDouble() : null;
  }

  bool isSlotAlerting(String slot, double? value, double min, double max) {
    if (value == null || !slotBool(slot, 'alertEnabled', fallback: false)) {
      return false;
    }
    final lower = slotDoubleOrNull(slot, 'alertMin') ?? min;
    final upper = slotDoubleOrNull(slot, 'alertMax') ?? max;
    return value < lower || value > upper;
  }

  /// Ensures accent/reading colors remain legible against the widget surface.
  Color readableColor(BuildContext context, Color candidate) {
    final surface = Theme.of(context).colorScheme.surface;
    final isLightSurface =
        ThemeData.estimateBrightnessForColor(surface) == Brightness.light;
    final hsl = HSLColor.fromColor(candidate);
    if (isLightSurface && hsl.lightness > 0.44) {
      return hsl.withLightness(0.36).toColor();
    }
    if (!isLightSurface && hsl.lightness < 0.48) {
      return hsl.withLightness(0.68).toColor();
    }
    return candidate;
  }

  Color slotValueColor(
    BuildContext context,
    String slot,
    double? value,
    double min,
    double max, {
    required Color fallbackAccent,
    SignalQuality? quality,
    double? defaultWarning,
    double? defaultCritical,
  }) {
    final theme = Theme.of(context);
    if (value == null ||
        quality == SignalQuality.stale ||
        quality == SignalQuality.timeout) {
      return theme.colorScheme.outline;
    }
    if (isSlotAlerting(slot, value, min, max)) {
      return readableColor(context, theme.colorScheme.error);
    }
    final critical = slotDoubleOrNull(slot, 'criticalAt') ?? defaultCritical;
    final warning = slotDoubleOrNull(slot, 'warningAt') ?? defaultWarning;
    if (critical != null && value >= critical) {
      return readableColor(context, theme.colorScheme.error);
    }
    if (warning != null && value >= warning) {
      return readableColor(context, theme.colorScheme.tertiary);
    }
    final slotAccent = DashboardWidgetCatalog.parseHexColor(
      slotSettings(slot)['accent'],
      fallbackAccent,
    );
    return readableColor(context, slotAccent);
  }

  String slotLabelFor(String slot) {
    final custom = slotSettings(slot)['label'];
    if (custom is String && custom.trim().isNotEmpty) return custom.trim();
    return DashboardWidgetCatalog.signalName(l10n, signalIdFor(slot));
  }

  String slotUnitFor(String slot, {String fallback = ''}) {
    final custom = slotSettings(slot)['unit'];
    if (custom is String && custom.trim().isNotEmpty) return custom.trim();
    return sampleFor(slot)?.unit ?? signalDefinitionFor(slot)?.unit ?? fallback;
  }

  TelemetrySample? sampleFor(String slot) => telemetry[signalIdFor(slot)];

  List<double> historyForSlot(String slot) => historyFor(signalIdFor(slot));

  SignalDefinition? signalDefinitionFor(String slot) =>
      SignalCatalog.byId(signalIdFor(slot));

  bool settingBool(String key, {bool fallback = true}) {
    final value = item.settings[key];
    return value is bool ? value : fallback;
  }

  double settingDouble(String key, double fallback) {
    final value = item.settings[key];
    return value is num && value.isFinite ? value.toDouble() : fallback;
  }

  double? settingDoubleOrNull(String key) {
    final value = item.settings[key];
    return value is num && value.isFinite ? value.toDouble() : null;
  }

  int settingInt(String key, int fallback) {
    final value = item.settings[key];
    return value is num && value.isFinite
        ? value.toInt().clamp(0, 6)
        : fallback;
  }

  double? styleDoubleOrNull(String key) {
    final value = item.style[key];
    return value is num && value.isFinite ? value.toDouble() : null;
  }

  bool get showName => settingBool('showName');
  bool get showValue => settingBool('showValue');
  bool get showUnit => settingBool('showUnit');

  double resolvedMin({String slot = 'value'}) {
    final fallback = signalDefinitionFor(slot)?.defaultMin ?? 0;
    return settingDouble('min', fallback);
  }

  double resolvedMax({String slot = 'value'}) {
    final fallback = signalDefinitionFor(slot)?.defaultMax ?? 100;
    final candidate = settingDouble('max', fallback);
    final minVal = resolvedMin(slot: slot);
    return candidate > minVal ? candidate : minVal + 1;
  }

  int resolvedPrecision({String slot = 'value'}) {
    final fallback = signalDefinitionFor(slot)?.defaultPrecision ?? 0;
    return settingInt('precision', fallback);
  }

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
    final signal = signalIdFor(slot);
    if (item.bindings.containsKey(slot)) {
      return DashboardWidgetCatalog.signalName(l10n, signal);
    }
    return fallback ?? DashboardWidgetCatalog.widgetName(l10n, item.type);
  }

  String unitFor(String slot) {
    final custom = item.settings['unit'] as String?;
    if (custom != null && custom.trim().isNotEmpty) return custom.trim();
    return sampleFor(slot)?.unit ?? signalDefinitionFor(slot)?.unit ?? '';
  }

  bool isAlerting(double? value, double min, double max) {
    if (value == null || !settingBool('alertEnabled', fallback: false)) {
      return false;
    }
    final lower = settingDoubleOrNull('alertMin') ?? min;
    final upper = settingDoubleOrNull('alertMax') ?? max;
    return value < lower || value > upper;
  }

  /// Returns a concise localized status label when sample quality is degraded
  /// (never returning `null` for non-good states, so quality is always visible
  /// without relying solely on color).
  String? qualityBadgeFor(TelemetrySample? sample) {
    if (sample == null) return null;
    return switch (sample.quality) {
      SignalQuality.good => null,
      SignalQuality.stale => l10n.dataStale,
      SignalQuality.unsupported => l10n.unsupported,
      SignalQuality.timeout => l10n.qualityTimeout,
      SignalQuality.decodeError => l10n.dataUnavailable,
      SignalQuality.outOfRange => l10n.qualityOutOfRange,
      SignalQuality.estimated => l10n.qualityEstimated,
    };
  }

  Color valueColor(
    BuildContext context,
    double? value,
    double min,
    double max, {
    SignalQuality? quality,
  }) {
    final theme = Theme.of(context);
    if (value == null) return theme.colorScheme.outline;
    if (quality == SignalQuality.stale || quality == SignalQuality.timeout) {
      return theme.colorScheme.outline;
    }
    if (isAlerting(value, min, max)) {
      return DashboardWidgetCatalog.parseHexColor(
        item.style['alarm'],
        theme.colorScheme.error,
      );
    }
    final critical = styleDoubleOrNull('criticalAt');
    final warning = styleDoubleOrNull('warningAt');
    final criticalColor = DashboardWidgetCatalog.parseHexColor(
      item.style['critical'],
      theme.colorScheme.error,
    );
    final warningColor = DashboardWidgetCatalog.parseHexColor(
      item.style['warning'],
      theme.colorScheme.tertiary,
    );
    final accentColor = DashboardWidgetCatalog.parseHexColor(
      item.style['accent'],
      theme.colorScheme.primary,
    );
    if (critical != null && value >= critical) {
      return readableColor(context, criticalColor);
    }
    if (warning != null && value >= warning) {
      return readableColor(context, warningColor);
    }
    return readableColor(context, accentColor);
  }

  /// Builds a concise, screen-reader-friendly WCAG semantic description.
  String semanticDescription({String slot = 'value'}) {
    final label = labelFor(slot: slot);
    final sample = sampleFor(slot);
    final value = sample?.value;
    if (value == null) {
      return '$label, ${l10n.dataUnavailable}';
    }
    final precision = resolvedPrecision(slot: slot);
    final unit = unitFor(slot);
    final reading = unit.isNotEmpty
        ? '${value.toStringAsFixed(precision)} $unit'
        : value.toStringAsFixed(precision);
    final parts = <String>[label, reading];
    final quality = qualityBadgeFor(sample);
    if (quality != null) parts.add(quality);
    final min = resolvedMin(slot: slot);
    final max = resolvedMax(slot: slot);
    if (isAlerting(value, min, max)) parts.add(l10n.alertActiveLabel);
    return parts.join(', ');
  }
}
