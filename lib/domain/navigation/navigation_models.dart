class NavigationState {
  const NavigationState({
    required this.available,
    required this.providerId,
    this.nextManeuver,
    this.distanceToNextManeuverMeters,
    this.remainingDistanceMeters,
    this.remainingDuration,
  });

  final bool available;
  final String providerId;
  final String? nextManeuver;
  final double? distanceToNextManeuverMeters;
  final double? remainingDistanceMeters;
  final Duration? remainingDuration;
}

abstract interface class NavigationProvider {
  String get id;
  Future<bool> checkAvailability();
  Stream<NavigationState> get states;
  Future<void> start();
  Future<void> stop();
}
