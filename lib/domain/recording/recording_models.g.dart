// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DriveSessionImpl _$$DriveSessionImplFromJson(Map<String, dynamic> json) =>
    _$DriveSessionImpl(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      sampleCount: (json['sampleCount'] as num?)?.toInt() ?? 0,
      sourceLabel: json['sourceLabel'] as String?,
      adapterName: json['adapterName'] as String?,
    );

Map<String, dynamic> _$$DriveSessionImplToJson(_$DriveSessionImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'startedAt': instance.startedAt.toIso8601String(),
      'endedAt': instance.endedAt?.toIso8601String(),
      'sampleCount': instance.sampleCount,
      'sourceLabel': instance.sourceLabel,
      'adapterName': instance.adapterName,
    };
