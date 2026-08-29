// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostic_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DiagnosticTroubleCodeImpl _$$DiagnosticTroubleCodeImplFromJson(
  Map<String, dynamic> json,
) => _$DiagnosticTroubleCodeImpl(
  code: json['code'] as String,
  status: json['status'] as String,
  readAt: DateTime.parse(json['readAt'] as String),
  description: json['description'] as String?,
);

Map<String, dynamic> _$$DiagnosticTroubleCodeImplToJson(
  _$DiagnosticTroubleCodeImpl instance,
) => <String, dynamic>{
  'code': instance.code,
  'status': instance.status,
  'readAt': instance.readAt.toIso8601String(),
  'description': instance.description,
};
