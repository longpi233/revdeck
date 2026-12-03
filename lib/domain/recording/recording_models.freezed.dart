// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recording_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DriveSession _$DriveSessionFromJson(Map<String, dynamic> json) {
  return _DriveSession.fromJson(json);
}

/// @nodoc
mixin _$DriveSession {
  String get id => throw _privateConstructorUsedError;
  DateTime get startedAt => throw _privateConstructorUsedError;
  DateTime? get endedAt => throw _privateConstructorUsedError;
  int get sampleCount => throw _privateConstructorUsedError;
  String? get sourceLabel => throw _privateConstructorUsedError;
  String? get adapterName => throw _privateConstructorUsedError;

  /// Serializes this DriveSession to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DriveSession
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DriveSessionCopyWith<DriveSession> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DriveSessionCopyWith<$Res> {
  factory $DriveSessionCopyWith(
    DriveSession value,
    $Res Function(DriveSession) then,
  ) = _$DriveSessionCopyWithImpl<$Res, DriveSession>;
  @useResult
  $Res call({
    String id,
    DateTime startedAt,
    DateTime? endedAt,
    int sampleCount,
    String? sourceLabel,
    String? adapterName,
  });
}

/// @nodoc
class _$DriveSessionCopyWithImpl<$Res, $Val extends DriveSession>
    implements $DriveSessionCopyWith<$Res> {
  _$DriveSessionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DriveSession
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? sampleCount = null,
    Object? sourceLabel = freezed,
    Object? adapterName = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            startedAt: null == startedAt
                ? _value.startedAt
                : startedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endedAt: freezed == endedAt
                ? _value.endedAt
                : endedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            sampleCount: null == sampleCount
                ? _value.sampleCount
                : sampleCount // ignore: cast_nullable_to_non_nullable
                      as int,
            sourceLabel: freezed == sourceLabel
                ? _value.sourceLabel
                : sourceLabel // ignore: cast_nullable_to_non_nullable
                      as String?,
            adapterName: freezed == adapterName
                ? _value.adapterName
                : adapterName // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DriveSessionImplCopyWith<$Res>
    implements $DriveSessionCopyWith<$Res> {
  factory _$$DriveSessionImplCopyWith(
    _$DriveSessionImpl value,
    $Res Function(_$DriveSessionImpl) then,
  ) = __$$DriveSessionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    DateTime startedAt,
    DateTime? endedAt,
    int sampleCount,
    String? sourceLabel,
    String? adapterName,
  });
}

/// @nodoc
class __$$DriveSessionImplCopyWithImpl<$Res>
    extends _$DriveSessionCopyWithImpl<$Res, _$DriveSessionImpl>
    implements _$$DriveSessionImplCopyWith<$Res> {
  __$$DriveSessionImplCopyWithImpl(
    _$DriveSessionImpl _value,
    $Res Function(_$DriveSessionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DriveSession
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? sampleCount = null,
    Object? sourceLabel = freezed,
    Object? adapterName = freezed,
  }) {
    return _then(
      _$DriveSessionImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        startedAt: null == startedAt
            ? _value.startedAt
            : startedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endedAt: freezed == endedAt
            ? _value.endedAt
            : endedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        sampleCount: null == sampleCount
            ? _value.sampleCount
            : sampleCount // ignore: cast_nullable_to_non_nullable
                  as int,
        sourceLabel: freezed == sourceLabel
            ? _value.sourceLabel
            : sourceLabel // ignore: cast_nullable_to_non_nullable
                  as String?,
        adapterName: freezed == adapterName
            ? _value.adapterName
            : adapterName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DriveSessionImpl implements _DriveSession {
  const _$DriveSessionImpl({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.sampleCount = 0,
    this.sourceLabel,
    this.adapterName,
  });

  factory _$DriveSessionImpl.fromJson(Map<String, dynamic> json) =>
      _$$DriveSessionImplFromJson(json);

  @override
  final String id;
  @override
  final DateTime startedAt;
  @override
  final DateTime? endedAt;
  @override
  @JsonKey()
  final int sampleCount;
  @override
  final String? sourceLabel;
  @override
  final String? adapterName;

  @override
  String toString() {
    return 'DriveSession(id: $id, startedAt: $startedAt, endedAt: $endedAt, sampleCount: $sampleCount, sourceLabel: $sourceLabel, adapterName: $adapterName)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DriveSessionImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.startedAt, startedAt) ||
                other.startedAt == startedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt) &&
            (identical(other.sampleCount, sampleCount) ||
                other.sampleCount == sampleCount) &&
            (identical(other.sourceLabel, sourceLabel) ||
                other.sourceLabel == sourceLabel) &&
            (identical(other.adapterName, adapterName) ||
                other.adapterName == adapterName));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    startedAt,
    endedAt,
    sampleCount,
    sourceLabel,
    adapterName,
  );

  /// Create a copy of DriveSession
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DriveSessionImplCopyWith<_$DriveSessionImpl> get copyWith =>
      __$$DriveSessionImplCopyWithImpl<_$DriveSessionImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DriveSessionImplToJson(this);
  }
}

abstract class _DriveSession implements DriveSession {
  const factory _DriveSession({
    required final String id,
    required final DateTime startedAt,
    final DateTime? endedAt,
    final int sampleCount,
    final String? sourceLabel,
    final String? adapterName,
  }) = _$DriveSessionImpl;

  factory _DriveSession.fromJson(Map<String, dynamic> json) =
      _$DriveSessionImpl.fromJson;

  @override
  String get id;
  @override
  DateTime get startedAt;
  @override
  DateTime? get endedAt;
  @override
  int get sampleCount;
  @override
  String? get sourceLabel;
  @override
  String? get adapterName;

  /// Create a copy of DriveSession
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DriveSessionImplCopyWith<_$DriveSessionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
