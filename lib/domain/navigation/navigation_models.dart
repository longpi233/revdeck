import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'navigation_models.freezed.dart';
part 'navigation_models.g.dart';

class DurationSecondsConverter implements JsonConverter<Duration?, int?> {
  const DurationSecondsConverter();

  @override
  Duration? fromJson(int? json) =>
      json == null ? null : Duration(seconds: json);

  @override
  int? toJson(Duration? object) => object?.inSeconds;
}

@freezed
class NavigationState with _$NavigationState {
  const factory NavigationState({
    required bool available,
    required String providerId,
    String? nextManeuver,
    double? distanceToNextManeuverMeters,
    double? remainingDistanceMeters,
    @DurationSecondsConverter() Duration? remainingDuration,
  }) = _NavigationState;

  const NavigationState._();

  factory NavigationState.fromJson(Map<String, dynamic> json) =>
      _$NavigationStateFromJson(json);

  factory NavigationState.fromJsonString(String source) =>
      NavigationState.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

abstract interface class NavigationProvider {
  String get id;
  Future<bool> checkAvailability();
  Stream<NavigationState> get states;
  Future<void> start();
  Future<void> stop();
}
