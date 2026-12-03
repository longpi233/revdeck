import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Presentation-layer catalog mapping pure domain [DashboardWidgetSpecs] and
/// signal/template IDs to Flutter icons, color swatches, and localized labels.
abstract final class DashboardWidgetCatalog {
  static const List<String> accentSwatches = <String>[
    '#6BD6FF',
    '#7EA2FF',
    '#62D7A6',
    '#FFC857',
    '#FF7A59',
    '#FF5C70',
    '#C69BFF',
    '#F5F7FA',
  ];

  static const List<String> backgroundSwatches = <String>[
    '#080B10',
    '#0E141F',
    '#121318',
    '#0A1512',
    '#1A0E12',
    '#000000',
    '#F3F6FB',
  ];

  static IconData widgetIcon(String type) {
    return switch (type) {
      'numeric_value' => Icons.pin_outlined,
      'arc_gauge' => Icons.speed,
      'semi_gauge' => Icons.speed_outlined,
      'horizontal_bar' || 'vertical_bar' || 'linear_bar' => Icons.linear_scale,
      'sparkline' => Icons.show_chart,
      'status_badge' => Icons.circle_outlined,
      'navigation_summary' => Icons.navigation_outlined,
      'trip_summary' => Icons.route_outlined,
      'dtc_summary' => Icons.car_repair_outlined,
      'text_label' => Icons.text_fields,
      'composite_gauge' => Icons.dashboard_customize_outlined,
      'container' => Icons.crop_square_outlined,
      'spacer' => Icons.space_bar,
      _ => Icons.widgets_outlined,
    };
  }

  static IconData templateIcon(String templateId) {
    return switch (templateId) {
      'audi_sport' => Icons.tune,
      'twin_dial' => Icons.settings_input_component_outlined,
      'digital_dash' => Icons.monitor_outlined,
      'track_digital' => Icons.bolt_outlined,
      _ => Icons.dashboard_customize_outlined,
    };
  }

  static String widgetName(AppLocalizations l10n, String type) {
    return switch (type) {
      'numeric_value' => l10n.widgetNumericValue,
      'arc_gauge' => l10n.widgetArcGauge,
      'semi_gauge' => l10n.widgetSemiGauge,
      'horizontal_bar' ||
      'vertical_bar' ||
      'linear_bar' => l10n.widgetProgressBar,
      'sparkline' => l10n.widgetSparkline,
      'status_badge' => l10n.widgetStatusBadge,
      'navigation_summary' => l10n.widgetNavigationSummary,
      'trip_summary' => l10n.widgetTripSummary,
      'dtc_summary' => l10n.widgetDtcSummary,
      'text_label' => l10n.widgetTextLabel,
      'composite_gauge' => l10n.widgetCompositeGauge,
      'container' => l10n.widgetContainer,
      'spacer' => l10n.widgetSpacer,
      _ => type,
    };
  }

  static String templateName(AppLocalizations l10n, String templateId) {
    return switch (templateId) {
      'audi_sport' => l10n.clusterAudiSport,
      'twin_dial' => l10n.clusterTwinDial,
      'digital_dash' => l10n.clusterDigitalDash,
      'track_digital' => l10n.clusterTrackDigital,
      _ => l10n.clusterClassicQuad,
    };
  }

  static String templateDescription(AppLocalizations l10n, String templateId) {
    return switch (templateId) {
      'audi_sport' => l10n.clusterAudiSportDescription,
      'twin_dial' => l10n.clusterTwinDialDescription,
      'digital_dash' => l10n.clusterDigitalDashDescription,
      'track_digital' => l10n.clusterTrackDigitalDescription,
      _ => l10n.clusterClassicQuadDescription,
    };
  }

  /// Every template renders the same five logical slots so presets stay
  /// switchable between templates; individual templates decide how prominently
  /// each slot is displayed.
  static List<String> templateSlots(String templateId) => const <String>[
    'rpm',
    'speed',
    'coolant',
    'load',
    'center',
  ];

  static String signalName(AppLocalizations l10n, String signalId) {
    return switch (signalId) {
      'engine_rpm' => l10n.engineRpm,
      'vehicle_speed' => l10n.vehicleSpeed,
      'coolant_temperature' => l10n.coolantTemperature,
      'engine_load' => l10n.engineLoad,
      'intake_air_temperature' => l10n.intakeAirTemperature,
      'battery_voltage' => l10n.batteryVoltage,
      'intake_manifold_pressure' => l10n.intakeManifoldPressure,
      'timing_advance' => l10n.timingAdvance,
      'maf_air_flow' => l10n.mafAirFlow,
      'throttle_position' => l10n.throttlePosition,
      'fuel_tank_level' => l10n.fuelTankLevel,
      'control_module_voltage' => l10n.controlModuleVoltage,
      'engine_oil_temperature' => l10n.engineOilTemperature,
      'short_term_fuel_trim_b1' => l10n.shortTermFuelTrimB1,
      'long_term_fuel_trim_b1' => l10n.longTermFuelTrimB1,
      _ => signalId,
    };
  }

  static String signalCategoryName(
    AppLocalizations l10n,
    SignalCategory category,
  ) {
    return switch (category) {
      SignalCategory.powertrain => l10n.signalCategoryPowertrain,
      SignalCategory.speedAndLoad => l10n.signalCategorySpeedAndLoad,
      SignalCategory.thermal => l10n.signalCategoryThermal,
      SignalCategory.intakeAndFuel => l10n.signalCategoryIntakeAndFuel,
      SignalCategory.electrical => l10n.signalCategoryElectrical,
      SignalCategory.custom => l10n.signalCategoryCustom,
    };
  }

  static String slotLabel(AppLocalizations l10n, String slotKey) {
    return switch (slotKey) {
      'rpm' => l10n.engineRpm,
      'speed' => l10n.vehicleSpeed,
      'coolant' => l10n.coolantTemperature,
      'load' => l10n.engineLoad,
      'center' => l10n.slotCenter,
      'value' => l10n.binding,
      _ => slotKey,
    };
  }

  static String previewScenarioLabel(
    AppLocalizations l10n,
    EditorPreviewScenario scenario,
  ) {
    return switch (scenario) {
      EditorPreviewScenario.live => l10n.previewLive,
      EditorPreviewScenario.normal => l10n.previewNormal,
      EditorPreviewScenario.sport => l10n.previewSport,
      EditorPreviewScenario.warning => l10n.previewWarning,
      EditorPreviewScenario.critical => l10n.previewCritical,
      EditorPreviewScenario.stale => l10n.previewStale,
      EditorPreviewScenario.noData => l10n.previewNoData,
    };
  }

  static Color parseHexColor(Object? value, Color fallback) {
    if (value is! String || value.trim().isEmpty) return fallback;
    final normalized = value.trim().replaceFirst('#', '');
    final hex = normalized.length == 6 ? 'FF$normalized' : normalized;
    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? fallback : Color(parsed);
  }

  static List<DashboardWidgetSpec> get basicSpecs => DashboardWidgetSpecs.all
      .where((spec) => spec.showInPalette)
      .toList(growable: false);

  static Map<String, String> defaultBindings(String type) =>
      DashboardWidgetSpecs.defaultBindings(type);

  static Map<String, dynamic> defaultSettings(
    String type, {
    String? primarySignalId,
    String? templateId,
  }) => DashboardWidgetSpecs.defaultSettings(
    type,
    primarySignalId: primarySignalId,
    templateId: templateId,
  );

  static DashboardRect defaultRect(String type, {String? templateId}) =>
      DashboardWidgetSpecs.defaultRect(type, templateId: templateId);
}
