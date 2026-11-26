import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/bar_widget.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/composite_widgets.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/gauge_widget.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/numeric_value_widget.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/sparkline_widget.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/status_widgets.dart';

export 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';

typedef DashboardWidgetBuilder =
    Widget Function(BuildContext context, DashboardWidgetContext widgetContext);

/// Maps stable widget type strings to immutable Flutter widget renderers.
/// Unknown third-party widget types render [UnknownDashboardWidget] without
/// throwing or dropping user layout JSON.
class DashboardWidgetRegistry {
  const DashboardWidgetRegistry({
    this.customBuilders = const <String, DashboardWidgetBuilder>{},
  });

  final Map<String, DashboardWidgetBuilder> customBuilders;

  Widget build(BuildContext context, DashboardWidgetContext widgetContext) {
    final custom = customBuilders[widgetContext.item.type];
    if (custom != null) return custom(context, widgetContext);

    return switch (widgetContext.item.type) {
      'numeric_value' => NumericValueWidget(contextData: widgetContext),
      'arc_gauge' => GaugeWidget(contextData: widgetContext),
      'semi_gauge' => GaugeWidget(contextData: widgetContext, semi: true),
      'horizontal_bar' || 'linear_bar' => BarWidget(contextData: widgetContext),
      'vertical_bar' => BarWidget(contextData: widgetContext, vertical: true),
      'sparkline' => SparklineWidget(contextData: widgetContext),
      'status_badge' => StatusBadgeWidget(contextData: widgetContext),
      'navigation_summary' => NavigationSummaryWidget(
        contextData: widgetContext,
      ),
      'trip_summary' => TripSummaryWidget(contextData: widgetContext),
      'dtc_summary' => DtcSummaryWidget(contextData: widgetContext),
      'text_label' => TextLabelWidget(contextData: widgetContext),
      'spacer' => const SizedBox.expand(),
      'composite_gauge' => CompositeDashboardWidget(
        contextData: widgetContext,
        registry: this,
        useTemplate: true,
      ),
      'container' => CompositeDashboardWidget(
        contextData: widgetContext,
        registry: this,
      ),
      _ => UnknownDashboardWidget(contextData: widgetContext),
    };
  }
}
