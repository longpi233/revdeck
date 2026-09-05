import 'dart:convert';

import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';

/// Transactional user documents. SharedPreferences is only a migration source;
/// it is never deleted, nor used to replace an existing unreadable SQLite row.
class DriftDashboardPresetRepository implements DashboardPresetRepository {
  DriftDashboardPresetRepository(
    this._database, {
    required DashboardPresetRepository legacy,
  }) : _legacy = legacy;

  final AppDatabase _database;
  final DashboardPresetRepository _legacy;
  static const libraryId = 'main';

  Future<DashboardLibrary?> _read() => (_database.select(
    _database.dashboardLibraries,
  )..where((row) => row.id.equals(libraryId))).getSingleOrNull();

  DashboardPresetLibrary _decode(String source) =>
      DashboardPresetLibrary.fromJson(
        jsonDecode(source) as Map<String, dynamic>,
      );

  @override
  Future<DashboardPresetLibrary> loadLibrary() async {
    final existing = await _read();
    if (existing != null) return _decode(existing.payloadJson);
    final imported = await _legacy.loadLibrary();
    imported.validate();
    final payload = jsonEncode(imported.toJson());
    return _database.transaction(() async {
      // A second reader may have completed migration while we were awaiting
      // platform preferences. Never overwrite it with the older legacy copy.
      final migrated = await _read();
      if (migrated != null) return _decode(migrated.payloadJson);
      await _write(payload);
      return imported;
    });
  }

  Future<void> _write(String payload) => _database
      .into(_database.dashboardLibraries)
      .insertOnConflictUpdate(
        DashboardLibrariesCompanion.insert(
          id: libraryId,
          payloadJson: payload,
          updatedAt: DateTime.now(),
        ),
      )
      .then((_) {});

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) {
    library.validate();
    final payload = jsonEncode(library.toJson());
    return _database.transaction(() => _write(payload));
  }

  @override
  Future<void> clearSaved() async {
    // This explicit maintenance API is not exposed as a reset button in UI.
    await _legacy.clearSaved();
    await (_database.delete(
      _database.dashboardLibraries,
    )..where((row) => row.id.equals(libraryId))).go();
  }
}
