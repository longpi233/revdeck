// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'diagnostic_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DiagnosticTroubleCode _$DiagnosticTroubleCodeFromJson(
  Map<String, dynamic> json,
) {
  return _DiagnosticTroubleCode.fromJson(json);
}

/// @nodoc
mixin _$DiagnosticTroubleCode {
  String get code => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime get readAt => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;

  /// Serializes this DiagnosticTroubleCode to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DiagnosticTroubleCode
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DiagnosticTroubleCodeCopyWith<DiagnosticTroubleCode> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DiagnosticTroubleCodeCopyWith<$Res> {
  factory $DiagnosticTroubleCodeCopyWith(
    DiagnosticTroubleCode value,
    $Res Function(DiagnosticTroubleCode) then,
  ) = _$DiagnosticTroubleCodeCopyWithImpl<$Res, DiagnosticTroubleCode>;
  @useResult
  $Res call({String code, String status, DateTime readAt, String? description});
}

/// @nodoc
class _$DiagnosticTroubleCodeCopyWithImpl<
  $Res,
  $Val extends DiagnosticTroubleCode
>
    implements $DiagnosticTroubleCodeCopyWith<$Res> {
  _$DiagnosticTroubleCodeCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DiagnosticTroubleCode
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? status = null,
    Object? readAt = null,
    Object? description = freezed,
  }) {
    return _then(
      _value.copyWith(
            code: null == code
                ? _value.code
                : code // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            readAt: null == readAt
                ? _value.readAt
                : readAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DiagnosticTroubleCodeImplCopyWith<$Res>
    implements $DiagnosticTroubleCodeCopyWith<$Res> {
  factory _$$DiagnosticTroubleCodeImplCopyWith(
    _$DiagnosticTroubleCodeImpl value,
    $Res Function(_$DiagnosticTroubleCodeImpl) then,
  ) = __$$DiagnosticTroubleCodeImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String code, String status, DateTime readAt, String? description});
}

/// @nodoc
class __$$DiagnosticTroubleCodeImplCopyWithImpl<$Res>
    extends
        _$DiagnosticTroubleCodeCopyWithImpl<$Res, _$DiagnosticTroubleCodeImpl>
    implements _$$DiagnosticTroubleCodeImplCopyWith<$Res> {
  __$$DiagnosticTroubleCodeImplCopyWithImpl(
    _$DiagnosticTroubleCodeImpl _value,
    $Res Function(_$DiagnosticTroubleCodeImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DiagnosticTroubleCode
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? status = null,
    Object? readAt = null,
    Object? description = freezed,
  }) {
    return _then(
      _$DiagnosticTroubleCodeImpl(
        code: null == code
            ? _value.code
            : code // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        readAt: null == readAt
            ? _value.readAt
            : readAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DiagnosticTroubleCodeImpl implements _DiagnosticTroubleCode {
  const _$DiagnosticTroubleCodeImpl({
    required this.code,
    required this.status,
    required this.readAt,
    this.description,
  });

  factory _$DiagnosticTroubleCodeImpl.fromJson(Map<String, dynamic> json) =>
      _$$DiagnosticTroubleCodeImplFromJson(json);

  @override
  final String code;
  @override
  final String status;
  @override
  final DateTime readAt;
  @override
  final String? description;

  @override
  String toString() {
    return 'DiagnosticTroubleCode(code: $code, status: $status, readAt: $readAt, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DiagnosticTroubleCodeImpl &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.readAt, readAt) || other.readAt == readAt) &&
            (identical(other.description, description) ||
                other.description == description));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, code, status, readAt, description);

  /// Create a copy of DiagnosticTroubleCode
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DiagnosticTroubleCodeImplCopyWith<_$DiagnosticTroubleCodeImpl>
  get copyWith =>
      __$$DiagnosticTroubleCodeImplCopyWithImpl<_$DiagnosticTroubleCodeImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DiagnosticTroubleCodeImplToJson(this);
  }
}

abstract class _DiagnosticTroubleCode implements DiagnosticTroubleCode {
  const factory _DiagnosticTroubleCode({
    required final String code,
    required final String status,
    required final DateTime readAt,
    final String? description,
  }) = _$DiagnosticTroubleCodeImpl;

  factory _DiagnosticTroubleCode.fromJson(Map<String, dynamic> json) =
      _$DiagnosticTroubleCodeImpl.fromJson;

  @override
  String get code;
  @override
  String get status;
  @override
  DateTime get readAt;
  @override
  String? get description;

  /// Create a copy of DiagnosticTroubleCode
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DiagnosticTroubleCodeImplCopyWith<_$DiagnosticTroubleCodeImpl>
  get copyWith => throw _privateConstructorUsedError;
}
