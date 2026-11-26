import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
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

  @override
  Future<DriveSession> startSession() async {
    final session = DriveSession(
      id: 'session-${++_id}',
      startedAt: DateTime.utc(2026, 11, 19, 12),
    );
    _sessions[session.id] = session;
    _samples[session.id] = <TelemetrySample>[];
    return session;
  }

  @override
  Future<void> appendSamples(
    String sessionId,
    List<TelemetrySample> samples,
  ) async {
    final list = _samples[sessionId]!;
    list.addAll(samples);
    final current = _sessions[sessionId]!;
    _sessions[sessionId] = current.copyWith(sampleCount: list.length);
  }

  @override
  Future<void> endSession(String sessionId) async {
    final current = _sessions[sessionId];
    if (current != null) {
      _sessions[sessionId] = current.copyWith(
        endedAt: DateTime.utc(2026, 11, 19, 12, 10),
      );
    }
  }

  @override
  Future<List<DriveSession>> listSessions() async =>
      _sessions.values.toList(growable: false);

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
}
