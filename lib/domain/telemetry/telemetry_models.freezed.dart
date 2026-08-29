// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'telemetry_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TelemetrySample _$TelemetrySampleFromJson(Map<String, dynamic> json) {
  return _TelemetrySample.fromJson(json);
}

/// @nodoc
mixin _$TelemetrySample {
  String get signalId => throw _privateConstructorUsedError;
  double? get value => throw _privateConstructorUsedError;
  String get unit => throw _privateConstructorUsedError;
  DateTime get timestamp => throw _privateConstructorUsedError;
  SignalSource get source => throw _privateConstructorUsedError;
  SignalQuality get quality => throw _privateConstructorUsedError;
  String? get rawResponse => throw _privateConstructorUsedError;
  int get sequence => throw _privateConstructorUsedError;

  /// Serializes this TelemetrySample to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TelemetrySample
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TelemetrySampleCopyWith<TelemetrySample> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TelemetrySampleCopyWith<$Res> {
  factory $TelemetrySampleCopyWith(
    TelemetrySample value,
    $Res Function(TelemetrySample) then,
  ) = _$TelemetrySampleCopyWithImpl<$Res, TelemetrySample>;
  @useResult
  $Res call({
    String signalId,
    double? value,
    String unit,
    DateTime timestamp,
    SignalSource source,
    SignalQuality quality,
    String? rawResponse,
    int sequence,
  });
}

/// @nodoc
class _$TelemetrySampleCopyWithImpl<$Res, $Val extends TelemetrySample>
    implements $TelemetrySampleCopyWith<$Res> {
  _$TelemetrySampleCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TelemetrySample
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? signalId = null,
    Object? value = freezed,
    Object? unit = null,
    Object? timestamp = null,
    Object? source = null,
    Object? quality = null,
    Object? rawResponse = freezed,
    Object? sequence = null,
  }) {
    return _then(
      _value.copyWith(
            signalId: null == signalId
                ? _value.signalId
                : signalId // ignore: cast_nullable_to_non_nullable
                      as String,
            value: freezed == value
                ? _value.value
                : value // ignore: cast_nullable_to_non_nullable
                      as double?,
            unit: null == unit
                ? _value.unit
                : unit // ignore: cast_nullable_to_non_nullable
                      as String,
            timestamp: null == timestamp
                ? _value.timestamp
                : timestamp // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            source: null == source
                ? _value.source
                : source // ignore: cast_nullable_to_non_nullable
                      as SignalSource,
            quality: null == quality
                ? _value.quality
                : quality // ignore: cast_nullable_to_non_nullable
                      as SignalQuality,
            rawResponse: freezed == rawResponse
                ? _value.rawResponse
                : rawResponse // ignore: cast_nullable_to_non_nullable
                      as String?,
            sequence: null == sequence
                ? _value.sequence
                : sequence // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TelemetrySampleImplCopyWith<$Res>
    implements $TelemetrySampleCopyWith<$Res> {
  factory _$$TelemetrySampleImplCopyWith(
    _$TelemetrySampleImpl value,
    $Res Function(_$TelemetrySampleImpl) then,
  ) = __$$TelemetrySampleImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String signalId,
    double? value,
    String unit,
    DateTime timestamp,
    SignalSource source,
    SignalQuality quality,
    String? rawResponse,
    int sequence,
  });
}

/// @nodoc
class __$$TelemetrySampleImplCopyWithImpl<$Res>
    extends _$TelemetrySampleCopyWithImpl<$Res, _$TelemetrySampleImpl>
    implements _$$TelemetrySampleImplCopyWith<$Res> {
  __$$TelemetrySampleImplCopyWithImpl(
    _$TelemetrySampleImpl _value,
    $Res Function(_$TelemetrySampleImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TelemetrySample
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? signalId = null,
    Object? value = freezed,
    Object? unit = null,
    Object? timestamp = null,
    Object? source = null,
    Object? quality = null,
    Object? rawResponse = freezed,
    Object? sequence = null,
  }) {
    return _then(
      _$TelemetrySampleImpl(
        signalId: null == signalId
            ? _value.signalId
            : signalId // ignore: cast_nullable_to_non_nullable
                  as String,
        value: freezed == value
            ? _value.value
            : value // ignore: cast_nullable_to_non_nullable
                  as double?,
        unit: null == unit
            ? _value.unit
            : unit // ignore: cast_nullable_to_non_nullable
                  as String,
        timestamp: null == timestamp
            ? _value.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        source: null == source
            ? _value.source
            : source // ignore: cast_nullable_to_non_nullable
                  as SignalSource,
        quality: null == quality
            ? _value.quality
            : quality // ignore: cast_nullable_to_non_nullable
                  as SignalQuality,
        rawResponse: freezed == rawResponse
            ? _value.rawResponse
            : rawResponse // ignore: cast_nullable_to_non_nullable
                  as String?,
        sequence: null == sequence
            ? _value.sequence
            : sequence // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TelemetrySampleImpl extends _TelemetrySample {
  const _$TelemetrySampleImpl({
    required this.signalId,
    required this.value,
    required this.unit,
    required this.timestamp,
    required this.source,
    required this.quality,
    this.rawResponse,
    required this.sequence,
  }) : super._();

  factory _$TelemetrySampleImpl.fromJson(Map<String, dynamic> json) =>
      _$$TelemetrySampleImplFromJson(json);

  @override
  final String signalId;
  @override
  final double? value;
  @override
  final String unit;
  @override
  final DateTime timestamp;
  @override
  final SignalSource source;
  @override
  final SignalQuality quality;
  @override
  final String? rawResponse;
  @override
  final int sequence;

  @override
  String toString() {
    return 'TelemetrySample(signalId: $signalId, value: $value, unit: $unit, timestamp: $timestamp, source: $source, quality: $quality, rawResponse: $rawResponse, sequence: $sequence)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TelemetrySampleImpl &&
            (identical(other.signalId, signalId) ||
                other.signalId == signalId) &&
            (identical(other.value, value) || other.value == value) &&
            (identical(other.unit, unit) || other.unit == unit) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.source, source) || other.source == source) &&
            (identical(other.quality, quality) || other.quality == quality) &&
            (identical(other.rawResponse, rawResponse) ||
                other.rawResponse == rawResponse) &&
            (identical(other.sequence, sequence) ||
                other.sequence == sequence));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    signalId,
    value,
    unit,
    timestamp,
    source,
    quality,
    rawResponse,
    sequence,
  );

  /// Create a copy of TelemetrySample
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TelemetrySampleImplCopyWith<_$TelemetrySampleImpl> get copyWith =>
      __$$TelemetrySampleImplCopyWithImpl<_$TelemetrySampleImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TelemetrySampleImplToJson(this);
  }
}

abstract class _TelemetrySample extends TelemetrySample {
  const factory _TelemetrySample({
    required final String signalId,
    required final double? value,
    required final String unit,
    required final DateTime timestamp,
    required final SignalSource source,
    required final SignalQuality quality,
    final String? rawResponse,
    required final int sequence,
  }) = _$TelemetrySampleImpl;
  const _TelemetrySample._() : super._();

  factory _TelemetrySample.fromJson(Map<String, dynamic> json) =
      _$TelemetrySampleImpl.fromJson;

  @override
  String get signalId;
  @override
  double? get value;
  @override
  String get unit;
  @override
  DateTime get timestamp;
  @override
  SignalSource get source;
  @override
  SignalQuality get quality;
  @override
  String? get rawResponse;
  @override
  int get sequence;

  /// Create a copy of TelemetrySample
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TelemetrySampleImplCopyWith<_$TelemetrySampleImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
