import 'dart:async';
import 'dart:typed_data';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  void allowSend(double? speed) {}

  test('the in-flight speed poll can veto a clear before Mode 04', () async {
    final engine = _GatedPollEngine(pollSpeed: true);
    final source = ObdTelemetrySource(engine: engine);
    addTearDown(source.dispose);
    await source.start();
    await engine.pollStarted.future;

    final clearing = source.clearDtcs(
      userConfirmed: true,
      beforeSend: (speed) {
        expect(speed, 15);
        throw StateError('Vehicle moved before dispatch');
      },
    );
    final rejected = expectLater(clearing, throwsStateError);
    engine.pollReleased.complete();
    await rejected;
    expect(engine.services, isNot(contains('04')));
  });

  test('clear waits for polling and the preceding DTC read', () async {
    final engine = _GatedPollEngine();
    final source = ObdTelemetrySource(engine: engine);
    addTearDown(source.dispose);
    await expectLater(
      source.clearDtcs(userConfirmed: true, beforeSend: allowSend),
      throwsStateError,
    );
    await source.start();
    await engine.pollStarted.future;
    await expectLater(
      source.clearDtcs(userConfirmed: false, beforeSend: allowSend),
      throwsArgumentError,
    );
    final before = source.readDtcs();
    final clearing = source.clearDtcs(
      userConfirmed: true,
      beforeSend: allowSend,
    );
    final after = source.readDtcs();
    await expectLater(
      source.clearDtcs(userConfirmed: true, beforeSend: allowSend),
      throwsStateError,
    );
    expect(engine.services, isNot(contains('04')));
    engine.pollReleased.complete();
    expect((await before).map((record) => record.code), ['P0133']);
    await clearing;
    expect(await after, isEmpty);
    expect(engine.services, [
      '01',
      '01',
      '03',
      '07',
      '0A',
      '01',
      '04',
      '03',
      '07',
      '0A',
    ]);
  });

  test('a clear queued behind a poll cannot survive disconnect', () async {
    final engine = _GatedPollEngine();
    final source = ObdTelemetrySource(engine: engine);
    addTearDown(source.dispose);
    await source.start();
    await engine.pollStarted.future;
    final clearing = expectLater(
      source.clearDtcs(userConfirmed: true, beforeSend: allowSend),
      throwsA(isA<ElmConnectionClosedException>()),
    );
    await source.stop();
    engine.pollReleased.complete();
    await clearing;
    expect(engine.services, isNot(contains('04')));
  });

  test(
    'loopback Mode 04 removes stored and pending codes and preserves permanent',
    () async {
      final loopback = _TracingLoopback(
        replyOverrides: {
          '010D': ['410D00'],
          '0A': ['4A 01 04 20'],
        },
      );
      final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(loopback));
      addTearDown(source.dispose);
      await source.start();
      final before = await source.readDtcs();
      expect(
        before.map((record) => record.status),
        containsAll(['stored', 'pending', 'permanent']),
      );
      await source.clearDtcs(userConfirmed: true, beforeSend: allowSend);
      final remaining = await source.readDtcs();
      expect(remaining.map((record) => (record.code, record.status)), [
        ('P0420', 'permanent'),
      ]);
      final clearIndex = loopback.writes.indexOf('04');
      expect(loopback.writes.skip(clearIndex).take(4), [
        '04',
        '03',
        '07',
        '0A',
      ]);
    },
  );

  test('hardware clear fails closed without a fresh standard speed', () async {
    for (final reply in [
      ['NO DATA'],
      ['410D0000'],
      ['410D', '410D00'],
    ]) {
      final loopback = _TracingLoopback(replyOverrides: {'010D': reply});
      final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(loopback));
      addTearDown(source.dispose);
      await source.start();
      await expectLater(
        source.clearDtcs(userConfirmed: true, beforeSend: allowSend),
        throwsA(DtcClearSpeedFailure.unavailable),
      );
      expect(loopback.writes, isNot(contains('04')));
    }
  });

  test(
    'fresh speed from a moving ECU vetoes a clear after a parked poll',
    () async {
      final loopback = _TracingLoopback(
        replyOverrides: {
          '010D': ['410D00'],
        },
      );
      final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(loopback));
      addTearDown(source.dispose);
      final parked = source.samples.firstWhere(
        (sample) => sample.signalId == 'vehicle_speed' && sample.value == 0,
      );
      await source.start();
      await parked;
      loopback.replyOverrides['010D'] = ['410D00', '410D32'];
      await expectLater(
        source.clearDtcs(userConfirmed: true, beforeSend: allowSend),
        throwsA(DtcClearSpeedFailure.moving),
      );
      expect(loopback.writes, isNot(contains('04')));
    },
  );

  test('probes all advertised banks and samples their extended PIDs', () async {
    final adapter = _TracingLoopback();
    final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(adapter));
    addTearDown(source.dispose);
    final samples = source.samples.where((sample) => sample.isUsable);
    final extended = samples.firstWhere(
      (sample) => sample.signalId == 'engine_oil_temperature',
    );
    final tank = samples.firstWhere(
      (sample) => sample.signalId == 'fuel_tank_level',
    );
    final volts = samples.firstWhere(
      (sample) => sample.signalId == 'control_module_voltage',
    );
    await source.start();
    expect((await extended).value, 100);
    expect((await tank).value, 60);
    expect((await volts).value, closeTo(13.78, 0.001));
    expect(
      adapter.writes,
      containsAllInOrder(['0100', '0120', '0140', '012F', '0142', '015C']),
    );
  });

  test('combines ECU bitmaps and stops at an unavailable upper bank', () async {
    final adapter = _TracingLoopback(
      replyOverrides: {
        '0100': ['410000100000', '41 00 00 08 00 01', '7F 01 31'],
        '010C': ['41 0C FF', '41 0C 0F A0'],
        '0120': ['NO DATA'],
      },
    );
    final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(adapter));
    addTearDown(source.dispose);
    final speed = source.samples.firstWhere(
      (sample) => sample.signalId == 'vehicle_speed',
    );
    final rpm = source.samples.firstWhere(
      (sample) => sample.signalId == 'engine_rpm',
    );
    final tank = source.samples.firstWhere(
      (sample) => sample.signalId == 'fuel_tank_level',
    );
    await source.start();
    expect((await speed).isUsable, isTrue);
    expect((await rpm.timeout(const Duration(seconds: 2))).value, 1000);
    expect((await tank).quality, SignalQuality.unsupported);
    expect(
      adapter.writes,
      containsAllInOrder(['0100', '0120', '010C', '010D']),
    );
    expect(adapter.writes, isNot(contains('0140')));
  });

  test('DTC scan waits for an active poll on a non-queuing engine', () async {
    final engine = _GatedPollEngine();
    final source = ObdTelemetrySource(engine: engine);
    addTearDown(source.dispose);
    await source.start();
    await engine.pollStarted.future;
    final read = source.readDtcs();
    await Future<void>.delayed(Duration.zero);
    expect(engine.services, ['01', '01']);
    engine.pollReleased.complete();
    expect((await read).map((record) => record.code), ['P0133']);
    expect(engine.services.take(5), ['01', '01', '03', '07', '0A']);
  });

  test(
    'retry polls with a fresh engine while old failure cleanup is pending',
    () async {
      final old = _ClosingEngine();
      addTearDown(() {
        if (!old.release.isCompleted) old.release.complete();
      });
      final replacement = _ControlledEngine(mask: [0, 0x10, 0, 0]);
      final engines = [old, replacement].iterator;
      final source = ObdTelemetrySource(
        engineFactory: () async {
          engines.moveNext();
          return engines.current;
        },
      );
      addTearDown(source.dispose);
      final failed = source.events.firstWhere(
        (event) => event.status == ConnectionStatus.failed,
      );
      await source.start();
      await failed;
      expect(old.closed, isFalse);
      final rpm = source.samples.firstWhere(
        (sample) => sample.signalId == 'engine_rpm' && sample.isUsable,
      );
      await source.start();
      expect((await rpm.timeout(const Duration(seconds: 2))).value, 1000);
      old.release.complete();
    },
  );

  test(
    'stop during connecting notification cancels before factory opens',
    () async {
      var opened = false;
      final source = ObdTelemetrySource(
        engineFactory: () async {
          opened = true;
          return _ControlledEngine();
        },
      );
      addTearDown(source.dispose);
      late Future<void> stop;
      final listener = source.events.listen((event) {
        if (event.status == ConnectionStatus.connecting) stop = source.stop();
      });
      addTearDown(listener.cancel);
      await source.start();
      await stop;
      expect(opened, isFalse);
    },
  );

  test(
    'controller preserves a failure before hardware start returns',
    () async {
      final source = _FailureAtStart();
      final controller = ConnectionController(source);
      addTearDown(source.dispose);
      addTearDown(controller.dispose);
      await controller.connect();
      expect(controller.status, ConnectionStatus.failed);
      expect(controller.lastError, contains('poll failed'));
    },
  );

  test(
    'DTC reads share one in-flight scan and use only the three read modes',
    () async {
      final adapter = _TracingLoopback(
        replyOverrides: {
          '0A': ['7F 0A 11', '4A 01 D0 16'],
        },
      );
      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(adapter, profile: ElmAdapterProfile.auto),
      );
      addTearDown(source.dispose);
      await expectLater(source.readDtcs(), throwsStateError);
      await source.start();
      final scan = source.readDtcs();
      expect(source.readDtcs(), same(scan));
      final records = await scan;
      expect(records.map((r) => r.code), [
        'P0133',
        'P0420',
        'C0123',
        'U0100',
        'P0301',
        'U1016',
      ]);
      expect(records.map((r) => r.status).toSet(), {
        'stored',
        'pending',
        'permanent',
      });
      expect(records.map((r) => r.readAt).toSet(), hasLength(1));
      expect(adapter.writes.where((c) => c.length == 2), ['03', '07', '0A']);
    },
  );

  test(
    'NO DATA is empty and unsupported modes do not hide successful reads',
    () async {
      final adapter = _TracingLoopback(
        replyOverrides: {
          '03': ['NO DATA'],
          '07': ['7F 07 11'],
          '0A': ['?'],
        },
      );
      final source = ObdTelemetrySource(engine: Elm327ProtocolEngine(adapter));
      addTearDown(source.dispose);
      await source.start();
      expect(await source.readDtcs(), isEmpty);
      expect(adapter.writes.where((c) => c.length == 2), ['03', '07', '0A']);
    },
  );

  test(
    'malformed DTC frames fail the scan without reporting no faults',
    () async {
      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(
          SimulatorElmConnection(
            replyOverrides: {
              '03': ['7E8 04 43 01 01 33'],
            },
          ),
        ),
      );
      addTearDown(source.dispose);
      await source.start();
      await expectLater(source.readDtcs(), throwsStateError);
    },
  );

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

  test(
    'transport EOF during idle polling gap immediately fails connection and marks readings stale',
    () async {
      final connection = _ScriptedIdleConnection();
      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(connection),
        polling: const ObdPollingProfile(
          tick: Duration(seconds: 5),
          normalEvery: Duration(seconds: 5),
          slowEvery: Duration(seconds: 5),
        ),
      );
      final connectionController = ConnectionController(source);
      final telemetry = TelemetryController(source);
      addTearDown(telemetry.dispose);
      addTearDown(connectionController.dispose);
      addTearDown(source.dispose);

      await connectionController.connect();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(connectionController.status, ConnectionStatus.ready);
      expect(telemetry.snapshot['engine_rpm']?.isUsable, isTrue);

      await connection.simulateEof();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(connectionController.status, ConnectionStatus.failed);
      expect(
        telemetry.snapshot.samples.values
            .where((sample) => sample.signalId == 'engine_rpm')
            .single
            .quality,
        SignalQuality.stale,
      );
      expect(
        telemetry.snapshot.samples.values.every(
          (sample) =>
              sample.quality == SignalQuality.stale ||
              sample.quality == SignalQuality.unsupported,
        ),
        isTrue,
      );
    },
  );

  test(
    'text telemetry signals transition to stale on disconnect with rawResponse preserved',
    () async {
      final engine = _ControlledEngine();
      final source = ObdTelemetrySource(
        engine: engine,
        polling: const ObdPollingProfile(tick: Duration(milliseconds: 10)),
        vehicleProfile: VehicleProfile(
          id: 'test.text',
          schemaVersion: 1,
          name: 'Text Signal Profile',
          version: '1.0.0',
          rawJson: '{}',
          compatibility: const ProfileCompatibility(),
          signals: [
            VehicleProfileSignal(
              id: 'ascii_tag',
              label: 'ASCII Tag',
              pid: '010C',
              unit: 'none',
              updateGroup: ProfileUpdateGroup.fast,
              decodeText: (_) => 'ECU-OK',
            ),
          ],
        ),
      );
      addTearDown(source.dispose);

      final emitted = <TelemetrySample>[];
      final sub = source.samples
          .where((s) => s.signalId == 'ascii_tag')
          .listen(emitted.add);
      addTearDown(sub.cancel);

      await source.start();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(
        emitted.any(
          (s) => s.quality == SignalQuality.good && s.rawResponse == 'ECU-OK',
        ),
        isTrue,
      );

      await source.stop();
      await Future<void>.delayed(Duration.zero);
      expect(emitted.last.quality, SignalQuality.stale);
      expect(emitted.last.rawResponse, 'ECU-OK');
    },
  );
}

class _TracingLoopback extends SimulatorElmConnection {
  _TracingLoopback({super.replyOverrides});

  final writes = <String>[];

  @override
  Future<void> write(Uint8List data) {
    writes.add(String.fromCharCodes(data).trim());
    return super.write(data);
  }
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
      payload: Uint8List.fromList(switch (request.pid) {
        '00' => mask,
        '20' || '40' => [255, 255, 255, 255],
        '0D' => [0],
        _ => [15, 160],
      }),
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

class _GatedPollEngine extends _ControlledEngine implements ObdDtcClearEngine {
  _GatedPollEngine({bool pollSpeed = false})
    : _pollPid = pollSpeed ? '0D' : '0C',
      super(mask: [0, pollSpeed ? 0x08 : 0x18, 0, 0]);

  final String _pollPid;
  final pollStarted = Completer<void>();
  final pollReleased = Completer<void>();
  final services = <String>[];
  bool _polling = false;
  bool _cleared = false;

  @override
  Future<ObdResponse> clearDiagnosticCodes({
    required void Function() beforeSend,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    beforeSend();
    services.add('04');
    _cleared = true;
    return ObdResponse(
      requestId: 'dtc_clear',
      payload: Uint8List.fromList([0x44]),
      rawText: '44',
      latency: Duration.zero,
      quality: ResponseQuality.good,
    );
  }

  @override
  Future<ObdResponse> execute(ObdRequest request) {
    if (_polling) throw StateError('overlapping exchange');
    services.add(request.service);
    if (request.pid == _pollPid && !pollStarted.isCompleted) {
      pollStarted.complete();
      _polling = true;
      return pollReleased.future.then((_) {
        _polling = false;
        return super.execute(request);
      });
    }
    if (request.pid == '0D' && _pollPid == '0D') {
      return Future.value(
        ObdResponse(
          requestId: request.requestId,
          payload: Uint8List.fromList([15]),
          rawText: '410D0F',
          latency: Duration.zero,
          quality: ResponseQuality.good,
        ),
      );
    }
    if (const {'03', '07', '0A'}.contains(request.service)) {
      return Future.value(
        ObdResponse(
          requestId: request.requestId,
          payload: Uint8List(0),
          rawText: request.service == '03' && !_cleared
              ? '43 01 01 33'
              : 'NO DATA',
          latency: Duration.zero,
          quality: ResponseQuality.good,
        ),
      );
    }
    return super.execute(request);
  }
}

class _FailureAtStart implements TelemetryLifecycleSource {
  final _events = StreamController<TransportEvent>.broadcast(sync: true);

  @override
  Stream<TelemetrySample> get samples => const Stream.empty();

  @override
  Stream<TransportEvent> get events => _events.stream;

  @override
  Future<void> start() async {
    for (final status in [ConnectionStatus.ready, ConnectionStatus.failed]) {
      _events.add(
        TransportEvent(
          status: status,
          message: status == ConnectionStatus.failed ? 'poll failed' : '',
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() => _events.close();
}

class _ClosingEngine extends _ControlledEngine {
  _ClosingEngine() : super(mask: [0, 0x10, 0, 0]);

  final release = Completer<void>();

  @override
  Future<ObdResponse> execute(ObdRequest request) async {
    if (request.pid == '0C') throw StateError('poll failed');
    return super.execute(request);
  }

  @override
  Future<void> close() async {
    await release.future;
    await super.close();
  }
}

class _ScriptedIdleConnection implements TransportConnection {
  final StreamController<Uint8List> _bytes =
      StreamController<Uint8List>.broadcast();
  bool _closed = false;

  @override
  Stream<Uint8List> get bytes => _bytes.stream;

  @override
  Future<void> write(Uint8List data) async {
    if (_closed) throw StateError('closed');
    final command = String.fromCharCodes(data).trim().toUpperCase();
    final reply = switch (command) {
      'ATZ' => 'ELM327 v1.5\r>',
      'ATD' || 'ATE0' || 'ATL0' || 'ATS0' || 'ATH0' || 'ATSP0' => 'OK\r>',
      'ATRV' => '13.8V\r>',
      '0100' => '410098180001\r>',
      '010C' => '410C0FA0\r>',
      '010D' => '410D32\r>',
      '0105' => '41055A\r>',
      '0104' => '410464\r>',
      '010F' => '410F3C\r>',
      _ => 'NO DATA\r>',
    };
    scheduleMicrotask(() {
      if (!_closed && !_bytes.isClosed) {
        _bytes.add(Uint8List.fromList(reply.codeUnits));
      }
    });
  }

  Future<void> simulateEof() async {
    _closed = true;
    await _bytes.close();
  }

  @override
  Future<void> close() async {
    _closed = true;
    if (!_bytes.isClosed) {
      await _bytes.close();
    }
  }
}
