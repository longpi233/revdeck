import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('stores a drive session and batches telemetry samples', () async {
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
}
