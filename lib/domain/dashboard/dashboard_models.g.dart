// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DashboardRectImpl _$$DashboardRectImplFromJson(Map<String, dynamic> json) =>
    _$DashboardRectImpl(
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      w: (json['w'] as num).toInt(),
      h: (json['h'] as num).toInt(),
    );

Map<String, dynamic> _$$DashboardRectImplToJson(_$DashboardRectImpl instance) =>
    <String, dynamic>{
      'x': instance.x,
      'y': instance.y,
      'w': instance.w,
      'h': instance.h,
    };

_$DashboardCanvasImpl _$$DashboardCanvasImplFromJson(
  Map<String, dynamic> json,
) => _$DashboardCanvasImpl(
  columns: (json['columns'] as num).toInt(),
  rowHeight: (json['rowHeight'] as num).toInt(),
  gap: (json['gap'] as num).toInt(),
);

Map<String, dynamic> _$$DashboardCanvasImplToJson(
  _$DashboardCanvasImpl instance,
) => <String, dynamic>{
  'columns': instance.columns,
  'rowHeight': instance.rowHeight,
  'gap': instance.gap,
};

_$DashboardItemImpl _$$DashboardItemImplFromJson(
  Map<String, dynamic> json,
) => _$DashboardItemImpl(
  id: json['id'] as String,
  type: json['type'] as String,
  rect: DashboardRect.fromJson(json['rect'] as Map<String, dynamic>),
  zIndex: (json['zIndex'] as num?)?.toInt() ?? 0,
  bindings:
      (json['bindings'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const <String, String>{},
  settings:
      json['settings'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  style: json['style'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  visible: json['visible'] as bool? ?? true,
  locked: json['locked'] as bool? ?? false,
  children:
      (json['children'] as List<dynamic>?)
          ?.map((e) => DashboardItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DashboardItem>[],
);

Map<String, dynamic> _$$DashboardItemImplToJson(_$DashboardItemImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'rect': instance.rect,
      'zIndex': instance.zIndex,
      'bindings': instance.bindings,
      'settings': instance.settings,
      'style': instance.style,
      'visible': instance.visible,
      'locked': instance.locked,
      'children': instance.children,
    };

_$DashboardLayoutImpl _$$DashboardLayoutImplFromJson(
  Map<String, dynamic> json,
) => _$DashboardLayoutImpl(
  schemaVersion: (json['schemaVersion'] as num).toInt(),
  id: json['id'] as String,
  name: json['name'] as String,
  canvas: DashboardCanvas.fromJson(json['canvas'] as Map<String, dynamic>),
  items: (json['items'] as List<dynamic>)
      .map((e) => DashboardItem.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$$DashboardLayoutImplToJson(
  _$DashboardLayoutImpl instance,
) => <String, dynamic>{
  'schemaVersion': instance.schemaVersion,
  'id': instance.id,
  'name': instance.name,
  'canvas': instance.canvas,
  'items': instance.items,
};
