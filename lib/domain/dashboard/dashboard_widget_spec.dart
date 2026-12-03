import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

enum DashboardWidgetCategory { gaugesAndBars, infoAndStatus, composite, layout }

@immutable
class WidgetBindingSlotSpec {
  const WidgetBindingSlotSpec({
    required this.slotKey,
    required this.defaultSignalId,
    this.semanticType = 'numeric',
    this.isTelemetrySignal = true,
  });

  final String slotKey;
  final String defaultSignalId;
  final String semanticType;
  final bool isTelemetrySignal;
}

/// Declares which editor inspector sections/controls apply to a widget type.
@immutable
class WidgetCapabilities {
  const WidgetCapabilities({
    this.supportsSignalBindings = true,
    this.supportsNumericRange = true,
    this.supportsPrecision = true,
    this.supportsThresholds = true,
    this.supportsRedline = false,
    this.supportsAutoScale = false,
    this.supportsUnitOverride = true,
    this.supportsDisplayFlags = true,
    this.supportsCustomText = false,
    this.supportsTemplate = false,
    this.supportsAccentColor = true,
  });

  final bool supportsSignalBindings;
  final bool supportsNumericRange;
  final bool supportsPrecision;
  final bool supportsThresholds;
  final bool supportsRedline;
  final bool supportsAutoScale;
  final bool supportsUnitOverride;
  final bool supportsDisplayFlags;
  final bool supportsCustomText;
  final bool supportsTemplate;
  final bool supportsAccentColor;

  bool get supportsAlertsTab => supportsThresholds;
}

@immutable
class DashboardWidgetSpec {
  const DashboardWidgetSpec({
    required this.type,
    required this.category,
    required this.defaultRect,
    this.minWidth = 4,
    this.minHeight = 4,
    this.bindingSlots = const <WidgetBindingSlotSpec>[],
    this.capabilities = const WidgetCapabilities(),
    this.showInPalette = true,
  });

  final String type;
  final DashboardWidgetCategory category;
  final DashboardRect defaultRect;
  final int minWidth;
  final int minHeight;
  final List<WidgetBindingSlotSpec> bindingSlots;
  final WidgetCapabilities capabilities;
  final bool showInPalette;

  Map<String, String> defaultBindings() => <String, String>{
    for (final slot in bindingSlots) slot.slotKey: slot.defaultSignalId,
  };

  Map<String, dynamic> defaultSettings({
    String? primarySignalId,
    String? templateId,
  }) {
    final resolvedSignalId =
        primarySignalId ??
        (bindingSlots.isNotEmpty ? bindingSlots.first.defaultSignalId : null);
    final signal = resolvedSignalId == null
        ? null
        : SignalCatalog.byId(resolvedSignalId);

    final settings = <String, dynamic>{
      'showName': true,
      'showValue': true,
      'showUnit': true,
    };

    if (capabilities.supportsNumericRange) {
      settings['min'] = signal?.defaultMin ?? 0;
      settings['max'] = signal?.defaultMax ?? 100;
    }
    if (capabilities.supportsPrecision) {
      settings['precision'] = signal?.defaultPrecision ?? 0;
    }
    if (capabilities.supportsRedline && signal?.criticalThreshold != null) {
      settings['redline'] = signal!.criticalThreshold!;
    }
    if (capabilities.supportsThresholds) {
      settings['alertEnabled'] = false;
    }
    if (capabilities.supportsAutoScale) {
      settings['autoScale'] = true;
    }
    if (capabilities.supportsTemplate) {
      settings['template'] = templateId ?? 'classic_quad';
    }
    return settings;
  }

  Map<String, dynamic> defaultStyle({String? primarySignalId}) {
    final resolvedSignalId =
        primarySignalId ??
        (bindingSlots.isNotEmpty ? bindingSlots.first.defaultSignalId : null);
    final signal = resolvedSignalId == null
        ? null
        : SignalCatalog.byId(resolvedSignalId);
    final style = <String, dynamic>{};
    if (capabilities.supportsThresholds && signal != null) {
      if (signal.warningThreshold != null) {
        style['warningAt'] = signal.warningThreshold!;
      }
      if (signal.criticalThreshold != null) {
        style['criticalAt'] = signal.criticalThreshold!;
      }
    }
    return style;
  }
}

@immutable
class CompositeTemplateSpec {
  const CompositeTemplateSpec({
    required this.id,
    required this.defaultRect,
    required this.slots,
  });

  final String id;
  final DashboardRect defaultRect;
  final List<WidgetBindingSlotSpec> slots;
}

/// Pure Dart metadata registry for built-in dashboard widgets & cluster
/// templates. Controllers, reducers, and validators consume this directly
/// without importing Flutter UI catalogs.
abstract final class DashboardWidgetSpecs {
  static const _singleValueSlot = <WidgetBindingSlotSpec>[
    WidgetBindingSlotSpec(slotKey: 'value', defaultSignalId: 'engine_rpm'),
  ];

  static const _speedValueSlot = <WidgetBindingSlotSpec>[
    WidgetBindingSlotSpec(
      slotKey: 'value',
      defaultSignalId: 'vehicle_speed',
      semanticType: 'speed',
    ),
  ];

  static const _loadValueSlot = <WidgetBindingSlotSpec>[
    WidgetBindingSlotSpec(
      slotKey: 'value',
      defaultSignalId: 'engine_load',
      semanticType: 'percentage',
    ),
  ];

  static const _coolantValueSlot = <WidgetBindingSlotSpec>[
    WidgetBindingSlotSpec(
      slotKey: 'value',
      defaultSignalId: 'coolant_temperature',
      semanticType: 'temperature',
    ),
  ];

  static const _compositeSlots = <WidgetBindingSlotSpec>[
    WidgetBindingSlotSpec(
      slotKey: 'rpm',
      defaultSignalId: 'engine_rpm',
      semanticType: 'engine_speed',
    ),
    WidgetBindingSlotSpec(
      slotKey: 'speed',
      defaultSignalId: 'vehicle_speed',
      semanticType: 'speed',
    ),
    WidgetBindingSlotSpec(
      slotKey: 'coolant',
      defaultSignalId: 'coolant_temperature',
      semanticType: 'temperature',
    ),
    WidgetBindingSlotSpec(
      slotKey: 'load',
      defaultSignalId: 'engine_load',
      semanticType: 'percentage',
    ),
    WidgetBindingSlotSpec(
      slotKey: 'center',
      defaultSignalId: 'battery_voltage',
      semanticType: 'voltage',
    ),
  ];

  static const all = <DashboardWidgetSpec>[
    DashboardWidgetSpec(
      type: 'numeric_value',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 22, h: 12),
      minWidth: 6,
      minHeight: 4,
      bindingSlots: _speedValueSlot,
    ),
    DashboardWidgetSpec(
      type: 'arc_gauge',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 28, h: 28),
      minWidth: 10,
      minHeight: 10,
      bindingSlots: _singleValueSlot,
      capabilities: WidgetCapabilities(supportsRedline: true),
    ),
    DashboardWidgetSpec(
      type: 'semi_gauge',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 28, h: 20),
      minWidth: 10,
      minHeight: 8,
      bindingSlots: _singleValueSlot,
      capabilities: WidgetCapabilities(supportsRedline: true),
    ),
    DashboardWidgetSpec(
      type: 'horizontal_bar',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 26, h: 8),
      minWidth: 4,
      minHeight: 3,
      bindingSlots: _coolantValueSlot,
    ),
    DashboardWidgetSpec(
      type: 'vertical_bar',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 12, h: 28),
      minWidth: 4,
      minHeight: 3,
      bindingSlots: _loadValueSlot,
      showInPalette: false,
    ),
    DashboardWidgetSpec(
      type: 'sparkline',
      category: DashboardWidgetCategory.gaugesAndBars,
      defaultRect: DashboardRect(x: 4, y: 4, w: 30, h: 14),
      minWidth: 12,
      minHeight: 6,
      bindingSlots: _singleValueSlot,
      capabilities: WidgetCapabilities(supportsAutoScale: true),
    ),
    DashboardWidgetSpec(
      type: 'status_badge',
      category: DashboardWidgetCategory.infoAndStatus,
      defaultRect: DashboardRect(x: 4, y: 4, w: 22, h: 8),
      minWidth: 8,
      minHeight: 4,
      bindingSlots: _singleValueSlot,
      capabilities: WidgetCapabilities(
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
      ),
    ),
    DashboardWidgetSpec(
      type: 'navigation_summary',
      category: DashboardWidgetCategory.infoAndStatus,
      defaultRect: DashboardRect(x: 4, y: 4, w: 34, h: 12),
      minWidth: 12,
      minHeight: 6,
      bindingSlots: <WidgetBindingSlotSpec>[
        WidgetBindingSlotSpec(
          slotKey: 'source',
          defaultSignalId: 'navigation',
          semanticType: 'navigation',
          isTelemetrySignal: false,
        ),
      ],
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
      ),
    ),
    DashboardWidgetSpec(
      type: 'trip_summary',
      category: DashboardWidgetCategory.infoAndStatus,
      defaultRect: DashboardRect(x: 4, y: 4, w: 32, h: 12),
      minWidth: 12,
      minHeight: 6,
      bindingSlots: <WidgetBindingSlotSpec>[
        WidgetBindingSlotSpec(
          slotKey: 'source',
          defaultSignalId: 'recording',
          semanticType: 'recording',
          isTelemetrySignal: false,
        ),
      ],
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
      ),
    ),
    DashboardWidgetSpec(
      type: 'dtc_summary',
      category: DashboardWidgetCategory.infoAndStatus,
      defaultRect: DashboardRect(x: 4, y: 4, w: 26, h: 10),
      minWidth: 10,
      minHeight: 6,
      bindingSlots: <WidgetBindingSlotSpec>[
        WidgetBindingSlotSpec(
          slotKey: 'source',
          defaultSignalId: 'diagnostics',
          semanticType: 'diagnostics',
          isTelemetrySignal: false,
        ),
      ],
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
      ),
    ),
    DashboardWidgetSpec(
      type: 'text_label',
      category: DashboardWidgetCategory.infoAndStatus,
      defaultRect: DashboardRect(x: 4, y: 4, w: 22, h: 8),
      minWidth: 4,
      minHeight: 3,
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
        supportsCustomText: true,
      ),
    ),
    DashboardWidgetSpec(
      type: 'composite_gauge',
      category: DashboardWidgetCategory.composite,
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 34),
      minWidth: 24,
      minHeight: 16,
      bindingSlots: _compositeSlots,
      capabilities: WidgetCapabilities(
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
        supportsTemplate: true,
      ),
      showInPalette: false,
    ),
    DashboardWidgetSpec(
      type: 'container',
      category: DashboardWidgetCategory.layout,
      defaultRect: DashboardRect(x: 4, y: 4, w: 30, h: 20),
      minWidth: 6,
      minHeight: 6,
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
      ),
      showInPalette: false,
    ),
    DashboardWidgetSpec(
      type: 'spacer',
      category: DashboardWidgetCategory.layout,
      defaultRect: DashboardRect(x: 4, y: 4, w: 10, h: 6),
      minWidth: 2,
      minHeight: 2,
      capabilities: WidgetCapabilities(
        supportsSignalBindings: false,
        supportsNumericRange: false,
        supportsPrecision: false,
        supportsThresholds: false,
        supportsUnitOverride: false,
        supportsDisplayFlags: false,
        supportsAccentColor: false,
      ),
      showInPalette: false,
    ),
  ];

  static const compositeTemplates = <CompositeTemplateSpec>[
    CompositeTemplateSpec(
      id: 'classic_quad',
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 34),
      slots: _compositeSlots,
    ),
    CompositeTemplateSpec(
      id: 'audi_sport',
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 34),
      slots: _compositeSlots,
    ),
    CompositeTemplateSpec(
      id: 'twin_dial',
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 34),
      slots: _compositeSlots,
    ),
    CompositeTemplateSpec(
      id: 'digital_dash',
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 34),
      slots: _compositeSlots,
    ),
    CompositeTemplateSpec(
      id: 'track_digital',
      defaultRect: DashboardRect(x: 4, y: 4, w: 64, h: 32),
      slots: _compositeSlots,
    ),
  ];

  static final Map<String, DashboardWidgetSpec> _byType =
      <String, DashboardWidgetSpec>{for (final spec in all) spec.type: spec};

  static const _fallbackSpec = DashboardWidgetSpec(
    type: 'unknown',
    category: DashboardWidgetCategory.layout,
    defaultRect: DashboardRect(x: 4, y: 4, w: 20, h: 10),
    showInPalette: false,
  );

  static DashboardWidgetSpec of(String type) {
    final normalized = type == 'linear_bar' ? 'horizontal_bar' : type;
    return _byType[normalized] ?? _fallbackSpec;
  }

  static List<DashboardWidgetSpec> byCategory(
    DashboardWidgetCategory category,
  ) => all
      .where((spec) => spec.showInPalette && spec.category == category)
      .toList(growable: false);

  static DashboardRect defaultRect(String type, {String? templateId}) {
    if (type == 'composite_gauge' && templateId != null) {
      for (final template in compositeTemplates) {
        if (template.id == templateId) return template.defaultRect;
      }
    }
    return of(type).defaultRect;
  }

  static Map<String, String> defaultBindings(String type) =>
      of(type).defaultBindings();

  static Map<String, dynamic> defaultSettings(
    String type, {
    String? primarySignalId,
    String? templateId,
  }) => of(
    type,
  ).defaultSettings(primarySignalId: primarySignalId, templateId: templateId);

  static Map<String, dynamic> defaultStyle(
    String type, {
    String? primarySignalId,
  }) => of(type).defaultStyle(primarySignalId: primarySignalId);
}
