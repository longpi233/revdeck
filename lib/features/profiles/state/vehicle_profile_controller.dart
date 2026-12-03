import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';

class VehicleProfileController extends ChangeNotifier {
  VehicleProfileController(this._repository);

  final VehicleProfileStore _repository;
  VehicleProfilesSnapshot? _snapshot;
  Future<void> _tail = Future.value();
  int _pending = 0;
  bool _disposed = false;
  Object? _loadError;

  List<InstalledVehicleProfile> get profiles => _snapshot?.profiles ?? const [];
  VehicleProfile? get activeProfile => _snapshot?.active.profile;
  String? get previousProfileId => _snapshot?.previous?.id;
  bool get busy => _pending != 0;
  Object? get loadError => _loadError;

  Future<void> loadProfiles() => _enqueue(() async {
    try {
      _snapshot = await _repository.loadProfiles();
      _loadError = null;
    } on Object catch (error) {
      _loadError = error;
      rethrow;
    }
  });

  Future<void> importProfileJson(String rawJson) =>
      _change(() => _repository.importProfileJson(rawJson));

  Future<void> activateProfile(String profileId) =>
      _change(() => _repository.activateProfile(profileId));

  Future<void> rollbackProfile() => _change(_repository.rollbackProfile);

  Future<void> deleteProfile(String profileId) =>
      _change(() => _repository.deleteProfile(profileId));

  Future<String> exportProfileJson(String profileId) => _enqueue(() async {
    final snapshot = _snapshot ?? await _repository.loadProfiles();
    return snapshot.profiles
        .firstWhere(
          (entry) => entry.id == profileId,
          orElse: () => throw const VehicleProfileConflictException(
            VehicleProfileConflict.notFound,
          ),
        )
        .profile
        .rawJson;
  });

  Future<void> _change(Future<VehicleProfilesSnapshot> Function() operation) =>
      _enqueue(() async {
        _snapshot = await operation();
        _loadError = null;
      });

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    if (_disposed) {
      return Future.error(StateError('Profile controller disposed'));
    }
    _pending++;
    final result = _tail.then((_) => operation()).whenComplete(() {
      _pending--;
      if (!_disposed) notifyListeners();
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
