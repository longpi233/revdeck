import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart'
    as recording;
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart' as domain;

part 'app_database.g.dart';

@DataClassName('DriveSessionRow')
class DriveSessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get sampleCount => integer().withDefault(const Constant(0))();
  TextColumn get metadataJson => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TelemetrySampleRow')
class TelemetrySamples extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId => text().references(DriveSessions, #id)();
  TextColumn get signalId => text()();
  RealColumn get value => real().nullable()();
  TextColumn get unit => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get source => text()();
  TextColumn get quality => text()();
  TextColumn get rawResponse => text().nullable()();
  IntColumn get sequence => integer()();
}

class DtcRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId =>
      text().nullable().references(DriveSessions, #id)();
  TextColumn get code => text()();
  TextColumn get status => text()();
  DateTimeColumn get readAt => dateTime()();
  TextColumn get description => text().nullable()();
}

class VehicleProfiles extends Table {
  TextColumn get id => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get name => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get importedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DashboardLayouts extends Table {
  TextColumn get id => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get name => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One versioned library envelope keeps the project list and active project
/// consistent in a single SQLite transaction. Individual layout rows remain
/// reserved for a future per-project indexing migration.
class DashboardLibraries extends Table {
  TextColumn get id => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class AuditEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get eventType => text()();
  TextColumn get message => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get metadataJson => text().nullable()();
}

@DriftDatabase(
  tables: <Type>[
    DriveSessions,
    TelemetrySamples,
    DtcRecords,
    VehicleProfiles,
    DashboardLayouts,
    DashboardLibraries,
    AuditEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'obd_dashboard'));

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(dashboardLibraries);
    },
  );

  Future<String> createDriveSession(DateTime startedAt) async {
    final id = '${startedAt.microsecondsSinceEpoch}';
    await into(
      driveSessions,
    ).insert(DriveSessionsCompanion.insert(id: id, startedAt: startedAt));
    return id;
  }

  Future<void> appendTelemetrySamples(
    String sessionId,
    List<domain.TelemetrySample> samples,
  ) async {
    if (samples.isEmpty) return;
    await transaction(() async {
      await batch((batch) {
        batch.insertAll(
          telemetrySamples,
          samples
              .map(
                (sample) => TelemetrySamplesCompanion.insert(
                  sessionId: sessionId,
                  signalId: sample.signalId,
                  value: Value<double?>(sample.value),
                  unit: sample.unit,
                  timestamp: sample.timestamp,
                  source: sample.source.name,
                  quality: sample.quality.name,
                  rawResponse: Value<String?>(sample.rawResponse),
                  sequence: sample.sequence,
                ),
              )
              .toList(growable: false),
        );
      });
      final updated =
          await (update(
            driveSessions,
          )..where((row) => row.id.equals(sessionId))).write(
            DriveSessionsCompanion.custom(
              sampleCount:
                  driveSessions.sampleCount + Variable<int>(samples.length),
            ),
          );
      if (updated != 1) {
        throw StateError('Cannot append samples to a missing drive session');
      }
    });
  }

  Future<void> finishDriveSession(String sessionId, DateTime endedAt) async {
    await (update(driveSessions)..where((row) => row.id.equals(sessionId)))
        .write(DriveSessionsCompanion(endedAt: Value(endedAt)));
  }

  Future<List<DriveSessionRow>> listDriveSessions() {
    return (select(
      driveSessions,
    )..orderBy([(row) => OrderingTerm.desc(row.startedAt)])).get();
  }

  Future<List<TelemetrySampleRow>> listTelemetrySamplesForSession(
    String sessionId,
  ) {
    return (select(telemetrySamples)
          ..where((row) => row.sessionId.equals(sessionId))
          ..orderBy([
            (row) => OrderingTerm.asc(row.timestamp),
            (row) => OrderingTerm.asc(row.sequence),
          ]))
        .get();
  }

  Future<void> deleteDriveSession(String sessionId) async {
    await transaction(() async {
      await (delete(
        telemetrySamples,
      )..where((row) => row.sessionId.equals(sessionId))).go();
      await (delete(
        dtcRecords,
      )..where((row) => row.sessionId.equals(sessionId))).go();
      await (delete(
        driveSessions,
      )..where((row) => row.id.equals(sessionId))).go();
    });
  }

  Future<void> upsertVehicleProfile({
    required String id,
    required int schemaVersion,
    required String name,
    required Map<String, Object?> payload,
  }) async {
    await into(vehicleProfiles).insertOnConflictUpdate(
      VehicleProfilesCompanion.insert(
        id: id,
        schemaVersion: schemaVersion,
        name: name,
        payloadJson: jsonEncode(payload),
        importedAt: DateTime.now(),
      ),
    );
  }

  Future<void> upsertDashboardLayout({
    required String id,
    required int schemaVersion,
    required String name,
    required Map<String, Object?> payload,
  }) async {
    await into(dashboardLayouts).insertOnConflictUpdate(
      DashboardLayoutsCompanion.insert(
        id: id,
        schemaVersion: schemaVersion,
        name: name,
        payloadJson: jsonEncode(payload),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> recordAuditEvent({
    required String eventType,
    required String message,
    Map<String, Object?>? metadata,
  }) async {
    await into(auditEvents).insert(
      AuditEventsCompanion.insert(
        eventType: eventType,
        message: message,
        timestamp: DateTime.now(),
        metadataJson: Value(metadata == null ? null : jsonEncode(metadata)),
      ),
    );
  }
}

class RecordingDatabaseRepository implements recording.RecordingRepository {
  RecordingDatabaseRepository(this._database);

  final AppDatabase _database;

  @override
  Future<recording.DriveSession> startSession() async {
    final startedAt = DateTime.now();
    final id = await _database.createDriveSession(startedAt);
    return recording.DriveSession(id: id, startedAt: startedAt);
  }

  @override
  Future<void> appendSamples(
    String sessionId,
    List<domain.TelemetrySample> samples,
  ) => _database.appendTelemetrySamples(sessionId, samples);

  @override
  Future<void> endSession(String sessionId) =>
      _database.finishDriveSession(sessionId, DateTime.now());

  @override
  Future<List<recording.DriveSession>> listSessions() async {
    final rows = await _database.listDriveSessions();
    return rows
        .map(
          (row) => recording.DriveSession(
            id: row.id,
            startedAt: row.startedAt,
            endedAt: row.endedAt,
            sampleCount: row.sampleCount,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<domain.TelemetrySample>> listSamples(String sessionId) async {
    final rows = await _database.listTelemetrySamplesForSession(sessionId);
    return rows
        .map(
          (row) => domain.TelemetrySample(
            signalId: row.signalId,
            value: row.value,
            unit: row.unit,
            timestamp: row.timestamp,
            source: domain.SignalSource.values.firstWhere(
              (candidate) => candidate.name == row.source,
              orElse: () => domain.SignalSource.simulator,
            ),
            quality: domain.SignalQuality.values.firstWhere(
              (candidate) => candidate.name == row.quality,
              orElse: () => domain.SignalQuality.good,
            ),
            rawResponse: row.rawResponse,
            sequence: row.sequence,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> deleteSession(String sessionId) =>
      _database.deleteDriveSession(sessionId);
}
