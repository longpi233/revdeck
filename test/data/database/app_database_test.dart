import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  test('stores a drive session and batches telemetry samples', () async {
    final database = _openDatabase();
    final repository = RecordingDatabaseRepository(database);
    final session = await repository.startSession();
    final timestamp = DateTime.utc(2026, 8, 29, 12);

    await repository.appendSamples(session.id, <TelemetrySample>[
      TelemetrySample(
        signalId: 'engine_rpm',
        value: 1500,
        unit: 'rpm',
        timestamp: timestamp,
        source: SignalSource.simulator,
        quality: SignalQuality.good,
        sequence: 1,
      ),
      TelemetrySample(
        signalId: 'vehicle_speed',
        value: 42,
        unit: 'km/h',
        timestamp: timestamp,
        source: SignalSource.simulator,
        quality: SignalQuality.good,
        sequence: 2,
      ),
    ]);
    await repository.endSession(session.id);

    final sessions = await repository.listSessions();
    expect(sessions, hasLength(1));
    expect(sessions.single.id, session.id);
    expect(sessions.single.sampleCount, 2);
    expect(sessions.single.endedAt, isNotNull);
  });

  test('deleting a session removes its telemetry rows', () async {
    final database = _openDatabase();
    final repository = RecordingDatabaseRepository(database);
    final session = await repository.startSession();
    await repository.appendSamples(session.id, <TelemetrySample>[
      TelemetrySample(
        signalId: 'engine_rpm',
        value: 1000,
        unit: 'rpm',
        timestamp: DateTime.utc(2026, 8, 29),
        source: SignalSource.simulator,
        quality: SignalQuality.good,
        sequence: 1,
      ),
    ]);

    await repository.deleteSession(session.id);

    expect(await repository.listSessions(), isEmpty);
    expect(
      await (database.select(database.telemetrySamples)..get()).get(),
      isEmpty,
    );
  });

  for (final version in [1, 2]) {
    test(
      'v$version to v3 preserves legacy data and installs audit guards',
      () async {
        final legacy = AppDatabase.forTesting(
          NativeDatabase.memory(
            setup: (db) => db.execute("""
          CREATE TABLE drive_sessions (
            id TEXT NOT NULL PRIMARY KEY, started_at INTEGER NOT NULL,
            ended_at INTEGER, sample_count INTEGER NOT NULL DEFAULT 0,
            metadata_json TEXT
          );
          CREATE TABLE telemetry_samples (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            session_id TEXT NOT NULL REFERENCES drive_sessions (id),
            signal_id TEXT NOT NULL, value REAL, unit TEXT NOT NULL,
            timestamp INTEGER NOT NULL, source TEXT NOT NULL, quality TEXT NOT NULL,
            raw_response TEXT, sequence INTEGER NOT NULL
          );
          ${version == 2 ? '''
          CREATE TABLE dashboard_libraries (
            id TEXT NOT NULL PRIMARY KEY, payload_json TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          );
          INSERT INTO dashboard_libraries VALUES ('main', '{"presets":[]}', 140);
          ''' : ''}
          CREATE TABLE audit_events (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, event_type TEXT NOT NULL,
            message TEXT NOT NULL, timestamp INTEGER NOT NULL, metadata_json TEXT
          );
          INSERT INTO audit_events VALUES (7, 'legacy', 'retained', 110, NULL);
          INSERT INTO drive_sessions VALUES ('legacy', 100, 130, 1, '{"keep":true}');
          INSERT INTO drive_sessions VALUES ('empty', 80, 90, 0, NULL);
          INSERT INTO telemetry_samples VALUES
            (1, 'legacy', 'engine_rpm', 1500, 'rpm', 110, 'obd', 'good', '41 0C', 7);
          PRAGMA user_version = $version;
        """),
          ),
        );
        addTearDown(legacy.close);

        final sessions = await legacy.listDriveSessions();
        expect(
          (await legacy.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          4,
        );
        expect(sessions.map((row) => row.id), ['legacy', 'empty']);
        final row = sessions.first;
        expect(row.startedAt.millisecondsSinceEpoch, 100000);
        expect(row.endedAt?.millisecondsSinceEpoch, 130000);
        expect(row.sampleCount, 1);
        expect(row.metadataJson, '{"keep":true}');
        expect(row.sourceLabel, 'obd');
        expect(row.adapterName, isNull);
        expect(sessions.last.sourceLabel, isNull);

        final repository = RecordingDatabaseRepository(legacy);
        final sample = (await repository.listSamples('legacy')).single;
        expect(sample.value, 1500);
        expect(sample.rawResponse, '41 0C');
        expect(sample.sequence, 7);
        final libraries = await legacy.select(legacy.dashboardLibraries).get();
        if (version == 2) {
          expect(libraries.single.payloadJson, '{"presets":[]}');
          expect(libraries.single.updatedAt.millisecondsSinceEpoch, 140000);
        } else {
          expect(libraries, isEmpty);
        }
        expect((await legacy.listAuditEvents()).single.message, 'retained');
        await _expectAppendOnly(legacy, 7);

        final created = await repository.startSession(
          sourceLabel: 'obd',
          adapterName: 'ELM327',
        );
        final saved = (await repository.listSessions()).first;
        expect(saved.id, created.id);
        expect(saved.sourceLabel, 'obd');
        expect(saved.adapterName, 'ELM327');
      },
    );
  }

  test(
    'fresh v3 audit rows reject replacement without recursive triggers',
    () async {
      final database = _openDatabase();
      final id = await database.recordAuditEvent(
        eventType: 'test',
        message: 'retained',
      );
      await _expectAppendOnly(database, id);
    },
  );

  test(
    'opening an existing v3 database installs missing audit guards',
    () async {
      final database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (db) {
            db.execute("""
        CREATE TABLE audit_events (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, event_type TEXT NOT NULL,
          message TEXT NOT NULL, timestamp INTEGER NOT NULL, metadata_json TEXT
        );
        INSERT INTO audit_events VALUES (7, 'legacy', 'retained', 110, NULL);
        PRAGMA user_version = 3;
      """);
          },
        ),
      );
      addTearDown(database.close);
      await _expectAppendOnly(database, 7);
    },
  );

  test(
    'recovers committed samples and leaves active and finished sessions alone',
    () async {
      final database = _openDatabase();
      final repository = RecordingDatabaseRepository(database);
      final start = DateTime.utc(2026, 11, 1);
      final interrupted = await database.createDriveSession(start);
      final empty = await database.createDriveSession(
        start.add(const Duration(seconds: 1)),
      );
      final active = await database.createDriveSession(
        start.add(const Duration(seconds: 2)),
      );
      final finished = await database.createDriveSession(
        start.add(const Duration(seconds: 3)),
      );
      final latest = start.add(const Duration(minutes: 2));
      final ended = start.add(const Duration(minutes: 3));
      await database.appendTelemetrySamples(interrupted, [
        _sample(latest),
        _sample(start.add(const Duration(seconds: 30))),
      ]);
      await database.appendTelemetrySamples(active, [_sample(latest)]);
      await database.finishDriveSession(finished, ended);
      await database.customStatement(
        'UPDATE drive_sessions SET sample_count = 99',
      );

      await repository.recoverInterruptedSessions(activeSessionId: active);
      final recovered = {
        for (final session in await repository.listSessions())
          session.id: session,
      };
      expect(recovered[interrupted]?.endedAt?.toUtc(), latest);
      expect(recovered[interrupted]?.sampleCount, 2);
      expect(
        recovered[empty]?.endedAt?.toUtc(),
        recovered[empty]?.startedAt.toUtc(),
      );
      expect(recovered[empty]?.sampleCount, 0);
      expect(recovered[active]?.endedAt, isNull);
      expect(recovered[active]?.sampleCount, 99);
      expect(recovered[finished]?.endedAt?.toUtc(), ended);
      expect(recovered[finished]?.sampleCount, 99);
      await repository.recoverInterruptedSessions(activeSessionId: active);
      expect(await repository.listSessions(), recovered.values.toList());
    },
  );

  test(
    'bulk cleanup deletes matching finished logs and their dependent rows',
    () async {
      final database = _openDatabase();
      final repository = RecordingDatabaseRepository(database);
      final now = DateTime.now();
      final old = now.subtract(const Duration(days: 45));
      final oldObd = await database.createDriveSession(old, sourceLabel: 'obd');
      final recentObd = await database.createDriveSession(
        now,
        sourceLabel: 'obd',
      );
      final simulator = await database.createDriveSession(
        now.add(const Duration(seconds: 1)),
        sourceLabel: 'simulator',
      );
      final open = await database.createDriveSession(
        old.add(const Duration(seconds: 1)),
        sourceLabel: 'simulator',
      );
      for (final id in [oldObd, recentObd, simulator, open]) {
        await database.appendTelemetrySamples(id, [_sample(now)]);
        await database.customStatement(
          "INSERT INTO dtc_records (session_id, code, status, read_at) VALUES (?, 'P0123', 'stored', 0)",
          [id],
        );
        if (id != open) await database.finishDriveSession(id, now);
      }

      await repository.deleteSimulatorSessions();
      expect((await repository.listSessions()).map((row) => row.id).toSet(), {
        oldObd,
        recentObd,
        open,
      });
      await repository.deleteSessionsOlderThan(const Duration(days: 30));
      expect((await repository.listSessions()).map((row) => row.id).toSet(), {
        recentObd,
        open,
      });
      expect(
        (await database.select(database.telemetrySamples).get())
            .map((row) => row.sessionId)
            .toSet(),
        {recentObd, open},
      );
      expect(
        (await database.select(database.dtcRecords).get())
            .map((row) => row.sessionId)
            .toSet(),
        {recentObd, open},
      );
    },
  );

  test(
    'recovery rolls back a partial batch and clamps pre-start timestamps',
    () async {
      final database = _openDatabase();
      final start = DateTime.utc(2026, 11, 1);
      final older = await database.createDriveSession(start);
      final newer = await database.createDriveSession(
        start.add(const Duration(seconds: 5)),
      );
      await database.appendTelemetrySamples(older, [
        _sample(start.subtract(const Duration(seconds: 1))),
      ]);
      await database.customStatement("""
      CREATE TRIGGER fail_recovery BEFORE UPDATE ON drive_sessions
      WHEN OLD.id = '$newer'
      BEGIN SELECT RAISE(ABORT, 'forced recovery failure'); END
    """);
      await expectLater(
        database.recoverInterruptedDriveSessions(),
        throwsException,
      );
      expect(
        (await database.listDriveSessions()).every(
          (row) => row.endedAt == null,
        ),
        isTrue,
      );
      await database.customStatement('DROP TRIGGER fail_recovery');
      await database.recoverInterruptedDriveSessions();
      final recovered = await database.listDriveSessions();
      expect(recovered.every((row) => row.endedAt == row.startedAt), isTrue);
      expect(recovered.last.sampleCount, 1);

      await expectLater(
        database.appendTelemetrySamples(older, [_sample(start)]),
        throwsStateError,
      );
      await database.finishDriveSession(
        older,
        start.add(const Duration(minutes: 5)),
      );
      expect(await database.listDriveSessions(), recovered);
      expect(
        await database.listTelemetrySamplesForSession(older),
        hasLength(1),
      );
    },
  );

  test(
    'v4 preserves sub-second sample timestamps across SQLite round-trip',
    () async {
      final database = _openDatabase();
      final repository = RecordingDatabaseRepository(database);
      final session = await repository.startSession();
      final t1 = DateTime.utc(2026, 8, 29, 12, 0, 0, 100);
      final t2 = DateTime.utc(2026, 8, 29, 12, 0, 0, 600);

      await repository.appendSamples(session.id, [
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1500,
          unit: 'rpm',
          timestamp: t2,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 2,
        ),
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1200,
          unit: 'rpm',
          timestamp: t1,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
      ]);

      final loaded = await repository.listSamples(session.id);
      expect(loaded.map((s) => s.timestamp.millisecondsSinceEpoch), [
        t1.millisecondsSinceEpoch,
        t2.millisecondsSinceEpoch,
      ]);
      expect(loaded.map((s) => s.value), [1200, 1500]);
    },
  );

  test(
    'v3 to v4 migration adds timestamp_ms and falls back for legacy rows',
    () async {
      final migrated = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (db) => db.execute("""
            CREATE TABLE drive_sessions (
              id TEXT NOT NULL PRIMARY KEY, started_at INTEGER NOT NULL,
              ended_at INTEGER, sample_count INTEGER NOT NULL DEFAULT 0,
              metadata_json TEXT, source_label TEXT, adapter_name TEXT
            );
            CREATE TABLE telemetry_samples (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              session_id TEXT NOT NULL REFERENCES drive_sessions (id),
              signal_id TEXT NOT NULL, value REAL, unit TEXT NOT NULL,
              timestamp INTEGER NOT NULL, source TEXT NOT NULL, quality TEXT NOT NULL,
              raw_response TEXT, sequence INTEGER NOT NULL
            );
            CREATE TABLE audit_events (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, event_type TEXT NOT NULL,
              message TEXT NOT NULL, timestamp INTEGER NOT NULL, metadata_json TEXT
            );
            INSERT INTO drive_sessions VALUES ('s1', 100, 110, 1, NULL, 'obd', NULL);
            INSERT INTO telemetry_samples VALUES
              (1, 's1', 'engine_rpm', 1800, 'rpm', 105, 'obd', 'good', NULL, 1);
            PRAGMA user_version = 3;
          """),
        ),
      );
      addTearDown(migrated.close);

      final repository = RecordingDatabaseRepository(migrated);
      final legacySample = (await repository.listSamples('s1')).single;
      expect(legacySample.timestamp.millisecondsSinceEpoch, 105000);
      expect(
        (await migrated.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        4,
      );
    },
  );
}

Future<void> _expectAppendOnly(AppDatabase database, int id) async {
  await database.customStatement('PRAGMA recursive_triggers = OFF');
  for (final sql in [
    "UPDATE audit_events SET message = 'changed' WHERE id = $id",
    'DELETE FROM audit_events WHERE id = $id',
    "INSERT OR REPLACE INTO audit_events (rowid, event_type, message, timestamp) "
        "VALUES ($id, 'test', 'replaced', 0)",
    "INSERT INTO audit_events (id, event_type, message, timestamp) "
        "VALUES ($id, 'test', 'upserted', 0) "
        "ON CONFLICT(id) DO UPDATE SET message = excluded.message",
  ]) {
    await expectLater(
      database.customStatement(sql),
      throwsA(
        predicate<Object>(
          (e) => e.toString().contains('Audit events are append-only'),
        ),
      ),
    );
  }
  expect((await database.listAuditEvents()).single.message, 'retained');
  expect(
    await database.recordAuditEvent(eventType: 'test', message: 'second'),
    greaterThan(id),
  );
}

AppDatabase _openDatabase() {
  final database = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(database.close);
  return database;
}

TelemetrySample _sample(DateTime timestamp) => TelemetrySample(
  signalId: 'engine_rpm',
  value: 1500,
  unit: 'rpm',
  timestamp: timestamp,
  source: SignalSource.simulator,
  quality: SignalQuality.good,
  sequence: 1,
);
