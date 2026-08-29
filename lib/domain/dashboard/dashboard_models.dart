import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'dashboard_models.freezed.dart';
part 'dashboard_models.g.dart';

@freezed
class DashboardRect with _$DashboardRect {
  const factory DashboardRect({
    required int x,
    required int y,
    required int w,
    required int h,
  }) = _DashboardRect;

  factory DashboardRect.fromJson(Map<String, dynamic> json) =>
      _$DashboardRectFromJson(json);
}

@freezed
class DashboardCanvas with _$DashboardCanvas {
  const factory DashboardCanvas({
    required int columns,
    required int rowHeight,
    required int gap,
  }) = _DashboardCanvas;

  factory DashboardCanvas.fromJson(Map<String, dynamic> json) =>
      _$DashboardCanvasFromJson(json);
}

@freezed
class DashboardItem with _$DashboardItem {
  const factory DashboardItem({
    required String id,
    required String type,
    required DashboardRect rect,
    @Default(0) int zIndex,
    @Default(<String, String>{}) Map<String, String> bindings,
    @Default(<String, dynamic>{}) Map<String, dynamic> settings,
    @Default(<String, dynamic>{}) Map<String, dynamic> style,
    @Default(true) bool visible,
    @Default(false) bool locked,
    @Default(<DashboardItem>[]) List<DashboardItem> children,
  }) = _DashboardItem;

  factory DashboardItem.fromJson(Map<String, dynamic> json) =>
      _$DashboardItemFromJson(json);
}

@freezed
class DashboardLayout with _$DashboardLayout {
  const factory DashboardLayout({
    required int schemaVersion,
    required String id,
    required String name,
    required DashboardCanvas canvas,
    required List<DashboardItem> items,
  }) = _DashboardLayout;

  factory DashboardLayout.fromJson(Map<String, dynamic> json) =>
      _$DashboardLayoutFromJson(json);

  factory DashboardLayout.fromJsonString(String source) =>
      DashboardLayout.fromJson(jsonDecode(source) as Map<String, dynamic>);

  const DashboardLayout._();

  int get columns => canvas.columns;
  int get rowHeight => canvas.rowHeight;
  int get gap => canvas.gap;
}

enum DashboardWidgetType {
  numericValue,
  arcGauge,
  semiGauge,
  horizontalBar,
  verticalBar,
  sparkline,
  statusBadge,
  tripSummary,
  dtcSummary,
  navigationSummary,
  textLabel,
  container,
  compositeGauge,
  spacer,
}
