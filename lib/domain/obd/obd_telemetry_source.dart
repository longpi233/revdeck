import 'dart:async';

import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Polling interval groups. ELM327 adapters are strictly request/response, so
/// requests are issued sequentially without pipelining.
class ObdPollingProfile {
  const ObdPollingProfile({
    this.tick = const Duration(milliseconds: 250),
    this.normalEvery = const Duration(seconds: 1),
    this.slowEvery = const Duration(seconds: 5),
  });

  /// Granularity of the internal loop; every fast signal is sampled per tick.
  final Duration tick;

  /// Signals in the normal and slow groups are sampled when their deadline
  /// has elapsed relative to the last attempt.
  final Duration normalEvery;
  final Duration slowEvery;
}

enum _Group { fast, normal, slow }

/// Turns an [ObdProtocolEngine] into a [TelemetrySource]: schedules Mode 01
/// requests, decodes responses through [ObdPidCatalog] and emits samples with
/// explicit quality so widgets can render stale/unsupported states.
class ObdTelemetrySource implements TelemetryLifecycleSource {
  ObdTelemetrySource({
    ObdProtocolEngine? engine,
    Future<ObdProtocolEngine> Function()? engineFactory,
    this.cancelOpening,
    this.source = SignalSource.obd,
    this.probeTimeout = const Duration(seconds: 20),
    this.polling = const ObdPollingProfile(),
    this.staleAfter,
  }) : assert(engine != null || engineFactory != null),
       assert(engine == null || engineFactory == null),
       _engine = engine,
       _seedEngine = engine,
       _engineFactory = engineFactory {
    if (polling.tick <= Duration.zero ||
        polling.normalEvery <= Duration.zero ||
        polling.slowEvery <= Duration.zero) {
      throw ArgumentError('Polling intervals must be positive');
    }
    for (final mapping in ObdPidCatalog.mode01) {
      switch (mapping.signalId) {
        case 'engine_rpm':
        case 'vehicle_speed':
        case 'coolant_temperature':
          _groups[mapping.pid] = _Group.fast;
        case 'engine_load':
        case 'intake_air_temperature':
          _groups[mapping.pid] = _Group.normal;
        default:
          _groups[mapping.pid] = _Group.slow;
      }
    }
  }

  static const String _voltageSignalId = 'battery_voltage';
  static final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0);

  final ObdProtocolEngine? _seedEngine;
  final Future<ObdProtocolEngine> Function()? _engineFactory;
  final Future<void> Function()? cancelOpening;
  final SignalSource source;
  final Duration probeTimeout;
  ObdProtocolEngine? _engine;
  bool _seedUsed = false;
  int _generation = 0;
  Future<void>? _starting;
  final _events = StreamController<TransportEvent>.broadcast(sync: true);
  @override
  Stream<TransportEvent> get events => _events.stream;
  Set<String> _supported = {};

  void _status(ConnectionStatus status, [String message = '']) {
    if (!_disposed) {
      _events.add(
        TransportEvent(
          status: status,
          message: message,
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  final ObdPollingProfile polling;

  /// A good value older than this is re-emitted as [SignalQuality.stale].
  final Duration? staleAfter;

  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  final Map<String, _Group> _groups = <String, _Group>{};
  final Map<String, TelemetrySample> _lastGood = <String, TelemetrySample>{};
  Timer? _timer;
  DateTime _lastNormal = _epoch;
  DateTime _lastSlow = _epoch;
  bool _running = false;
  bool _ticking = false;
  int _sequence = 0;
  bool _disposed = false;

  @override
  Stream<TelemetrySample> get samples => _controller.stream;

  @override
  Future<void> start() {
    if (_disposed) return Future.error(StateError('Telemetry source disposed'));
    if (_running) return Future.value();
    if (_starting != null) return _starting!;
    final generation = ++_generation;
    final future = _start(generation);
    _starting = future;
    return future.whenComplete(() {
      if (_current(generation)) _starting = null;
    });
  }

  Future<void> _start(int generation) async {
    ObdProtocolEngine? engine;
    try {
      _status(ConnectionStatus.connecting);
      if (_engineFactory != null) {
        engine = await _engineFactory();
      } else {
        if (_seedUsed) {
          throw StateError('A fresh engine is required for reconnect');
        }
        _seedUsed = true;
        engine = _seedEngine!;
      }
      if (!_current(generation)) {
        await engine.close();
        return;
      }
      _engine = engine;
      _status(ConnectionStatus.handshaking);
      await engine.initialize();
      if (!_current(generation)) return;
      // ATSP0 selects a protocol; it does not prove an ECU is responding.
      // Automatic protocol search needs a longer first-request deadline.
      final probe = await engine.execute(
        ObdRequest(
          requestId: 'supported_pids',
          service: '01',
          pid: '00',
          timeout: probeTimeout,
        ),
      );
      if (!_current(generation)) return;
      if (probe.quality != ResponseQuality.good || probe.payload.length < 4) {
        throw StateError(
          'Vehicle did not answer the supported-PID probe (${probe.quality.name})',
        );
      }
      final mask = probe.payload
          .take(4)
          .fold<int>(0, (value, byte) => (value << 8) | byte);
      _supported = {
        for (final mapping in ObdPidCatalog.mode01)
          if (mask &
                  (1 <<
                      (32 - int.parse(mapping.pid.substring(2), radix: 16))) !=
              0)
            mapping.pid,
      };
      _lastGood.clear();
      _running = true;
      _lastNormal = _epoch;
      _lastSlow = _epoch;
      for (final mapping in ObdPidCatalog.mode01) {
        if (!_supported.contains(mapping.pid)) {
          _emit(
            signalId: mapping.signalId,
            unit: mapping.unit,
            value: null,
            quality: SignalQuality.unsupported,
            timestamp: DateTime.now(),
          );
        }
      }
      _status(ConnectionStatus.ready);
      _timer = Timer.periodic(polling.tick, (_) => _tick());
      unawaited(_tick());
    } on Object catch (error) {
      await engine?.close();
      if (!_current(generation)) return;
      _engine = null;
      _status(ConnectionStatus.failed, error.toString());
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    final generation = ++_generation;
    final wasOpening = _starting != null && _engine == null;
    _starting = null;
    _running = false;
    _timer?.cancel();
    _timer = null;
    _invalidateReadings();
    final engine = _engine;
    _engine = null;
    if (wasOpening) await cancelOpening?.call();
    await engine?.close();
    if (_current(generation)) _status(ConnectionStatus.disconnected);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _controller.close();
    await _events.close();
  }

  void _invalidateReadings() {
    for (final sample in _lastGood.values.toList()) {
      _emit(
        signalId: sample.signalId,
        unit: sample.unit,
        value: sample.value,
        quality: SignalQuality.stale,
        timestamp: sample.timestamp,
      );
    }
  }

  Future<void> _tick() async {
    if (!_running || _ticking || _disposed) return;
    _ticking = true;
    final generation = _generation;
    final engine = _engine!;
    try {
      final now = DateTime.now();
      for (final entry in _groups.entries) {
        if (!_running || !_current(generation)) return;
        if (!_supported.contains(entry.key)) continue;
        final dueAt = switch (entry.value) {
          _Group.fast => DateTime.fromMillisecondsSinceEpoch(0),
          _Group.normal => _lastNormal.add(polling.normalEvery),
          _Group.slow => _lastSlow.add(polling.slowEvery),
        };
        if (now.isBefore(dueAt)) continue;
        final mapping = ObdPidCatalog.byPid(entry.key);
        if (mapping == null) continue;
        await _pollPid(mapping, engine, generation);
      }
      if (!_running || !_current(generation)) return;
      if (!now.isBefore(_lastSlow.add(polling.slowEvery))) {
        _lastSlow = now;
        await _pollVoltage(engine, generation);
      }
      if (!now.isBefore(_lastNormal.add(polling.normalEvery))) {
        _lastNormal = now;
      }
      _emitStaleMarks(DateTime.now());
    } on Object catch (error) {
      if (_running && _current(generation)) {
        _running = false;
        _timer?.cancel();
        _timer = null;
        _invalidateReadings();
        _status(ConnectionStatus.failed, error.toString());
        await engine.close();
      }
    } finally {
      _ticking = false;
    }
  }

  Future<void> _pollPid(
    PidMapping mapping,
    ObdProtocolEngine engine,
    int generation,
  ) async {
    final request = ObdRequest(
      requestId: mapping.signalId,
      service: '01',
      pid: mapping.pid.substring(2),
    );
    final response = await engine.execute(request);
    if (!_running || !_current(generation)) return;
    final value = response.quality == ResponseQuality.good
        ? mapping.decode(response.payload)
        : null;
    _emitResult(
      signalId: mapping.signalId,
      unit: mapping.unit,
      responseQuality: response.quality,
      value: value,
      timestamp: DateTime.now(),
      rawText: response.rawText,
    );
  }

  Future<void> _pollVoltage(ObdProtocolEngine engine, int generation) async {
    final request = ObdRequest(
      requestId: _voltageSignalId,
      service: 'AT',
      rawBytes: 'ATRV'.codeUnits,
    );
    final response = await engine.execute(request);
    if (!_running || !_current(generation)) return;
    final value = response.quality == ResponseQuality.good
        ? ObdPidCatalog.parseBatteryVoltage(response.rawText)
        : null;
    _emitResult(
      signalId: _voltageSignalId,
      unit: 'V',
      responseQuality: response.quality,
      value: value,
      timestamp: DateTime.now(),
      rawText: response.rawText,
    );
  }

  void _emitResult({
    required String signalId,
    required String unit,
    required ResponseQuality responseQuality,
    required double? value,
    required DateTime timestamp,
    required String rawText,
  }) {
    final quality = switch (responseQuality) {
      ResponseQuality.good when value != null => SignalQuality.good,
      ResponseQuality.good => SignalQuality.decodeError,
      ResponseQuality.timeout => SignalQuality.timeout,
      ResponseQuality.unsupported => SignalQuality.unsupported,
      ResponseQuality.malformed ||
      ResponseQuality.negative => SignalQuality.decodeError,
    };
    _emit(
      signalId: signalId,
      unit: unit,
      value: quality == SignalQuality.good ? value : _lastGood[signalId]?.value,
      quality: quality,
      timestamp: timestamp,
      rawResponse: rawText.isEmpty ? null : rawText,
    );
  }

  void _emitStaleMarks(DateTime now) {
    final ttl = staleAfter;
    if (ttl == null) return;
    for (final entry in _lastGood.entries) {
      if (now.difference(entry.value.timestamp) > ttl) {
        _emit(
          signalId: entry.key,
          unit: entry.value.unit,
          value: entry.value.value,
          quality: SignalQuality.stale,
          timestamp: now,
        );
      }
    }
  }

  void _emit({
    required String signalId,
    required String unit,
    required double? value,
    required SignalQuality quality,
    required DateTime timestamp,
    String? rawResponse,
  }) {
    if (_disposed || _controller.isClosed) return;
    final sample = TelemetrySample(
      signalId: signalId,
      value: value,
      unit: unit,
      timestamp: timestamp,
      source: source,
      quality: quality,
      rawResponse: rawResponse,
      sequence: _sequence++,
    );
    _controller.add(sample);
    if (quality == SignalQuality.good && value != null) {
      _lastGood[signalId] = sample;
    }
  }
}
