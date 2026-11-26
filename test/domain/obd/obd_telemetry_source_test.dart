import 'dart:async';
import 'dart:typed_data';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  test(
    'loopback adapter closes the full transport→ELM→telemetry pipeline',
    () async {
      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(SimulatorElmConnection()),
        polling: const ObdPollingProfile(
          tick: Duration(milliseconds: 20),
          normalEvery: Duration(milliseconds: 40),
          slowEvery: Duration(milliseconds: 60),
        ),
      );
      final received = <TelemetrySample>[];
      final subscription = source.samples.listen(received.add);
      addTearDown(subscription.cancel);

      await source.start();
      // Give the loop a few ticks to sample fast, normal and slow groups.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await source.stop();
      await source.dispose();

      expect(received, isNotEmpty);
      final bySignal = <String, TelemetrySample>{
        for (final sample in received.where((s) => s.isUsable))
          sample.signalId: sample,
      };
      // All six catalog signals reached the snapshot at least once.
      expect(
        bySignal.keys,
        containsAll(<String>[
          'engine_rpm',
          'vehicle_speed',
          'coolant_temperature',
          'engine_load',
          'intake_air_temperature',
          'battery_voltage',
        ]),
      );
      for (final sample in bySignal.values) {
        expect(sample.source, SignalSource.obd);
        expect(sample.quality, SignalQuality.good);
        expect(sample.value, isNotNull);
        expect(sample.value!.isFinite, isTrue);
      }
      expect(bySignal['engine_rpm']!.value, inInclusiveRange(700, 2700));
      expect(bySignal['vehicle_speed']!.value, inInclusiveRange(0, 80));
      expect(bySignal['battery_voltage']!.value, inInclusiveRange(13.0, 14.5));
    },
  );

  test(
    'unsupported PID keeps the last good value with explicit quality',
    () async {
      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(
          SimulatorElmConnection(
            replyOverrides: <String, List<String>>{
              '010C': <String>['NO DATA'],
            },
          ),
        ),
        polling: const ObdPollingProfile(
          tick: Duration(milliseconds: 20),
          normalEvery: Duration(hours: 1),
          slowEvery: Duration(hours: 1),
        ),
      );
      final received = <TelemetrySample>[];
      final subscription = source.samples.listen(received.add);
      addTearDown(subscription.cancel);

      await source.start();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await source.stop();
      await source.dispose();

      final rpmSamples = received
          .where((sample) => sample.signalId == 'engine_rpm')
          .toList(growable: false);
      expect(rpmSamples, isNotEmpty);
      // Normal stop cannot emit a spurious decodeError from the cancelled poll.
      for (final sample in rpmSamples) {
        expect(sample.quality, SignalQuality.timeout);
        expect(sample.value, isNull);
      }
    },
  );
  test(
    'disposing an unstarted source still releases a preconnected engine',
    () async {
      final engine = _ControlledEngine();
      final source = ObdTelemetrySource(engine: engine);
      await source.dispose();
      expect(engine.closed, isTrue);
      expect(engine.initializations, 0);
    },
  );

  test('AT success without ECU response is not ready', () async {
    final source = ObdTelemetrySource(
      engine: Elm327ProtocolEngine(
        SimulatorElmConnection(
          replyOverrides: {
            '0100': ['NO DATA'],
          },
        ),
      ),
    );
    final controller = ConnectionController(source);
    await controller.connect();
    expect(controller.status, ConnectionStatus.failed);
    controller.dispose();
    await source.dispose();
  });

  test(
    'stop during handshake cannot revive polling and closes late engine',
    () async {
      final gate = Completer<ObdProtocolEngine>();
      final engine = _ControlledEngine();
      final source = ObdTelemetrySource(engineFactory: () => gate.future);
      final opening = source.start();
      await source.stop();
      gate.complete(engine);
      await opening;
      expect(engine.closed, isTrue);
      expect(engine.initializations, 0);
      await source.dispose();
    },
  );

  test(
    'concurrent starts share initialization; factory reconnect uses fresh engine',
    () async {
      final engines = <_ControlledEngine>[];
      final source = ObdTelemetrySource(
        engineFactory: () async {
          final engine = _ControlledEngine();
          engines.add(engine);
          return engine;
        },
      );
      await Future.wait([source.start(), source.start()]);
      expect(engines.length, 1);
      expect(engines.single.initializations, 1);
      await source.stop();
      await source.start();
      expect(engines.length, 2);
      expect(engines.first.closed, isTrue);
      await source.dispose();
    },
  );

  test(
    'unsupported bitmap skips wire polling for unsupported signals',
    () async {
      final engine = _ControlledEngine(mask: [0, 0x10, 0, 0]); // only PID 0C
      final source = ObdTelemetrySource(engine: engine);
      final samples = <TelemetrySample>[];
      final subscription = source.samples.listen(samples.add);
      await source.start();
      await Future<void>.delayed(Duration.zero);
      expect(engine.requests, contains('0C'));
      expect(engine.requests, isNot(contains('0D')));
      expect(
        samples.where((s) => s.signalId == 'vehicle_speed').single.quality,
        SignalQuality.unsupported,
      );
      await source.stop();
      await subscription.cancel();
      await source.dispose();
    },
  );

  test(
    'transport death updates connection state and invalidates all last-good values',
    () async {
      final engine = _ControlledEngine();
      final source = ObdTelemetrySource(
        engine: engine,
        polling: const ObdPollingProfile(tick: Duration(milliseconds: 10)),
      );
      final connection = ConnectionController(source);
      final telemetry = TelemetryController(source);
      await connection.connect();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(telemetry.snapshot['vehicle_speed']!.isUsable, isTrue);
      final history = telemetry.history('vehicle_speed').length;
      engine.fail = true;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(connection.status, ConnectionStatus.failed);
      expect(
        telemetry.snapshot.samples.values.every(
          (s) => s.quality == SignalQuality.stale,
        ),
        isTrue,
      );
      expect(telemetry.history('vehicle_speed').length, history);
      telemetry.dispose();
      connection.dispose();
      await source.dispose();
    },
  );

  test('cancel opening callback is used before any engine exists', () async {
    final gate = Completer<ObdProtocolEngine>();
    var cancelled = false;
    final source = ObdTelemetrySource(
      engineFactory: () => gate.future,
      cancelOpening: () async {
        cancelled = true;
        gate.completeError(StateError('cancelled'));
      },
    );
    final controller = ConnectionController(source);
    final opening = controller.connect();
    await Future<void>.delayed(Duration.zero);
    await controller.disconnect();
    await opening;
    expect(cancelled, isTrue);
    expect(controller.status, ConnectionStatus.disconnected);
    controller.dispose();
    await source.dispose();
  });

  test(
    'loopback sessions are explicitly marked simulator in production config',
    () async {
      final source = ObdTelemetrySource(
        engine: _ControlledEngine(),
        source: SignalSource.simulator,
      );
      final first = source.samples.first;
      await source.start();
      expect((await first).source, SignalSource.simulator);
      await source.dispose();
    },
  );
}

class _ControlledEngine implements ObdProtocolEngine {
  _ControlledEngine({this.mask = const [255, 255, 255, 255]});
  final List<int> mask;
  bool closed = false;
  bool fail = false;
  int initializations = 0;
  final requests = <String?>[];
  @override
  Future<void> initialize() async {
    initializations++;
  }

  @override
  Future<ObdResponse> execute(ObdRequest request) async {
    if (fail || closed) throw StateError('Disconnected');
    requests.add(request.pid);
    return ObdResponse(
      requestId: request.requestId,
      payload: Uint8List.fromList(request.pid == '00' ? mask : [15, 160]),
      rawText: request.service == 'AT' ? '13.8V' : 'fixture',
      latency: Duration.zero,
      quality: ResponseQuality.good,
    );
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}
