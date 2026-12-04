import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart'
    show DiagnosticTroubleCode;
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
  TextColumn get sourceLabel => text().nullable()();
  TextColumn get adapterName => text().nullable()();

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
  IntColumn get timestampMs => integer().nullable()();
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
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await _installAuditGuards();
    }),
    onUpgrade: (m, from, to) async {
      await transaction(() async {
        if (from < 2) await m.createTable(dashboardLibraries);
        if (from < 3) {
          await m.addColumn(driveSessions, driveSessions.sourceLabel);
          await m.addColumn(driveSessions, driveSessions.adapterName);
          // Empty and mixed-source logs retain an unknown source.
          await customStatement('''
            WITH known_sources AS (
              SELECT session_id, MIN(source) AS source
              FROM telemetry_samples
              GROUP BY session_id
              HAVING MIN(source) = MAX(source) AND MIN(source) IN ('obd', 'simulator')
            )
            UPDATE drive_sessions SET source_label = (
              SELECT source FROM known_sources WHERE session_id = drive_sessions.id
            )
          ''');
          await m.createTable(auditEvents);
          await _installAuditGuards();
        }
        if (from < 4) {
          final tableRows = await customSelect(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'telemetry_samples'",
          ).get();
          if (tableRows.isNotEmpty) {
            final columns = await customSelect(
              "PRAGMA table_info('telemetry_samples')",
            ).get();
            final hasTimestampMs = columns.any(
              (row) => row.read<String>('name') == 'timestamp_ms',
            );
            if (!hasTimestampMs) {
              await m.addColumn(telemetrySamples, telemetrySamples.timestampMs);
            }
          }
        }
      });
    },
    beforeOpen: (_) async {
      // Repair databases already opened by earlier v3 builds.
      await transaction(() async {
        await Migrator(this).createTable(auditEvents);
        await _installAuditGuards();
      });
    },
  );

  Future<void> _installAuditGuards() async {
    for (final operation in ['UPDATE', 'DELETE']) {
      await customStatement('''
        CREATE TRIGGER IF NOT EXISTS audit_events_no_$operation
        BEFORE $operation ON audit_events
        BEGIN
          SELECT RAISE(ABORT, 'Audit events are append-only');
        END
      ''');
    }
    // SQLite's implicit deletes during REPLACE can skip DELETE triggers.
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS audit_events_no_replace
      BEFORE INSERT ON audit_events
      WHEN EXISTS (SELECT 1 FROM audit_events WHERE id = NEW.id)
      BEGIN
        SELECT RAISE(ABORT, 'Audit events are append-only');
      END
    ''');
  }

  Future<void> insertDtcRead(List<DiagnosticTroubleCode> records) async {
    if (records.isEmpty) return;
    await batch((batch) {
      batch.insertAll(dtcRecords, [
        for (final record in records)
          DtcRecordsCompanion.insert(
            code: record.code,
            status: record.status,
            readAt: record.readAt,
            description: Value(record.description),
          ),
      ]);
    });
  }

  Future<String> createDriveSession(
    DateTime startedAt, {
    String? sourceLabel,
    String? adapterName,
  }) async {
    final id = '${startedAt.microsecondsSinceEpoch}';
    await into(driveSessions).insert(
      DriveSessionsCompanion.insert(
        id: id,
        startedAt: startedAt,
        sourceLabel: Value(sourceLabel),
        adapterName: Value(adapterName),
      ),
    );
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
                  timestampMs: Value<int?>(
                    sample.timestamp.millisecondsSinceEpoch,
                  ),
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
          await (update(driveSessions)..where(
                (row) => row.id.equals(sessionId) & row.endedAt.isNull(),
              ))
              .write(
                DriveSessionsCompanion.custom(
                  sampleCount:
                      driveSessions.sampleCount + Variable<int>(samples.length),
                ),
              );
      if (updated != 1) {
        throw StateError('Cannot append samples without an open drive session');
      }
    });
  }

  Future<void> finishDriveSession(String sessionId, DateTime endedAt) async {
    await (update(
      driveSessions,
    )..where((row) => row.id.equals(sessionId) & row.endedAt.isNull())).write(
      DriveSessionsCompanion.custom(
        endedAt: FunctionCallExpression('max', [
          driveSessions.startedAt,
          Variable<DateTime>(endedAt),
        ]),
      ),
    );
  }

  Future<void> recoverInterruptedDriveSessions({
    String? activeSessionId,
  }) async {
    await transaction(() async {
      final needsRecovery =
          driveSessions.endedAt.isNull() &
          (activeSessionId == null
              ? const Constant(true)
              : driveSessions.id.equals(activeSessionId).not());
      final interrupted = await (select(
        driveSessions,
      )..where((_) => needsRecovery)).get();
      if (interrupted.isEmpty) return;

      final sampleCount = telemetrySamples.id.count();
      final latestSample = telemetrySamples.timestamp.max();
      final totals =
          await (selectOnly(telemetrySamples)
                ..addColumns([
                  telemetrySamples.sessionId,
                  sampleCount,
                  latestSample,
                ])
                ..where(
                  telemetrySamples.sessionId.isInQuery(
                    selectOnly(driveSessions)
                      ..addColumns([driveSessions.id])
                      ..where(needsRecovery),
                  ),
                )
                ..groupBy([telemetrySamples.sessionId]))
              .get();
      final totalsById = {
        for (final row in totals) row.read(telemetrySamples.sessionId)!: row,
      };
      await batch((batch) {
        for (final session in interrupted) {
          final totals = totalsById[session.id];
          final latest = totals?.read(latestSample);
          batch.update(
            driveSessions,
            DriveSessionsCompanion(
              endedAt: Value(
                latest != null && latest.isAfter(session.startedAt)
                    ? latest
                    : session.startedAt,
              ),
              sampleCount: Value(totals?.read(sampleCount) ?? 0),
            ),
            where: (row) => row.id.equals(session.id),
          );
        }
      });
    });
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
            (row) => OrderingTerm.asc(row.timestampMs),
            (row) => OrderingTerm.asc(row.sequence),
          ]))
        .get();
  }

  Future<void> deleteDriveSession(String sessionId) =>
      _deleteDriveSessions((row) => row.id.equals(sessionId));

  Future<void> deleteDriveSessionsOlderThan(
    DateTime cutoff, {
    String? activeSessionId,
  }) => _deleteDriveSessions(
    (row) => row.startedAt.isSmallerThanValue(cutoff),
    finishedOnly: true,
    activeSessionId: activeSessionId,
  );

  Future<void> deleteSimulatorDriveSessions({String? activeSessionId}) =>
      _deleteDriveSessions(
        (row) => row.sourceLabel.equals('simulator'),
        finishedOnly: true,
        activeSessionId: activeSessionId,
      );

  Future<void> _deleteDriveSessions(
    Expression<bool> Function(DriveSessions) matches, {
    bool finishedOnly = false,
    String? activeSessionId,
  }) async {
    await transaction(() async {
      var selected = matches(driveSessions);
      if (finishedOnly) selected = selected & driveSessions.endedAt.isNotNull();
      if (activeSessionId != null) {
        selected = selected & driveSessions.id.equals(activeSessionId).not();
      }
      final sessionIds = selectOnly(driveSessions)
        ..addColumns([driveSessions.id])
        ..where(selected);
      await (delete(
        telemetrySamples,
      )..where((row) => row.sessionId.isInQuery(sessionIds))).go();
      await (delete(
        dtcRecords,
      )..where((row) => row.sessionId.isInQuery(sessionIds))).go();
      await (delete(driveSessions)..where((_) => selected)).go();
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

  Future<int> recordAuditEvent({
    required String eventType,
    required String message,
    Map<String, Object?>? metadata,
  }) => into(auditEvents).insert(
    AuditEventsCompanion.insert(
      eventType: eventType,
      message: message,
      timestamp: DateTime.now(),
      metadataJson: Value(metadata == null ? null : jsonEncode(metadata)),
    ),
  );

  Future<List<AuditEvent>> listAuditEvents({String? action, int limit = 20}) {
    final query = select(auditEvents)
      ..orderBy([(event) => OrderingTerm.desc(event.id)])
      ..limit(RangeError.checkNotNegative(limit, 'limit'));
    if (action != null) query.where((event) => event.eventType.equals(action));
    return query.get();
  }
}

class RecordingDatabaseRepository implements recording.RecordingRepository {
  RecordingDatabaseRepository(this._database);

  final AppDatabase _database;

  @override
  Future<recording.DriveSession> startSession({
    String sourceLabel = 'simulator',
    String? adapterName,
  }) async {
    final startedAt = DateTime.now();
    final id = await _database.createDriveSession(
      startedAt,
      sourceLabel: sourceLabel,
      adapterName: adapterName,
    );
    return recording.DriveSession(
      id: id,
      startedAt: startedAt,
      sourceLabel: sourceLabel,
      adapterName: adapterName,
    );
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
  Future<void> recoverInterruptedSessions({String? activeSessionId}) =>
      _database.recoverInterruptedDriveSessions(
        activeSessionId: activeSessionId,
      );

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
            sourceLabel: row.sourceLabel,
            adapterName: row.adapterName,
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
            timestamp: row.timestampMs != null
                ? DateTime.fromMillisecondsSinceEpoch(
                    row.timestampMs!,
                    isUtc: row.timestamp.isUtc,
                  )
                : row.timestamp,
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

  @override
  Future<void> deleteSessionsOlderThan(
    Duration maxAge, {
    String? activeSessionId,
  }) {
    if (maxAge.isNegative) throw ArgumentError.value(maxAge, 'maxAge');
    return _database.deleteDriveSessionsOlderThan(
      DateTime.now().subtract(maxAge),
      activeSessionId: activeSessionId,
    );
  }

  @override
  Future<void> deleteSimulatorSessions({String? activeSessionId}) =>
      _database.deleteSimulatorDriveSessions(activeSessionId: activeSessionId);
}
