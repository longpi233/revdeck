// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dashboard_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DashboardRect _$DashboardRectFromJson(Map<String, dynamic> json) {
  return _DashboardRect.fromJson(json);
}

/// @nodoc
mixin _$DashboardRect {
  int get x => throw _privateConstructorUsedError;
  int get y => throw _privateConstructorUsedError;
  int get w => throw _privateConstructorUsedError;
  int get h => throw _privateConstructorUsedError;

  /// Serializes this DashboardRect to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DashboardRect
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DashboardRectCopyWith<DashboardRect> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DashboardRectCopyWith<$Res> {
  factory $DashboardRectCopyWith(
    DashboardRect value,
    $Res Function(DashboardRect) then,
  ) = _$DashboardRectCopyWithImpl<$Res, DashboardRect>;
  @useResult
  $Res call({int x, int y, int w, int h});
}

/// @nodoc
class _$DashboardRectCopyWithImpl<$Res, $Val extends DashboardRect>
    implements $DashboardRectCopyWith<$Res> {
  _$DashboardRectCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DashboardRect
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? x = null,
    Object? y = null,
    Object? w = null,
    Object? h = null,
  }) {
    return _then(
      _value.copyWith(
            x: null == x
                ? _value.x
                : x // ignore: cast_nullable_to_non_nullable
                      as int,
            y: null == y
                ? _value.y
                : y // ignore: cast_nullable_to_non_nullable
                      as int,
            w: null == w
                ? _value.w
                : w // ignore: cast_nullable_to_non_nullable
                      as int,
            h: null == h
                ? _value.h
                : h // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DashboardRectImplCopyWith<$Res>
    implements $DashboardRectCopyWith<$Res> {
  factory _$$DashboardRectImplCopyWith(
    _$DashboardRectImpl value,
    $Res Function(_$DashboardRectImpl) then,
  ) = __$$DashboardRectImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int x, int y, int w, int h});
}

/// @nodoc
class __$$DashboardRectImplCopyWithImpl<$Res>
    extends _$DashboardRectCopyWithImpl<$Res, _$DashboardRectImpl>
    implements _$$DashboardRectImplCopyWith<$Res> {
  __$$DashboardRectImplCopyWithImpl(
    _$DashboardRectImpl _value,
    $Res Function(_$DashboardRectImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DashboardRect
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? x = null,
    Object? y = null,
    Object? w = null,
    Object? h = null,
  }) {
    return _then(
      _$DashboardRectImpl(
        x: null == x
            ? _value.x
            : x // ignore: cast_nullable_to_non_nullable
                  as int,
        y: null == y
            ? _value.y
            : y // ignore: cast_nullable_to_non_nullable
                  as int,
        w: null == w
            ? _value.w
            : w // ignore: cast_nullable_to_non_nullable
                  as int,
        h: null == h
            ? _value.h
            : h // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DashboardRectImpl implements _DashboardRect {
  const _$DashboardRectImpl({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  factory _$DashboardRectImpl.fromJson(Map<String, dynamic> json) =>
      _$$DashboardRectImplFromJson(json);

  @override
  final int x;
  @override
  final int y;
  @override
  final int w;
  @override
  final int h;

  @override
  String toString() {
    return 'DashboardRect(x: $x, y: $y, w: $w, h: $h)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DashboardRectImpl &&
            (identical(other.x, x) || other.x == x) &&
            (identical(other.y, y) || other.y == y) &&
            (identical(other.w, w) || other.w == w) &&
            (identical(other.h, h) || other.h == h));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, x, y, w, h);

  /// Create a copy of DashboardRect
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DashboardRectImplCopyWith<_$DashboardRectImpl> get copyWith =>
      __$$DashboardRectImplCopyWithImpl<_$DashboardRectImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DashboardRectImplToJson(this);
  }
}

abstract class _DashboardRect implements DashboardRect {
  const factory _DashboardRect({
    required final int x,
    required final int y,
    required final int w,
    required final int h,
  }) = _$DashboardRectImpl;

  factory _DashboardRect.fromJson(Map<String, dynamic> json) =
      _$DashboardRectImpl.fromJson;

  @override
  int get x;
  @override
  int get y;
  @override
  int get w;
  @override
  int get h;

  /// Create a copy of DashboardRect
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DashboardRectImplCopyWith<_$DashboardRectImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DashboardCanvas _$DashboardCanvasFromJson(Map<String, dynamic> json) {
  return _DashboardCanvas.fromJson(json);
}

/// @nodoc
mixin _$DashboardCanvas {
  int get columns => throw _privateConstructorUsedError;
  int get rowHeight => throw _privateConstructorUsedError;
  int get gap => throw _privateConstructorUsedError;

  /// Serializes this DashboardCanvas to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DashboardCanvas
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DashboardCanvasCopyWith<DashboardCanvas> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DashboardCanvasCopyWith<$Res> {
  factory $DashboardCanvasCopyWith(
    DashboardCanvas value,
    $Res Function(DashboardCanvas) then,
  ) = _$DashboardCanvasCopyWithImpl<$Res, DashboardCanvas>;
  @useResult
  $Res call({int columns, int rowHeight, int gap});
}

/// @nodoc
class _$DashboardCanvasCopyWithImpl<$Res, $Val extends DashboardCanvas>
    implements $DashboardCanvasCopyWith<$Res> {
  _$DashboardCanvasCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DashboardCanvas
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? columns = null,
    Object? rowHeight = null,
    Object? gap = null,
  }) {
    return _then(
      _value.copyWith(
            columns: null == columns
                ? _value.columns
                : columns // ignore: cast_nullable_to_non_nullable
                      as int,
            rowHeight: null == rowHeight
                ? _value.rowHeight
                : rowHeight // ignore: cast_nullable_to_non_nullable
                      as int,
            gap: null == gap
                ? _value.gap
                : gap // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DashboardCanvasImplCopyWith<$Res>
    implements $DashboardCanvasCopyWith<$Res> {
  factory _$$DashboardCanvasImplCopyWith(
    _$DashboardCanvasImpl value,
    $Res Function(_$DashboardCanvasImpl) then,
  ) = __$$DashboardCanvasImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int columns, int rowHeight, int gap});
}

/// @nodoc
class __$$DashboardCanvasImplCopyWithImpl<$Res>
    extends _$DashboardCanvasCopyWithImpl<$Res, _$DashboardCanvasImpl>
    implements _$$DashboardCanvasImplCopyWith<$Res> {
  __$$DashboardCanvasImplCopyWithImpl(
    _$DashboardCanvasImpl _value,
    $Res Function(_$DashboardCanvasImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DashboardCanvas
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? columns = null,
    Object? rowHeight = null,
    Object? gap = null,
  }) {
    return _then(
      _$DashboardCanvasImpl(
        columns: null == columns
            ? _value.columns
            : columns // ignore: cast_nullable_to_non_nullable
                  as int,
        rowHeight: null == rowHeight
            ? _value.rowHeight
            : rowHeight // ignore: cast_nullable_to_non_nullable
                  as int,
        gap: null == gap
            ? _value.gap
            : gap // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DashboardCanvasImpl implements _DashboardCanvas {
  const _$DashboardCanvasImpl({
    required this.columns,
    required this.rowHeight,
    required this.gap,
  });

  factory _$DashboardCanvasImpl.fromJson(Map<String, dynamic> json) =>
      _$$DashboardCanvasImplFromJson(json);

  @override
  final int columns;
  @override
  final int rowHeight;
  @override
  final int gap;

  @override
  String toString() {
    return 'DashboardCanvas(columns: $columns, rowHeight: $rowHeight, gap: $gap)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DashboardCanvasImpl &&
            (identical(other.columns, columns) || other.columns == columns) &&
            (identical(other.rowHeight, rowHeight) ||
                other.rowHeight == rowHeight) &&
            (identical(other.gap, gap) || other.gap == gap));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, columns, rowHeight, gap);

  /// Create a copy of DashboardCanvas
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DashboardCanvasImplCopyWith<_$DashboardCanvasImpl> get copyWith =>
      __$$DashboardCanvasImplCopyWithImpl<_$DashboardCanvasImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DashboardCanvasImplToJson(this);
  }
}

abstract class _DashboardCanvas implements DashboardCanvas {
  const factory _DashboardCanvas({
    required final int columns,
    required final int rowHeight,
    required final int gap,
  }) = _$DashboardCanvasImpl;

  factory _DashboardCanvas.fromJson(Map<String, dynamic> json) =
      _$DashboardCanvasImpl.fromJson;

  @override
  int get columns;
  @override
  int get rowHeight;
  @override
  int get gap;

  /// Create a copy of DashboardCanvas
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DashboardCanvasImplCopyWith<_$DashboardCanvasImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DashboardItem _$DashboardItemFromJson(Map<String, dynamic> json) {
  return _DashboardItem.fromJson(json);
}

/// @nodoc
mixin _$DashboardItem {
  String get id => throw _privateConstructorUsedError;
  String get type => throw _privateConstructorUsedError;
  DashboardRect get rect => throw _privateConstructorUsedError;
  int get zIndex => throw _privateConstructorUsedError;
  Map<String, String> get bindings => throw _privateConstructorUsedError;
  Map<String, dynamic> get settings => throw _privateConstructorUsedError;
  Map<String, dynamic> get style => throw _privateConstructorUsedError;
  bool get visible => throw _privateConstructorUsedError;
  bool get locked => throw _privateConstructorUsedError;
  List<DashboardItem> get children => throw _privateConstructorUsedError;

  /// Serializes this DashboardItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DashboardItemCopyWith<DashboardItem> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DashboardItemCopyWith<$Res> {
  factory $DashboardItemCopyWith(
    DashboardItem value,
    $Res Function(DashboardItem) then,
  ) = _$DashboardItemCopyWithImpl<$Res, DashboardItem>;
  @useResult
  $Res call({
    String id,
    String type,
    DashboardRect rect,
    int zIndex,
    Map<String, String> bindings,
    Map<String, dynamic> settings,
    Map<String, dynamic> style,
    bool visible,
    bool locked,
    List<DashboardItem> children,
  });

  $DashboardRectCopyWith<$Res> get rect;
}

/// @nodoc
class _$DashboardItemCopyWithImpl<$Res, $Val extends DashboardItem>
    implements $DashboardItemCopyWith<$Res> {
  _$DashboardItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? rect = null,
    Object? zIndex = null,
    Object? bindings = null,
    Object? settings = null,
    Object? style = null,
    Object? visible = null,
    Object? locked = null,
    Object? children = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as String,
            rect: null == rect
                ? _value.rect
                : rect // ignore: cast_nullable_to_non_nullable
                      as DashboardRect,
            zIndex: null == zIndex
                ? _value.zIndex
                : zIndex // ignore: cast_nullable_to_non_nullable
                      as int,
            bindings: null == bindings
                ? _value.bindings
                : bindings // ignore: cast_nullable_to_non_nullable
                      as Map<String, String>,
            settings: null == settings
                ? _value.settings
                : settings // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            style: null == style
                ? _value.style
                : style // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            visible: null == visible
                ? _value.visible
                : visible // ignore: cast_nullable_to_non_nullable
                      as bool,
            locked: null == locked
                ? _value.locked
                : locked // ignore: cast_nullable_to_non_nullable
                      as bool,
            children: null == children
                ? _value.children
                : children // ignore: cast_nullable_to_non_nullable
                      as List<DashboardItem>,
          )
          as $Val,
    );
  }

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DashboardRectCopyWith<$Res> get rect {
    return $DashboardRectCopyWith<$Res>(_value.rect, (value) {
      return _then(_value.copyWith(rect: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$DashboardItemImplCopyWith<$Res>
    implements $DashboardItemCopyWith<$Res> {
  factory _$$DashboardItemImplCopyWith(
    _$DashboardItemImpl value,
    $Res Function(_$DashboardItemImpl) then,
  ) = __$$DashboardItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String type,
    DashboardRect rect,
    int zIndex,
    Map<String, String> bindings,
    Map<String, dynamic> settings,
    Map<String, dynamic> style,
    bool visible,
    bool locked,
    List<DashboardItem> children,
  });

  @override
  $DashboardRectCopyWith<$Res> get rect;
}

/// @nodoc
class __$$DashboardItemImplCopyWithImpl<$Res>
    extends _$DashboardItemCopyWithImpl<$Res, _$DashboardItemImpl>
    implements _$$DashboardItemImplCopyWith<$Res> {
  __$$DashboardItemImplCopyWithImpl(
    _$DashboardItemImpl _value,
    $Res Function(_$DashboardItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? rect = null,
    Object? zIndex = null,
    Object? bindings = null,
    Object? settings = null,
    Object? style = null,
    Object? visible = null,
    Object? locked = null,
    Object? children = null,
  }) {
    return _then(
      _$DashboardItemImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        rect: null == rect
            ? _value.rect
            : rect // ignore: cast_nullable_to_non_nullable
                  as DashboardRect,
        zIndex: null == zIndex
            ? _value.zIndex
            : zIndex // ignore: cast_nullable_to_non_nullable
                  as int,
        bindings: null == bindings
            ? _value._bindings
            : bindings // ignore: cast_nullable_to_non_nullable
                  as Map<String, String>,
        settings: null == settings
            ? _value._settings
            : settings // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        style: null == style
            ? _value._style
            : style // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        visible: null == visible
            ? _value.visible
            : visible // ignore: cast_nullable_to_non_nullable
                  as bool,
        locked: null == locked
            ? _value.locked
            : locked // ignore: cast_nullable_to_non_nullable
                  as bool,
        children: null == children
            ? _value._children
            : children // ignore: cast_nullable_to_non_nullable
                  as List<DashboardItem>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DashboardItemImpl implements _DashboardItem {
  const _$DashboardItemImpl({
    required this.id,
    required this.type,
    required this.rect,
    this.zIndex = 0,
    final Map<String, String> bindings = const <String, String>{},
    final Map<String, dynamic> settings = const <String, dynamic>{},
    final Map<String, dynamic> style = const <String, dynamic>{},
    this.visible = true,
    this.locked = false,
    final List<DashboardItem> children = const <DashboardItem>[],
  }) : _bindings = bindings,
       _settings = settings,
       _style = style,
       _children = children;

  factory _$DashboardItemImpl.fromJson(Map<String, dynamic> json) =>
      _$$DashboardItemImplFromJson(json);

  @override
  final String id;
  @override
  final String type;
  @override
  final DashboardRect rect;
  @override
  @JsonKey()
  final int zIndex;
  final Map<String, String> _bindings;
  @override
  @JsonKey()
  Map<String, String> get bindings {
    if (_bindings is EqualUnmodifiableMapView) return _bindings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_bindings);
  }

  final Map<String, dynamic> _settings;
  @override
  @JsonKey()
  Map<String, dynamic> get settings {
    if (_settings is EqualUnmodifiableMapView) return _settings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_settings);
  }

  final Map<String, dynamic> _style;
  @override
  @JsonKey()
  Map<String, dynamic> get style {
    if (_style is EqualUnmodifiableMapView) return _style;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_style);
  }

  @override
  @JsonKey()
  final bool visible;
  @override
  @JsonKey()
  final bool locked;
  final List<DashboardItem> _children;
  @override
  @JsonKey()
  List<DashboardItem> get children {
    if (_children is EqualUnmodifiableListView) return _children;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_children);
  }

  @override
  String toString() {
    return 'DashboardItem(id: $id, type: $type, rect: $rect, zIndex: $zIndex, bindings: $bindings, settings: $settings, style: $style, visible: $visible, locked: $locked, children: $children)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DashboardItemImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.rect, rect) || other.rect == rect) &&
            (identical(other.zIndex, zIndex) || other.zIndex == zIndex) &&
            const DeepCollectionEquality().equals(other._bindings, _bindings) &&
            const DeepCollectionEquality().equals(other._settings, _settings) &&
            const DeepCollectionEquality().equals(other._style, _style) &&
            (identical(other.visible, visible) || other.visible == visible) &&
            (identical(other.locked, locked) || other.locked == locked) &&
            const DeepCollectionEquality().equals(other._children, _children));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    type,
    rect,
    zIndex,
    const DeepCollectionEquality().hash(_bindings),
    const DeepCollectionEquality().hash(_settings),
    const DeepCollectionEquality().hash(_style),
    visible,
    locked,
    const DeepCollectionEquality().hash(_children),
  );

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DashboardItemImplCopyWith<_$DashboardItemImpl> get copyWith =>
      __$$DashboardItemImplCopyWithImpl<_$DashboardItemImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DashboardItemImplToJson(this);
  }
}

abstract class _DashboardItem implements DashboardItem {
  const factory _DashboardItem({
    required final String id,
    required final String type,
    required final DashboardRect rect,
    final int zIndex,
    final Map<String, String> bindings,
    final Map<String, dynamic> settings,
    final Map<String, dynamic> style,
    final bool visible,
    final bool locked,
    final List<DashboardItem> children,
  }) = _$DashboardItemImpl;

  factory _DashboardItem.fromJson(Map<String, dynamic> json) =
      _$DashboardItemImpl.fromJson;

  @override
  String get id;
  @override
  String get type;
  @override
  DashboardRect get rect;
  @override
  int get zIndex;
  @override
  Map<String, String> get bindings;
  @override
  Map<String, dynamic> get settings;
  @override
  Map<String, dynamic> get style;
  @override
  bool get visible;
  @override
  bool get locked;
  @override
  List<DashboardItem> get children;

  /// Create a copy of DashboardItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DashboardItemImplCopyWith<_$DashboardItemImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DashboardLayout _$DashboardLayoutFromJson(Map<String, dynamic> json) {
  return _DashboardLayout.fromJson(json);
}

/// @nodoc
mixin _$DashboardLayout {
  int get schemaVersion => throw _privateConstructorUsedError;
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  DashboardCanvas get canvas => throw _privateConstructorUsedError;
  List<DashboardItem> get items => throw _privateConstructorUsedError;

  /// Serializes this DashboardLayout to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DashboardLayoutCopyWith<DashboardLayout> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DashboardLayoutCopyWith<$Res> {
  factory $DashboardLayoutCopyWith(
    DashboardLayout value,
    $Res Function(DashboardLayout) then,
  ) = _$DashboardLayoutCopyWithImpl<$Res, DashboardLayout>;
  @useResult
  $Res call({
    int schemaVersion,
    String id,
    String name,
    DashboardCanvas canvas,
    List<DashboardItem> items,
  });

  $DashboardCanvasCopyWith<$Res> get canvas;
}

/// @nodoc
class _$DashboardLayoutCopyWithImpl<$Res, $Val extends DashboardLayout>
    implements $DashboardLayoutCopyWith<$Res> {
  _$DashboardLayoutCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? schemaVersion = null,
    Object? id = null,
    Object? name = null,
    Object? canvas = null,
    Object? items = null,
  }) {
    return _then(
      _value.copyWith(
            schemaVersion: null == schemaVersion
                ? _value.schemaVersion
                : schemaVersion // ignore: cast_nullable_to_non_nullable
                      as int,
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            canvas: null == canvas
                ? _value.canvas
                : canvas // ignore: cast_nullable_to_non_nullable
                      as DashboardCanvas,
            items: null == items
                ? _value.items
                : items // ignore: cast_nullable_to_non_nullable
                      as List<DashboardItem>,
          )
          as $Val,
    );
  }

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DashboardCanvasCopyWith<$Res> get canvas {
    return $DashboardCanvasCopyWith<$Res>(_value.canvas, (value) {
      return _then(_value.copyWith(canvas: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$DashboardLayoutImplCopyWith<$Res>
    implements $DashboardLayoutCopyWith<$Res> {
  factory _$$DashboardLayoutImplCopyWith(
    _$DashboardLayoutImpl value,
    $Res Function(_$DashboardLayoutImpl) then,
  ) = __$$DashboardLayoutImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int schemaVersion,
    String id,
    String name,
    DashboardCanvas canvas,
    List<DashboardItem> items,
  });

  @override
  $DashboardCanvasCopyWith<$Res> get canvas;
}

/// @nodoc
class __$$DashboardLayoutImplCopyWithImpl<$Res>
    extends _$DashboardLayoutCopyWithImpl<$Res, _$DashboardLayoutImpl>
    implements _$$DashboardLayoutImplCopyWith<$Res> {
  __$$DashboardLayoutImplCopyWithImpl(
    _$DashboardLayoutImpl _value,
    $Res Function(_$DashboardLayoutImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? schemaVersion = null,
    Object? id = null,
    Object? name = null,
    Object? canvas = null,
    Object? items = null,
  }) {
    return _then(
      _$DashboardLayoutImpl(
        schemaVersion: null == schemaVersion
            ? _value.schemaVersion
            : schemaVersion // ignore: cast_nullable_to_non_nullable
                  as int,
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        canvas: null == canvas
            ? _value.canvas
            : canvas // ignore: cast_nullable_to_non_nullable
                  as DashboardCanvas,
        items: null == items
            ? _value._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<DashboardItem>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DashboardLayoutImpl extends _DashboardLayout {
  const _$DashboardLayoutImpl({
    required this.schemaVersion,
    required this.id,
    required this.name,
    required this.canvas,
    required final List<DashboardItem> items,
  }) : _items = items,
       super._();

  factory _$DashboardLayoutImpl.fromJson(Map<String, dynamic> json) =>
      _$$DashboardLayoutImplFromJson(json);

  @override
  final int schemaVersion;
  @override
  final String id;
  @override
  final String name;
  @override
  final DashboardCanvas canvas;
  final List<DashboardItem> _items;
  @override
  List<DashboardItem> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  String toString() {
    return 'DashboardLayout(schemaVersion: $schemaVersion, id: $id, name: $name, canvas: $canvas, items: $items)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DashboardLayoutImpl &&
            (identical(other.schemaVersion, schemaVersion) ||
                other.schemaVersion == schemaVersion) &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.canvas, canvas) || other.canvas == canvas) &&
            const DeepCollectionEquality().equals(other._items, _items));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    schemaVersion,
    id,
    name,
    canvas,
    const DeepCollectionEquality().hash(_items),
  );

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DashboardLayoutImplCopyWith<_$DashboardLayoutImpl> get copyWith =>
      __$$DashboardLayoutImplCopyWithImpl<_$DashboardLayoutImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DashboardLayoutImplToJson(this);
  }
}

abstract class _DashboardLayout extends DashboardLayout {
  const factory _DashboardLayout({
    required final int schemaVersion,
    required final String id,
    required final String name,
    required final DashboardCanvas canvas,
    required final List<DashboardItem> items,
  }) = _$DashboardLayoutImpl;
  const _DashboardLayout._() : super._();

  factory _DashboardLayout.fromJson(Map<String, dynamic> json) =
      _$DashboardLayoutImpl.fromJson;

  @override
  int get schemaVersion;
  @override
  String get id;
  @override
  String get name;
  @override
  DashboardCanvas get canvas;
  @override
  List<DashboardItem> get items;

  /// Create a copy of DashboardLayout
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DashboardLayoutImplCopyWith<_$DashboardLayoutImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
