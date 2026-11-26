import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardWidgetDefinition {
  const DashboardWidgetDefinition({required this.type, required this.icon});

  final String type;
  final IconData icon;
}

class DashboardCompositeTemplateDefinition {
  const DashboardCompositeTemplateDefinition({
    required this.id,
    required this.icon,
  });

  final String id;
  final IconData icon;
}

abstract final class DashboardWidgetCatalog {
  static const basic = <DashboardWidgetDefinition>[
    DashboardWidgetDefinition(type: 'numeric_value', icon: Icons.pin),
    DashboardWidgetDefinition(type: 'arc_gauge', icon: Icons.speed),
    DashboardWidgetDefinition(type: 'semi_gauge', icon: Icons.speed_outlined),
    DashboardWidgetDefinition(
      type: 'horizontal_bar',
      icon: Icons.horizontal_rule,
    ),
    DashboardWidgetDefinition(type: 'vertical_bar', icon: Icons.bar_chart),
    DashboardWidgetDefinition(type: 'sparkline', icon: Icons.show_chart),
    DashboardWidgetDefinition(
      type: 'status_badge',
      icon: Icons.circle_outlined,
    ),
    DashboardWidgetDefinition(
      type: 'navigation_summary',
      icon: Icons.navigation_outlined,
    ),
    DashboardWidgetDefinition(type: 'trip_summary', icon: Icons.route_outlined),
    DashboardWidgetDefinition(type: 'text_label', icon: Icons.text_fields),
  ];

  static const compositeTemplates = <DashboardCompositeTemplateDefinition>[
    DashboardCompositeTemplateDefinition(
      id: 'classic_quad',
      icon: Icons.dashboard_customize_outlined,
    ),
    DashboardCompositeTemplateDefinition(id: 'audi_sport', icon: Icons.tune),
    DashboardCompositeTemplateDefinition(
      id: 'twin_dial',
      icon: Icons.settings_input_component_outlined,
    ),
    DashboardCompositeTemplateDefinition(
      id: 'digital_dash',
      icon: Icons.monitor_outlined,
    ),
  ];

  static String widgetName(AppLocalizations l10n, String type) {
    return switch (type) {
      'numeric_value' => l10n.widgetNumericValue,
      'arc_gauge' => l10n.widgetArcGauge,
      'semi_gauge' => l10n.widgetSemiGauge,
      'horizontal_bar' || 'linear_bar' => l10n.widgetHorizontalBar,
      'vertical_bar' => l10n.widgetVerticalBar,
      'sparkline' => l10n.widgetSparkline,
      'status_badge' => l10n.widgetStatusBadge,
      'navigation_summary' => l10n.widgetNavigationSummary,
      'trip_summary' => l10n.widgetTripSummary,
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
      _ => l10n.clusterClassicQuad,
    };
  }

  static String templateDescription(AppLocalizations l10n, String templateId) {
    return switch (templateId) {
      'audi_sport' => l10n.clusterAudiSportDescription,
      'twin_dial' => l10n.clusterTwinDialDescription,
      'digital_dash' => l10n.clusterDigitalDashDescription,
      _ => l10n.clusterClassicQuadDescription,
    };
  }

  /// Every template renders the same five logical slots so presets stay
  /// switchable between templates; individual templates decide how prominently
  /// each slot is displayed.
  static List<String> templateSlots(String templateId) =>
      const <String>['rpm', 'speed', 'coolant', 'load', 'center'];

  static String signalName(AppLocalizations l10n, String signalId) {
    return switch (signalId) {
      'engine_rpm' => l10n.engineRpm,
      'vehicle_speed' => l10n.vehicleSpeed,
      'coolant_temperature' => l10n.coolantTemperature,
      'engine_load' => l10n.engineLoad,
      'intake_air_temperature' => l10n.intakeAirTemperature,
      'battery_voltage' => l10n.batteryVoltage,
      _ => signalId,
    };
  }

  static Map<String, String> defaultBindings(String type) {
    if (type == 'composite_gauge') {
      return const <String, String>{
        'rpm': 'engine_rpm',
        'speed': 'vehicle_speed',
        'coolant': 'coolant_temperature',
        'load': 'engine_load',
        'center': 'battery_voltage',
        'value': 'vehicle_speed',
      };
    }
    return const <String, String>{'value': 'engine_rpm'};
  }

  static Map<String, dynamic> defaultSettings(
    String type, {
    String? templateId,
  }) {
    final base = <String, dynamic>{
      'min': 0,
      'max': type == 'arc_gauge' || type == 'semi_gauge' ? 8000 : 100,
      'precision': 0,
      'showName': true,
      'showValue': true,
      'showUnit': true,
      'alertEnabled': false,
      'lockAspect': false,
    };
    if (type == 'sparkline') {
      base
        ..['autoScale'] = true
        ..['showChartAxis'] = true;
    }
    if (type == 'arc_gauge' || type == 'semi_gauge') {
      base
        ..['showTicks'] = true
        ..['needleStyle'] = 'outer';
    }
    if (type == 'status_badge') {
      base
        ..['statusNormalText'] = 'OK'
        ..['statusWarningText'] = 'Warning'
        ..['statusCriticalText'] = 'Critical'
        ..['statusWarningAt'] = 80
        ..['statusCriticalAt'] = 95;
    }
    if (type == 'composite_gauge') {
      base
        ..['template'] = templateId ?? 'classic_quad'
        ..['min'] = 0
        ..['max'] = 240;
    }
    return base;
  }

  static DashboardRect defaultRect(String type) {
    return switch (type) {
      'arc_gauge' ||
      'semi_gauge' => const DashboardRect(x: 4, y: 4, w: 28, h: 28),
      'vertical_bar' => const DashboardRect(x: 4, y: 4, w: 12, h: 28),
      'sparkline' => const DashboardRect(x: 4, y: 4, w: 30, h: 14),
      'composite_gauge' => const DashboardRect(x: 4, y: 4, w: 64, h: 34),
      _ => const DashboardRect(x: 4, y: 4, w: 22, h: 12),
    };
  }
}
