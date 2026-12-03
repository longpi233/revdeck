import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

import '../../support/profile_fixture.dart';

void main() {
  const importer = VehicleProfileImportService();
  const polling = ObdPollingProfile(tick: Duration(seconds: 10));

  test(
    'decodes a higher bitmap PID, skips unsupported and manual PIDs, and keeps stock signals',
    () async {
      final engine = _Engine();
      final profile = importer.validate(
        profileJson(
          signals: [
            profileSignal(pid: 'E1'),
            profileSignal(
              id: 'second_signal',
              pid: 'E1',
              group: 'slow',
              decoder: {'type': 'formula', 'expression': 'B'},
            ),
            profileSignal(id: 'unsupported_signal', pid: 'E2'),
            profileSignal(id: 'manual_signal', pid: 'E3', group: 'manual'),
            profileSignal(id: 'range_signal', pid: 'E1')
              ..['range'] = {'max': 5},
          ],
        ),
      );
      final source = ObdTelemetrySource(
        engine: engine,
        vehicleProfile: profile,
        polling: polling,
      );
      addTearDown(source.dispose);
      final samples = <String, TelemetrySample>{};
      final capture = source.samples.listen(
        (sample) => samples[sample.signalId] = sample,
      );
      addTearDown(capture.cancel);
      final voltage = source.samples.firstWhere(
        (sample) => sample.signalId == 'battery_voltage',
      );

      await source.start();
      await voltage;
      expect(samples['engine_rpm']?.value, 1000);
      expect(samples['extra_signal']?.value, 10);
      expect(samples['second_signal']?.value, 30);
      expect(samples['unsupported_signal']?.quality, SignalQuality.unsupported);
      expect(samples['range_signal']?.quality, SignalQuality.outOfRange);
      expect(samples['manual_signal'], isNull);
      expect(engine.commands.where((cmd) => cmd == '01E1'), hasLength(1));
      expect(engine.commands, isNot(contains('01E2')));
      expect(engine.commands, isNot(contains('01E3')));
    },
  );

  test(
    'a profile speed override cannot change the diagnostic safety input',
    () async {
      final engine = _Engine();
      final speed = profileSignal(
        id: 'vehicle_speed',
        pid: '0D',
        unit: 'km_h',
        decoder: {'type': 'formula', 'expression': '0'},
      );
      final source = ObdTelemetrySource(
        engine: engine,
        vehicleProfile: importer.validate(profileJson(signals: [speed])),
        polling: polling,
      );
      addTearDown(source.dispose);
      final reported = source.samples.firstWhere(
        (sample) => sample.signalId == 'vehicle_speed',
      );
      await source.start();
      expect((await reported).value, 50);
      final blocked = StateError('Moving');
      await expectLater(
        source.clearDtcs(
          userConfirmed: true,
          beforeSend: (speed) {
            expect(speed, 50);
            throw blocked;
          },
        ),
        throwsA(same(blocked)),
      );
      expect(engine.commands, isNot(contains('04')));
    },
  );

  test('profile changes discard a pending poll for the old decoder', () async {
    final engine = _Engine()..extendedResponse = Completer<void>();
    final original = importer.validate(
      profileJson(
        signals: [profileSignal(pid: 'E1', group: 'fast')],
      ),
    );
    final updated = importer.validate(
      profileJson(
        signals: [
          profileSignal(
            pid: 'E1',
            group: 'fast',
            decoder: {'type': 'formula', 'expression': '99'},
          ),
          profileSignal(id: 'unsupported_signal', pid: 'E2', group: 'fast'),
        ],
      ),
    );
    final source = ObdTelemetrySource(
      engine: engine,
      vehicleProfile: original,
      polling: const ObdPollingProfile(tick: Duration(milliseconds: 20)),
    );
    addTearDown(source.dispose);
    final values = <double?>[];
    final capture = source.samples
        .where((sample) => sample.signalId == 'extra_signal' && sample.isUsable)
        .listen((sample) => values.add(sample.value));
    addTearDown(capture.cancel);
    final nextSample = source.samples.firstWhere(
      (sample) => sample.signalId == 'extra_signal' && sample.isUsable,
    );
    await source.start();
    await engine.extendedStarted.future;
    source.updateVehicleProfile(updated);
    engine.extendedResponse!.complete();
    expect((await nextSample.timeout(const Duration(seconds: 2))).value, 99);
    expect(values, [99]);
    expect(engine.commands, isNot(contains('01E2')));
    expect(engine.commands.where((command) => command == '0100'), hasLength(1));
  });
}

class _Engine implements ObdProtocolEngine, ObdDtcClearEngine {
  final commands = <String>[];
  Completer<void>? extendedResponse;
  final extendedStarted = Completer<void>();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> close() async {}

  @override
  Future<ObdResponse> clearDiagnosticCodes({
    required void Function() beforeSend,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    beforeSend();
    commands.add('04');
    throw StateError('Mode 04 should be blocked');
  }

  @override
  Future<ObdResponse> execute(ObdRequest request) async {
    final command = request.service + (request.pid ?? '');
    commands.add(command);
    if (command == '01E1' && extendedResponse != null) {
      final gate = extendedResponse!;
      extendedStarted.complete();
      await gate.future;
      extendedResponse = null;
    }
    final data = switch (command) {
      '0100' => _bitmap([12, 13, 32]),
      '0120' || '0140' || '0160' || '0180' || '01A0' || '01C0' => _bitmap([32]),
      '01E0' => _bitmap([1, 3]),
      '010C' => [0x0F, 0xA0],
      '010D' => [50],
      '01E1' => [20, 30],
      _ => <int>[],
    };
    return ObdResponse(
      requestId: request.requestId,
      payload: Uint8List.fromList(data),
      rawText: request.service == 'AT' ? '13.5V' : '',
      latency: Duration.zero,
      quality: data.isNotEmpty || request.service == 'AT'
          ? ResponseQuality.good
          : ResponseQuality.unsupported,
    );
  }

  List<int> _bitmap(List<int> offsets) {
    final mask = offsets.fold(0, (mask, offset) => mask | (1 << (32 - offset)));
    return List.generate(4, (i) => (mask >> (24 - i * 8)) & 255);
  }
}
