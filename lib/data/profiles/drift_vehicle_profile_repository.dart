import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart' as domain;
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';

class DriftVehicleProfileRepository implements VehicleProfileStore {
  DriftVehicleProfileRepository(
    this._database, {
    AssetBundle? assets,
    VehicleProfileImportService validator = const VehicleProfileImportService(),
  }) : _assets = assets ?? rootBundle,
       _validator = validator;

  static const bundledAsset =
      'assets/profiles/demo.generic-obd.obdprofile.json';
  static const importAuditEvent = 'profile_import';

  // The underscore prefix is outside the profile ID grammar. The existing
  // v3 table can store this selection record alongside the original documents.
  static const _selectionId = '_profile_activation';

  final AppDatabase _database;
  final AssetBundle _assets;
  final VehicleProfileImportService _validator;
  InstalledVehicleProfile? _default;

  Future<InstalledVehicleProfile> _bundled() async =>
      _default ??= InstalledVehicleProfile(
        profile: _validator.validate(await _assets.loadString(bundledAsset)),
        bundled: true,
      );

  @override
  Future<VehicleProfilesSnapshot> loadProfiles() async {
    final bundled = await _bundled();
    return _database.transaction(() => _read(bundled));
  }

  @override
  Future<void> importJson(String json) async {
    await importProfileJson(json);
  }

  @override
  Future<List<String>> listProfileIds() async =>
      (await loadProfiles()).profiles.map((entry) => entry.id).toList();

  @override
  Future<VehicleProfilesSnapshot> importProfileJson(String json) async {
    final profile = _validator.validate(json);
    final bundled = await _bundled();
    if (profile.id == bundled.id) {
      throw const VehicleProfileConflictException(
        VehicleProfileConflict.bundled,
      );
    }
    return _database.transaction(() async {
      final rows = _database.vehicleProfiles;
      final existing =
          await (_database.selectOnly(rows)
                ..addColumns([rows.id])
                ..where(rows.id.equals(profile.id)))
              .getSingleOrNull();
      if (existing != null) {
        throw const VehicleProfileConflictException(
          VehicleProfileConflict.duplicate,
        );
      }
      await _database
          .into(rows)
          .insert(
            VehicleProfilesCompanion.insert(
              id: profile.id,
              schemaVersion: profile.schemaVersion,
              name: profile.name,
              payloadJson: profile.rawJson,
              importedAt: DateTime.now(),
            ),
          );
      await _database.recordAuditEvent(
        eventType: importAuditEvent,
        message: 'validated',
        metadata: {
          'profileId': profile.id,
          'schemaVersion': profile.schemaVersion,
          'version': profile.version,
          'signalCount': profile.signals.length,
          'validation': 'passed',
        },
      );
      return _read(bundled);
    });
  }

  @override
  Future<VehicleProfilesSnapshot> activateProfile(String id) async {
    final bundled = await _bundled();
    return _database.transaction(() async {
      final snapshot = await _read(bundled);
      _find(snapshot, id);
      if (snapshot.active.id == id) return snapshot;
      await _saveSelection(id, snapshot.active.id);
      return _read(bundled);
    });
  }

  @override
  Future<VehicleProfilesSnapshot> rollbackProfile() async {
    final bundled = await _bundled();
    return _database.transaction(() async {
      final snapshot = await _read(bundled);
      final previous = snapshot.previous;
      if (previous == null) return snapshot;
      await _saveSelection(previous.id, snapshot.active.id);
      return _read(bundled);
    });
  }

  @override
  Future<VehicleProfilesSnapshot> deleteProfile(String id) async {
    final bundled = await _bundled();
    if (id == bundled.id) {
      throw const VehicleProfileConflictException(
        VehicleProfileConflict.bundled,
      );
    }
    return _database.transaction(() async {
      final snapshot = await _read(bundled);
      _find(snapshot, id);
      await (_database.delete(
        _database.vehicleProfiles,
      )..where((row) => row.id.equals(id))).go();
      if (snapshot.active.id == id) {
        await _saveSelection(bundled.id, null);
      } else if (snapshot.previous?.id == id) {
        await _saveSelection(snapshot.active.id, null);
      }
      return _read(bundled);
    });
  }

  InstalledVehicleProfile _find(VehicleProfilesSnapshot snapshot, String id) =>
      snapshot.profiles.firstWhere(
        (entry) => entry.id == id,
        orElse: () => throw const VehicleProfileConflictException(
          VehicleProfileConflict.notFound,
        ),
      );

  Future<void> _saveSelection(String active, String? previous) async {
    await _database
        .into(_database.vehicleProfiles)
        .insertOnConflictUpdate(
          VehicleProfilesCompanion.insert(
            id: _selectionId,
            schemaVersion: 1,
            name: 'Vehicle profile selection',
            payloadJson: jsonEncode({'active': active, 'previous': previous}),
            importedAt: DateTime.now(),
          ),
        );
  }

  Future<VehicleProfilesSnapshot> _read(InstalledVehicleProfile bundled) async {
    final rows =
        await (_database.select(_database.vehicleProfiles)
              // SQLite column affinity permits blobs in legacy text fields.
              // Filter them before Drift tries to map the rows to Dart types.
              ..where(
                (_) => const CustomExpression<bool>(
                  "typeof(id) = 'text' AND typeof(payload_json) = 'text' AND "
                  "typeof(schema_version) = 'integer' AND typeof(name) = 'text' AND "
                  "typeof(imported_at) = 'integer'",
                ),
              )
              ..orderBy([
                (row) => OrderingTerm.asc(row.name),
                (row) => OrderingTerm.asc(row.id),
              ]))
            .get();
    final profiles = {bundled.id: bundled};
    var selection = (null as String?, null as String?);
    for (final row in rows) {
      if (row.id == _selectionId) {
        selection = _readSelection(row.payloadJson);
      } else if (row.id != bundled.id) {
        final domain.VehicleProfile profile;
        try {
          profile = _validator.validate(row.payloadJson);
        } on ProfileValidationException {
          // Pre-Wave 6 and damaged rows stay on disk but cannot run.
          continue;
        }
        if (profile.id == row.id &&
            profile.schemaVersion == row.schemaVersion) {
          profiles[row.id] = InstalledVehicleProfile(
            profile: profile,
            bundled: false,
            importedAt: row.importedAt,
          );
        }
      }
    }
    final active = profiles[selection.$1] ?? bundled;
    final previous = profiles[selection.$2];
    return VehicleProfilesSnapshot(
      profiles: List.unmodifiable(profiles.values),
      active: active,
      previous: previous?.id == active.id ? null : previous,
    );
  }

  (String?, String?) _readSelection(String raw) {
    // The record only contains two profile IDs. Bound malformed legacy rows
    // before parsing them on startup.
    if (raw.length > 256) return (null, null);
    try {
      final value = jsonDecode(raw);
      if (value case {
        'active': final String active,
        'previous': final previous,
      }) {
        return (active, previous is String ? previous : null);
      }
    } on FormatException {
      // An unreadable selection is equivalent to selecting the bundled profile.
    }
    return (null, null);
  }
}
