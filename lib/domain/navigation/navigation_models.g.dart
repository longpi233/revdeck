// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'navigation_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$NavigationStateImpl _$$NavigationStateImplFromJson(
  Map<String, dynamic> json,
) => _$NavigationStateImpl(
  available: json['available'] as bool,
  providerId: json['providerId'] as String,
  nextManeuver: json['nextManeuver'] as String?,
  distanceToNextManeuverMeters: (json['distanceToNextManeuverMeters'] as num?)
      ?.toDouble(),
  remainingDistanceMeters: (json['remainingDistanceMeters'] as num?)
      ?.toDouble(),
  remainingDuration: const DurationSecondsConverter().fromJson(
    (json['remainingDuration'] as num?)?.toInt(),
  ),
);

Map<String, dynamic> _$$NavigationStateImplToJson(
  _$NavigationStateImpl instance,
) => <String, dynamic>{
  'available': instance.available,
  'providerId': instance.providerId,
  'nextManeuver': instance.nextManeuver,
  'distanceToNextManeuverMeters': instance.distanceToNextManeuverMeters,
  'remainingDistanceMeters': instance.remainingDistanceMeters,
  'remainingDuration': const DurationSecondsConverter().toJson(
    instance.remainingDuration,
  ),
};
