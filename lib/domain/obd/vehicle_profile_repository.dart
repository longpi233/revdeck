import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';

class InstalledVehicleProfile {
  const InstalledVehicleProfile({
    required this.profile,
    required this.bundled,
    this.importedAt,
  });

  final VehicleProfile profile;
  final bool bundled;
  final DateTime? importedAt;

  String get id => profile.id;
}

class VehicleProfilesSnapshot {
  const VehicleProfilesSnapshot({
    required this.profiles,
    required this.active,
    required this.previous,
  });

  final List<InstalledVehicleProfile> profiles;
  final InstalledVehicleProfile active;
  final InstalledVehicleProfile? previous;
}

enum VehicleProfileConflict { duplicate, bundled, notFound }

class VehicleProfileConflictException implements Exception {
  const VehicleProfileConflictException(this.reason);

  final VehicleProfileConflict reason;
}

/// Boundary for atomic operations on the installed profile library.
abstract interface class VehicleProfileRepository {
  Future<void> importJson(String json);
  Future<List<String>> listProfileIds();
}

abstract interface class VehicleProfileStore
    implements VehicleProfileRepository {
  Future<VehicleProfilesSnapshot> loadProfiles();
  Future<VehicleProfilesSnapshot> importProfileJson(String json);
  Future<VehicleProfilesSnapshot> activateProfile(String id);
  Future<VehicleProfilesSnapshot> rollbackProfile();
  Future<VehicleProfilesSnapshot> deleteProfile(String id);
}
