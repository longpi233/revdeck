import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/recording/recording_summary.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/recordings/state/recording_controller.dart';

void main() {
  test(
    'records samples in batches, exports CSV/JSON, and deletes sessions',
    () async {
      final repo = _FakeRecordingRepo();
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 3,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      expect(controller.isRecording, isTrue);

      for (var i = 0; i < 4; i++) {
        source.emit('engine_rpm', 1500.0 + i * 100);
      }
      await Future<void>.delayed(Duration.zero);
      expect(controller.liveSampleCount, 4);

      expect(await controller.stopRecording(), isTrue);
      expect(controller.isRecording, isFalse);
      expect(controller.sessions, hasLength(1));

      final session = controller.sessions.single;
      expect(session.sampleCount, 4);

      final csv = await controller.exportSessionCsv(session);
      expect(
        csv,
        contains(
          'session_id,sequence,timestamp,signal_id,value,unit,source,quality',
        ),
      );
      expect(csv, contains('engine_rpm,1500.0,rpm'));

      final jsonStr = await controller.exportSessionJson(session);
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], 1);
      expect(decoded['samples'] as List<dynamic>, hasLength(4));

      await controller.deleteSession(session.id);
      expect(controller.sessions, isEmpty);
    },
  );

  test(
    'recoverInterruptedSessions waits for start and excludes the active ID',
    () async {
      final gate = Completer<void>();
      final repo = _FakeRecordingRepo();
      final stale = await repo.startSession();
      await repo.appendSamples(stale.id, [_sample()]);
      repo.startGate = gate;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(() => repo, source);
      addTearDown(source.dispose);
      addTearDown(controller.dispose);

      final starting = controller.startRecording();
      await Future<void>.delayed(Duration.zero);
      final loading = controller.loadSessions();
      await Future<void>.delayed(Duration.zero);
      expect(repo.recoveryCalls, isEmpty);
      gate.complete();
      expect(await starting, isTrue);
      await loading;

      final active = controller.activeSession!;
      expect(active.sourceLabel, 'simulator');
      expect(repo.recoveryCalls, [active.id]);
      final sessions = {
        for (final session in controller.sessions) session.id: session,
      };
      expect(sessions[active.id]?.endedAt, isNull);
      expect(sessions[stale.id]?.endedAt, _sample().timestamp);
      expect(sessions[stale.id]?.sampleCount, 1);
    },
  );

  test(
    'captures OBD adapter metadata and identifies ELM loopback as simulator',
    () async {
      final repo = _FakeRecordingRepo();
      final obd = _RecordingObdSource(SignalSource.obd);
      final loopback = _RecordingObdSource(SignalSource.simulator);
      final controller = RecordingController(() => repo, obd);
      addTearDown(obd.dispose);
      addTearDown(loopback.dispose);
      addTearDown(controller.dispose);

      expect(await controller.startRecording(), isTrue);
      expect(controller.activeSession?.sourceLabel, 'obd');
      expect(controller.activeSession?.adapterName, 'ELM327 v1.5');
      expect(await controller.updateSource(loopback), isTrue);
      expect(await controller.startRecording(), isTrue);
      expect(controller.activeSession?.sourceLabel, 'simulator');
    },
  );

  test(
    'deleteSimulatorSessions and deleteSessionsOlderThan preserve active recording',
    () async {
      final repo = _FakeRecordingRepo();
      final source = _FakeTelemetrySource();
      final controller = RecordingController(() => repo, source);
      addTearDown(source.dispose);
      addTearDown(controller.dispose);
      final simulator = await repo.startSession();
      final recent = await repo.startSession(sourceLabel: 'obd');
      final old = await repo.startSession(sourceLabel: 'obd');
      for (final session in [simulator, recent, old]) {
        await repo.endSession(session.id);
      }
      repo._sessions[recent.id] = repo._sessions[recent.id]!.copyWith(
        startedAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      repo._sessions[old.id] = repo._sessions[old.id]!.copyWith(
        startedAt: DateTime.now().subtract(const Duration(days: 45)),
      );
      expect(await controller.startRecording(), isTrue);
      final activeId = controller.activeSession!.id;
      repo._sessions[activeId] = repo._sessions[activeId]!.copyWith(
        startedAt: DateTime.now().subtract(const Duration(days: 45)),
      );

      await controller.deleteSimulatorSessions();
      expect(controller.sessions.map((session) => session.id).toSet(), {
        recent.id,
        old.id,
        activeId,
      });
      await controller.deleteSessionsOlderThan(const Duration(days: 30));
      expect(controller.sessions.map((session) => session.id).toSet(), {
        recent.id,
        activeId,
      });
      expect(controller.activeSession?.id, activeId);
    },
  );

  test('DriveSessionSummary computes usable signal stats and duration', () {
    final start = _sample().timestamp;
    final end = start.add(const Duration(seconds: 6));
    final session = DriveSession(id: 'summary', startedAt: start, endedAt: end);
    final summary = DriveSessionSummary.fromSamples(session, [
      _sample(value: 1000),
      _sample(value: 3500),
      _sample(value: 1500),
      _sample(value: 8888).copyWith(quality: SignalQuality.stale),
      _sample(value: null),
      _sample(value: double.infinity),
      _sample(value: 42).copyWith(signalId: 'vehicle_speed', unit: 'km/h'),
    ]);

    expect(summary.duration, const Duration(seconds: 6));
    expect(summary.totalSamples, 7);
    expect(summary.usableSamples, 4);
    expect(summary.signals.map((signal) => signal.signalId), [
      'engine_rpm',
      'vehicle_speed',
    ]);
    final rpm = summary.signals.first;
    expect(
      (rpm.min, rpm.average, rpm.max, rpm.count, rpm.unit),
      (1000.0, 2000.0, 3500.0, 3, 'rpm'),
    );
    expect(summary.signals.last.average, 42);
    expect(
      DriveSessionSummary.fromSamples(session.copyWith(endedAt: null), [
        _sample().copyWith(timestamp: end),
        _sample(),
      ]).duration,
      const Duration(seconds: 6),
    );
    expect(
      DriveSessionSummary.fromSamples(
        session.copyWith(endedAt: null),
        [],
      ).duration,
      Duration.zero,
    );
  });

  test(
    'CSV and JSON omit raw payloads by default and include them on opt-in',
    () async {
      final repo = _FakeRecordingRepo();
      final source = _FakeTelemetrySource();
      final controller = RecordingController(() => repo, source);
      addTearDown(source.dispose);
      addTearDown(controller.dispose);
      final session = await repo.startSession(
        sourceLabel: 'obd',
        adapterName: 'ELM327',
      );
      const payload = '41 0C,"vehicle-id"\r\n42';
      await repo.appendSamples(session.id, [
        _sample().copyWith(rawResponse: payload),
      ]);

      final csv = await controller.exportSessionCsv(session);
      expect(csv, isNot(contains('raw_response')));
      expect(csv, isNot(contains('vehicle-id')));
      final rawCsv = await controller.exportSessionCsv(
        session,
        redactSensitive: false,
      );
      expect(rawCsv, contains('quality,raw_response'));
      expect(rawCsv, contains('"41 0C,""vehicle-id""\r\n42"'));

      final json =
          jsonDecode(await controller.exportSessionJson(session))
              as Map<String, dynamic>;
      expect(json['redacted'], isTrue);
      expect((json['samples'] as List).single, isNot(contains('rawResponse')));
      expect(json['session']['sourceLabel'], 'obd');
      expect(json['session'], isNot(contains('adapterName')));
      expect(json['session']['sampleCount'], 1);
      final rawJson =
          jsonDecode(
                await controller.exportSessionJson(
                  session,
                  redactSensitive: false,
                ),
              )
              as Map<String, dynamic>;
      expect(rawJson['redacted'], isFalse);
      expect(rawJson['session']['adapterName'], 'ELM327');
      expect((rawJson['samples'] as List).single['rawResponse'], payload);
    },
  );

  test(
    'write failure retains buffered samples and active session until retry succeeds',
    () async {
      final repo = _FakeRecordingRepo()..failAppend = true;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      source.emit('engine_rpm', 1800.0);
      await Future<void>.delayed(Duration.zero);

      expect(await controller.stopRecording(), isFalse);
      expect(controller.isRecording, isTrue);
      expect(controller.error, isA<StateError>());
      expect(controller.sessions.single.sampleCount, 0);
      expect(controller.sessions.single.endedAt, isNull);

      // Once storage recovers, retrying stopRecording flushes preserved samples
      // and closes the session without data loss.
      repo.failAppend = false;
      await controller.loadSessions();
      expect(controller.error, isA<StateError>());
      source.emit('engine_rpm', 1900.0);
      await Future<void>.delayed(Duration.zero);
      expect(await controller.stopRecording(), isTrue);
      expect(controller.isRecording, isFalse);
      expect(controller.error, isNull);
      expect(controller.sessions.single.sampleCount, 2);
      expect(controller.sessions.single.endedAt, isNotNull);
    },
  );

  test('slow repository coalesces repeated flush calls', () async {
    final gate = Completer<void>();
    final repo = _FakeRecordingRepo()..appendGate = gate;
    final source = _FakeTelemetrySource();
    final controller = RecordingController(() => repo, source);
    addTearDown(source.dispose);
    addTearDown(controller.dispose);
    expect(await controller.startRecording(), isTrue);
    source.emit('engine_rpm', 1700);
    await Future<void>.delayed(Duration.zero);
    final first = controller.flush();
    for (var i = 0; i < 50; i++) {
      expect(controller.flush(), same(first));
    }
    gate.complete();
    await first;
    expect(await controller.stopRecording(), isTrue);
    expect(controller.sessions.single.sampleCount, 1);
  });

  test(
    'source switch while start refreshes session history uses new source',
    () async {
      final gate = Completer<void>();
      final repo = _FakeRecordingRepo()..listGate = gate;
      final oldSource = _FakeTelemetrySource();
      final newSource = _FakeTelemetrySource();
      final controller = RecordingController(() => repo, oldSource);
      addTearDown(oldSource.dispose);
      addTearDown(newSource.dispose);
      addTearDown(controller.dispose);
      final started = controller.startRecording();
      await Future<void>.delayed(Duration.zero);
      expect(await controller.updateSource(newSource), isTrue);
      gate.complete();
      expect(await started, isTrue);
      oldSource.emit('engine_rpm', 1000);
      newSource.emit('engine_rpm', 2000);
      await Future<void>.delayed(Duration.zero);
      expect(await controller.stopRecording(), isTrue);
      expect(
        (await repo.listSamples(
          controller.sessions.single.id,
        )).map((s) => s.value),
        [2000.0],
      );
    },
  );

  test(
    'endSession failure retains active session so retry closes it cleanly',
    () async {
      final repo = _FakeRecordingRepo()..failEnd = true;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      source.emit('engine_rpm', 1900.0);
      await Future<void>.delayed(Duration.zero);

      expect(await controller.stopRecording(), isFalse);
      expect(controller.isRecording, isTrue);
      expect(controller.error, isA<StateError>());
      expect(controller.sessions.single.endedAt, isNull);

      repo.failEnd = false;
      expect(await controller.stopRecording(), isTrue);
      expect(controller.isRecording, isFalse);
      expect(controller.sessions.single.sampleCount, 1);
      expect(controller.sessions.single.endedAt, isNotNull);
    },
  );

  test(
    'transient write failure retains buffered batch until subsequent flush succeeds',
    () async {
      final repo = _FakeRecordingRepo()..failAppend = true;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 2,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      source.emit('engine_rpm', 1500.0);
      source.emit('engine_rpm', 1600.0);
      await Future<void>.delayed(Duration.zero);
      expect(controller.error, isA<StateError>());

      repo.failAppend = false;
      source.emit('engine_rpm', 1700.0);
      await Future<void>.delayed(Duration.zero);

      expect(await controller.stopRecording(), isTrue);
      expect(controller.error, isNull);
      expect(controller.sessions.single.sampleCount, 3);
    },
  );

  test(
    'buffer cap drops excess samples cleanly and marks stopRecording failed',
    () async {
      final gate = Completer<void>();
      final repo = _FakeRecordingRepo()..appendGate = gate;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 2,
        maxBufferedSamples: 3,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      for (var i = 0; i < 5; i++) {
        source.emit('engine_rpm', 1000.0 + i * 100);
      }
      await Future<void>.delayed(Duration.zero);
      expect(controller.droppedSampleCount, 2);
      expect(controller.error, isA<StateError>());

      gate.complete();
      expect(await controller.stopRecording(), isFalse);
      expect(controller.sessions.single.sampleCount, 3);
    },
  );

  test(
    'updateSource stops active recording cleanly before switching source',
    () async {
      final repo = _FakeRecordingRepo();
      final source1 = _FakeTelemetrySource();
      final source2 = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source1,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source1.dispose);
      addTearDown(source2.dispose);

      expect(await controller.startRecording(), isTrue);
      source1.emit('engine_rpm', 1200.0);
      source1.emit('engine_rpm', 1300.0);
      await Future<void>.delayed(Duration.zero);

      await controller.updateSource(source2);
      expect(controller.isRecording, isFalse);
      expect(controller.sessions, hasLength(1));
      expect(controller.sessions.first.sampleCount, 2);
      expect(controller.sessions.first.endedAt, isNotNull);

      expect(await controller.startRecording(), isTrue);
      source2.emit('engine_rpm', 2100.0);
      await Future<void>.delayed(Duration.zero);
      expect(await controller.stopRecording(), isTrue);
      expect(controller.sessions, hasLength(2));
      expect(controller.sessions.last.sampleCount, 1);
    },
  );

  test(
    'overlapping updateSource calls during active stop converge to the latest source',
    () async {
      final gate = Completer<void>();
      final repo = _FakeRecordingRepo()..appendGate = gate;
      final sourceA = _FakeTelemetrySource();
      final sourceB = _FakeTelemetrySource();
      final sourceC = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        sourceA,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(sourceA.dispose);
      addTearDown(sourceB.dispose);
      addTearDown(sourceC.dispose);

      expect(await controller.startRecording(), isTrue);
      sourceA.emit('engine_rpm', 1100.0);
      await Future<void>.delayed(Duration.zero);

      final switchToB = controller.updateSource(sourceB);
      final switchToC = controller.updateSource(sourceC);
      gate.complete();
      expect(await Future.wait(<Future<bool>>[switchToB, switchToC]), [
        true,
        true,
      ]);

      // Next recording must listen to sourceC, not sourceB.
      expect(await controller.startRecording(), isTrue);
      sourceB.emit('engine_rpm', 2222.0);
      sourceC.emit('engine_rpm', 3333.0);
      await Future<void>.delayed(Duration.zero);
      expect(await controller.stopRecording(), isTrue);
      final samples = await repo.listSamples(controller.sessions.last.id);
      expect(samples.map((s) => s.value), [3333.0]);
    },
  );

  test('filters recorded samples by selected signal IDs', () async {
    final repo = _FakeRecordingRepo();
    final source = _FakeTelemetrySource();
    final controller = RecordingController(
      () => repo,
      source,
      flushBatchSize: 10,
      flushInterval: const Duration(minutes: 5),
    );
    addTearDown(controller.dispose);
    addTearDown(source.dispose);

    controller.setSelectedSignalIds({'engine_rpm'});
    expect(controller.recordAllSignals, isFalse);
    expect(controller.isSignalSelected('engine_rpm'), isTrue);
    expect(controller.isSignalSelected('vehicle_speed'), isFalse);

    expect(await controller.startRecording(), isTrue);
    source.emit('engine_rpm', 1500.0);
    source.emit('vehicle_speed', 60.0);
    source.emit('engine_rpm', 1600.0);
    await Future<void>.delayed(Duration.zero);

    expect(controller.liveSampleCount, 2);
    expect(await controller.stopRecording(), isTrue);
    expect(controller.sessions.single.sampleCount, 2);
    final recorded = await repo.listSamples(controller.sessions.single.id);
    expect(recorded.every((s) => s.signalId == 'engine_rpm'), isTrue);

    controller.selectAllSignals();
    expect(controller.recordAllSignals, isTrue);
  });

  test(
    'active-session listSamples, summary, and export include pending buffered samples without duplicates',
    () async {
      final repo = _FakeRecordingRepo();
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      source.emit('engine_rpm', 1200.0);
      source.emit('engine_rpm', 1800.0);
      await Future<void>.delayed(Duration.zero);

      final active = controller.activeSession!;
      final samples = await controller.listSamples(active.id);
      expect(samples.map((s) => s.value), [1200.0, 1800.0]);

      final summary = await controller.summarizeSession(active);
      expect(summary.totalSamples, 2);
      expect(summary.signals.single.max, 1800.0);

      final csv = await controller.exportSessionCsv(active);
      expect(csv, contains('1800.0'));
      final decoded =
          jsonDecode(await controller.exportSessionJson(active))
              as Map<String, dynamic>;
      expect(decoded['samples'] as List<dynamic>, hasLength(2));
    },
  );

  test(
    'slow or failing stopRecording flush continues capturing live samples without a gap',
    () async {
      final gate = Completer<void>();
      final repo = _FakeRecordingRepo()
        ..appendGate = gate
        ..failAppend = true;
      final source = _FakeTelemetrySource();
      final controller = RecordingController(
        () => repo,
        source,
        flushBatchSize: 10,
        flushInterval: const Duration(minutes: 5),
      );
      addTearDown(controller.dispose);
      addTearDown(source.dispose);

      expect(await controller.startRecording(), isTrue);
      source.emit('engine_rpm', 1400.0);
      await Future<void>.delayed(Duration.zero);

      final stopping = controller.stopRecording();
      await Future<void>.delayed(Duration.zero);
      // Sample emitted while initial stop flush is still in flight.
      source.emit('engine_rpm', 2100.0);
      await Future<void>.delayed(Duration.zero);

      gate.complete();
      expect(await stopping, isFalse);

      // Retry after storage recovers must retain both pre-stop and mid-stop samples.
      repo.failAppend = false;
      expect(await controller.stopRecording(), isTrue);
      final saved = await repo.listSamples(controller.sessions.single.id);
      expect(saved.map((s) => s.value), [1400.0, 2100.0]);
    },
  );
}

TelemetrySample _sample({double? value = 1500}) => TelemetrySample(
  signalId: 'engine_rpm',
  value: value,
  unit: 'rpm',
  timestamp: DateTime.utc(2026, 11, 19, 12, 1),
  source: SignalSource.obd,
  quality: SignalQuality.good,
  sequence: 1,
);

class _RecordingObdSource extends ObdTelemetrySource {
  _RecordingObdSource(SignalSource source)
    : super(
        source: source,
        engineFactory: () async => throw StateError('Unused'),
      );

  @override
  ElmAdapterInfo get adapterInfo => const ElmAdapterInfo(
    adapterBanner: 'ELM327 v1.5',
    profileId: 'test',
    supportsSpacesOff: true,
  );
}

class _FakeTelemetrySource implements TelemetrySource {
  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  int _seq = 0;

  void emit(String signalId, double value) {
    _controller.add(
      TelemetrySample(
        signalId: signalId,
        value: value,
        unit: 'rpm',
        timestamp: DateTime.utc(2026, 11, 19, 12, 0, _seq),
        source: SignalSource.simulator,
        quality: SignalQuality.good,
        sequence: _seq++,
      ),
    );
  }

  @override
  Stream<TelemetrySample> get samples => _controller.stream;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() => _controller.close();
}

class _FakeRecordingRepo implements RecordingRepository {
  final Map<String, DriveSession> _sessions = <String, DriveSession>{};
  final Map<String, List<TelemetrySample>> _samples =
      <String, List<TelemetrySample>>{};
  int _id = 0;
  bool failAppend = false;
  bool failEnd = false;
  Completer<void>? appendGate;
  Completer<void>? listGate;
  Completer<void>? startGate;
  final recoveryCalls = <String?>[];

  @override
  Future<DriveSession> startSession({
    String sourceLabel = 'simulator',
    String? adapterName,
  }) async {
    final session = DriveSession(
      id: 'session-${++_id}',
      startedAt: DateTime.utc(2026, 11, 19, 12),
      sourceLabel: sourceLabel,
      adapterName: adapterName,
    );
    _sessions[session.id] = session;
    _samples[session.id] = <TelemetrySample>[];
    await startGate?.future;
    return session;
  }

  @override
  Future<void> appendSamples(
    String sessionId,
    List<TelemetrySample> samples,
  ) async {
    if (appendGate != null && !appendGate!.isCompleted) {
      await appendGate!.future;
    }
    if (failAppend) {
      throw StateError('Simulated SQLite write error');
    }
    final list = _samples[sessionId]!;
    list.addAll(samples);
    final current = _sessions[sessionId]!;
    _sessions[sessionId] = current.copyWith(sampleCount: list.length);
  }

  @override
  Future<void> endSession(String sessionId) async {
    if (failEnd) {
      throw StateError('Simulated endSession failure');
    }
    final current = _sessions[sessionId];
    if (current != null) {
      _sessions[sessionId] = current.copyWith(
        endedAt: DateTime.utc(2026, 11, 19, 12, 10),
      );
    }
  }

  @override
  Future<void> recoverInterruptedSessions({String? activeSessionId}) async {
    recoveryCalls.add(activeSessionId);
    for (final entry in _sessions.entries) {
      final session = entry.value;
      if (session.id == activeSessionId || session.endedAt != null) continue;
      final samples = _samples[session.id]!;
      _sessions[session.id] = session.copyWith(
        endedAt: samples.isEmpty ? session.startedAt : samples.last.timestamp,
        sampleCount: samples.length,
      );
    }
  }

  @override
  Future<List<DriveSession>> listSessions() async {
    await listGate?.future;
    return _sessions.values.toList(growable: false);
  }

  @override
  Future<List<TelemetrySample>> listSamples(String sessionId) async =>
      List<TelemetrySample>.unmodifiable(
        _samples[sessionId] ?? const <TelemetrySample>[],
      );

  @override
  Future<void> deleteSession(String sessionId) async {
    _sessions.remove(sessionId);
    _samples.remove(sessionId);
  }

  @override
  Future<void> deleteSessionsOlderThan(
    Duration maxAge, {
    String? activeSessionId,
  }) => _deleteFinished(
    activeSessionId,
    (session) => session.startedAt.isBefore(DateTime.now().subtract(maxAge)),
  );

  @override
  Future<void> deleteSimulatorSessions({String? activeSessionId}) =>
      _deleteFinished(
        activeSessionId,
        (session) => session.sourceLabel == 'simulator',
      );

  Future<void> _deleteFinished(
    String? activeSessionId,
    bool Function(DriveSession) matches,
  ) async {
    for (final session in _sessions.values.toList()) {
      if (session.id != activeSessionId &&
          session.endedAt != null &&
          matches(session)) {
        await deleteSession(session.id);
      }
    }
  }
}
