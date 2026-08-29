// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telemetry_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TelemetrySampleImpl _$$TelemetrySampleImplFromJson(
  Map<String, dynamic> json,
) => _$TelemetrySampleImpl(
  signalId: json['signalId'] as String,
  value: (json['value'] as num?)?.toDouble(),
  unit: json['unit'] as String,
  timestamp: DateTime.parse(json['timestamp'] as String),
  source: $enumDecode(_$SignalSourceEnumMap, json['source']),
  quality: $enumDecode(_$SignalQualityEnumMap, json['quality']),
  rawResponse: json['rawResponse'] as String?,
  sequence: (json['sequence'] as num).toInt(),
);

Map<String, dynamic> _$$TelemetrySampleImplToJson(
  _$TelemetrySampleImpl instance,
) => <String, dynamic>{
  'signalId': instance.signalId,
  'value': instance.value,
  'unit': instance.unit,
  'timestamp': instance.timestamp.toIso8601String(),
  'source': _$SignalSourceEnumMap[instance.source]!,
  'quality': _$SignalQualityEnumMap[instance.quality]!,
  'rawResponse': instance.rawResponse,
  'sequence': instance.sequence,
};

const _$SignalSourceEnumMap = {
  SignalSource.obd: 'obd',
  SignalSource.gps: 'gps',
  SignalSource.phone: 'phone',
  SignalSource.simulator: 'simulator',
};

const _$SignalQualityEnumMap = {
  SignalQuality.good: 'good',
  SignalQuality.stale: 'stale',
  SignalQuality.unsupported: 'unsupported',
  SignalQuality.timeout: 'timeout',
  SignalQuality.decodeError: 'decodeError',
  SignalQuality.outOfRange: 'outOfRange',
  SignalQuality.estimated: 'estimated',
};
