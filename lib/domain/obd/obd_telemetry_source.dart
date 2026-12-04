import 'dart:async';

import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_dtc_decoder.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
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

typedef _PollingSignal = ({
  PidMapping mapping,
  ProfileUpdateGroup group,
  VehicleProfileSignal? override,
});

abstract interface class DtcClearableTelemetrySource
    implements DtcReadableTelemetrySource {
  Future<void> clearDtcs({
    required bool userConfirmed,
    required void Function(double? vehicleSpeedKmh) beforeSend,
  });
}

const maxDtcClearSpeedKmh = 1.0;

enum DtcClearSpeedFailure { moving, unavailable }

/// Turns an [ObdProtocolEngine] into a [TelemetrySource]: schedules Mode 01
/// requests, decodes responses through [ObdPidCatalog] and emits samples with
/// explicit quality so widgets can render stale/unsupported states.
class ObdTelemetrySource
    implements TelemetryLifecycleSource, DtcClearableTelemetrySource {
  ObdTelemetrySource({
    ObdProtocolEngine? engine,
    Future<ObdProtocolEngine> Function()? engineFactory,
    this.cancelOpening,
    this.source = SignalSource.obd,
    this.probeTimeout = const Duration(seconds: 20),
    this.polling = const ObdPollingProfile(),
    this.staleAfter,
    VehicleProfile? vehicleProfile,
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
    _configureSignals(vehicleProfile);
  }

  static const String _voltageSignalId = 'battery_voltage';
  static const String _speedPid = '010D';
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
  Future<List<DtcRecord>>? _readingDtcs;
  Future<void>? _clearingDtcs;
  final _events = StreamController<TransportEvent>.broadcast(sync: true);
  bool _publishingStatus = false;
  @override
  Stream<TransportEvent> get events => _events.stream;
  Set<String> _supported = {};

  ElmAdapterInfo? get adapterInfo {
    final engine = _engine;
    return _running && engine is Elm327ProtocolEngine
        ? engine.adapterInfo
        : null;
  }

  void _status(ConnectionStatus status, [String message = '']) {
    if (_disposed) return;
    _publishingStatus = true;
    try {
      _events.add(
        TransportEvent(
          status: status,
          message: message,
          timestamp: DateTime.now(),
        ),
      );
    } finally {
      _publishingStatus = false;
    }
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  final ObdPollingProfile polling;

  /// A good value older than this is re-emitted as [SignalQuality.stale].
  final Duration? staleAfter;

  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  static final _standardSignals = {
    for (final mapping in ObdPidCatalog.mode01)
      mapping.signalId: (
        mapping: mapping,
        group: switch (mapping.signalId) {
          'engine_rpm' ||
          'vehicle_speed' ||
          'coolant_temperature' => ProfileUpdateGroup.fast,
          'engine_load' ||
          'intake_air_temperature' => ProfileUpdateGroup.normal,
          _ => ProfileUpdateGroup.slow,
        },
        override: null as VehicleProfileSignal?,
      ),
  };
  late Map<String, _PollingSignal> _signals;
  VehicleProfile? _vehicleProfile;
  int _profileRevision = 0;
  final Map<String, TelemetrySample> _lastGood = <String, TelemetrySample>{};
  Timer? _timer;
  DateTime _lastNormal = _epoch;
  DateTime _lastSlow = _epoch;
  bool _running = false;
  Future<void>? _pollingTick;
  int _sequence = 0;
  bool _disposed = false;

  @override
  Stream<TelemetrySample> get samples => _controller.stream;

  bool? supportsProfilePid(String pid) =>
      _running ? _supported.contains(pid) : null;

  /// Switch the polling definitions in place, keeping the active ELM session.
  void updateVehicleProfile(VehicleProfile? profile) {
    if (_disposed || profile?.rawJson == _vehicleProfile?.rawJson) return;
    final prior = _signals;
    final changed = <String>{};
    for (final signal in _vehicleProfile?.signals ?? <VehicleProfileSignal>[]) {
      if (signal.id != 'vehicle_speed') changed.add(signal.id);
    }
    for (final signal in profile?.signals ?? <VehicleProfileSignal>[]) {
      if (signal.id != 'vehicle_speed') changed.add(signal.id);
    }
    _configureSignals(profile);
    _profileRevision++;
    _lastNormal = _epoch;
    _lastSlow = _epoch;
    if (!_running) return;
    for (final id in changed) {
      final mapping = _signals[id]?.mapping ?? prior[id]?.mapping;
      if (mapping == null) continue;
      _lastGood.remove(id);
      _emit(
        signalId: id,
        unit: mapping.unit,
        value: null,
        quality: !_supported.contains(mapping.pid)
            ? SignalQuality.unsupported
            : SignalQuality.stale,
        timestamp: DateTime.now(),
      );
    }
    _tick();
  }

  void _configureSignals(VehicleProfile? profile) {
    _vehicleProfile = profile;
    _signals = Map.of(_standardSignals);
    for (final signal in profile?.signals ?? <VehicleProfileSignal>[]) {
      if (!isMode01SignalPid(signal.pid) ||
          signal.id == _voltageSignalId ||
          signal.id == 'vehicle_speed') {
        continue;
      }
      _signals[signal.id] = (
        mapping: PidMapping(
          pid: signal.pid,
          signalId: signal.id,
          unit: signal.unit,
          decode: signal.decodeNumber ?? ((_) => null),
        ),
        group: signal.updateGroup,
        override: signal,
      );
    }
  }

  @override
  Future<void> start() {
    if (_disposed) return Future.error(StateError('Telemetry source disposed'));
    if (_running) return Future.value();
    if (_starting != null) return _starting!;
    final generation = ++_generation;
    _pollingTick = null;
    _readingDtcs = null;
    _clearingDtcs = null;
    // Publish the future before emitting synchronous lifecycle events.
    final started = Completer<void>();
    _starting = started.future;
    // A listener can reconnect in response to a failure. Start the new
    // attempt after the synchronous stream has finished sending that event.
    Future<void> open() async {
      if (_current(generation)) await _start(generation);
    }

    final opening = _publishingStatus ? Future<void>.microtask(open) : open();
    started.complete(
      opening.whenComplete(() {
        if (_current(generation)) _starting = null;
      }),
    );
    return started.future;
  }

  Future<void> _start(int generation) async {
    ObdProtocolEngine? engine;
    try {
      _status(ConnectionStatus.connecting);
      if (!_current(generation)) return;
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
      final supported = await _probeSupportedPids(engine, generation);
      if (!_current(generation)) return;
      if (engine is Elm327ProtocolEngine && !engine.isInitialized) {
        throw const ElmConnectionClosedException();
      }
      _supported = supported;
      _lastGood.clear();
      _running = true;
      _lastNormal = _epoch;
      _lastSlow = _epoch;
      if (engine is ObdProtocolTermination) {
        final terminable = engine as ObdProtocolTermination;
        final activeEngine = engine;
        unawaited(
          terminable.terminated.then((error) {
            if (_running &&
                _current(generation) &&
                identical(_engine, activeEngine)) {
              unawaited(
                _handleTransportFailure(activeEngine, generation, error),
              );
            }
          }),
        );
      }
      for (final signal in _signals.values) {
        final mapping = signal.mapping;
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
      _timer = Timer.periodic(polling.tick, (_) => _tick());
      _status(ConnectionStatus.ready);
      if (_current(generation)) _tick();
    } on Object catch (error) {
      await engine?.close();
      if (!_current(generation)) return;
      _engine = null;
      _status(ConnectionStatus.failed, error.toString());
      rethrow;
    }
  }

  Future<Set<String>> _probeSupportedPids(
    ObdProtocolEngine engine,
    int generation,
  ) async {
    final supported = <String>{};
    for (var base = 0; base <= 0xE0; base += 0x20) {
      final pid = base.toRadixString(16).padLeft(2, '0').toUpperCase();
      final probe = await engine.execute(
        ObdRequest(
          requestId: base == 0 ? 'supported_pids' : 'supported_pids_$pid',
          service: '01',
          pid: pid,
          timeout: base == 0 ? probeTimeout : const Duration(seconds: 2),
        ),
      );
      if (!_current(generation)) break;
      var mask = 0;
      var valid = false;
      if (probe.quality == ResponseQuality.good) {
        for (final frame in probe.payloadFrames ?? [probe.payload]) {
          if (frame.length != 4) continue;
          valid = true;
          mask |= frame.take(4).fold(0, (value, byte) => (value << 8) | byte);
        }
      }
      if (!valid) {
        if (base != 0) break;
        throw StateError(
          'Vehicle did not answer the supported-PID probe (${probe.quality.name})',
        );
      }
      for (var offset = 1; offset < 32; offset++) {
        if ((mask & (1 << (32 - offset))) != 0) {
          final supportedPid = (base + offset)
              .toRadixString(16)
              .padLeft(2, '0');
          supported.add('01${supportedPid.toUpperCase()}');
        }
      }
      if ((mask & 1) == 0) break;
    }
    return supported;
  }

  @override
  Future<List<DtcRecord>> readDtcs() {
    final engine = _engine;
    if (!_running || engine == null) {
      return Future.error(StateError('OBD source is disconnected'));
    }
    final generation = _generation;
    final clearing = _clearingDtcs;
    if (clearing != null) {
      return clearing
          .then<void>((_) {}, onError: (Object _, StackTrace _) {})
          .then((_) {
            _requireActiveSession(generation);
            return readDtcs();
          });
    }
    return _beginDtcRead(engine, generation, _pollingTick);
  }

  Future<List<DtcRecord>> _beginDtcRead(
    ObdProtocolEngine engine,
    int generation,
    Future<void>? poll,
  ) {
    return _readingDtcs ??= _readDtcs(engine, generation, poll).whenComplete(
      () {
        if (_current(generation)) _readingDtcs = null;
      },
    );
  }

  @override
  Future<void> clearDtcs({
    required bool userConfirmed,
    required void Function(double? vehicleSpeedKmh) beforeSend,
  }) {
    if (!userConfirmed) {
      return Future.error(ArgumentError('DTC clear requires confirmation'));
    }
    final engine = _engine;
    if (!_running || engine == null) {
      return Future.error(StateError('OBD source is disconnected'));
    }
    if (engine is! ObdDtcClearEngine) {
      return Future.error(UnsupportedError('Engine cannot clear DTCs'));
    }
    if (_clearingDtcs != null) {
      return Future.error(StateError('DTC clear is already in progress'));
    }
    final generation = _generation;
    final poll = _pollingTick;
    final priorRead = _readingDtcs;
    return _clearingDtcs =
        _clearDtcs(
          engine,
          engine as ObdDtcClearEngine,
          generation,
          poll,
          priorRead,
          beforeSend,
        ).whenComplete(() {
          if (_current(generation)) _clearingDtcs = null;
        });
  }

  Future<void> _clearDtcs(
    ObdProtocolEngine engine,
    ObdDtcClearEngine clearEngine,
    int generation,
    Future<void>? poll,
    Future<List<DtcRecord>>? priorRead,
    void Function(double? vehicleSpeedKmh) beforeSend,
  ) async {
    await poll;
    await priorRead?.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    _requireActiveSession(generation);
    double? speed;
    if (_supported.contains(_speedPid)) {
      final response = await engine.execute(
        const ObdRequest(requestId: 'vehicle_speed', service: '01', pid: '0D'),
      );
      speed = _standardVehicleSpeed(response);
    }
    final speedAge = Stopwatch()..start();
    final response = await clearEngine.clearDiagnosticCodes(
      beforeSend: () {
        _requireActiveSession(generation);
        beforeSend(speed);
        if (speed != null && speed > maxDtcClearSpeedKmh) {
          throw DtcClearSpeedFailure.moving;
        }
        if (source == SignalSource.obd &&
            (speed == null || speedAge.elapsed > const Duration(seconds: 2))) {
          throw DtcClearSpeedFailure.unavailable;
        }
      },
    );
    if (response.quality != ResponseQuality.good) {
      throw StateError('DTC clear: ${response.quality.name}');
    }
  }

  static double? _standardVehicleSpeed(ObdResponse response) {
    if (response.quality != ResponseQuality.good) return null;
    final payloads = response.payloadFrames ?? [response.payload];
    double? highest;
    for (final payload in payloads) {
      if (payload.length != 1) return null;
      if (highest == null || payload[0] > highest) {
        highest = payload[0].toDouble();
      }
    }
    return highest;
  }

  void _requireActiveSession(int generation) {
    if (!_running || !_current(generation)) {
      throw const ElmConnectionClosedException();
    }
  }

  Future<List<DtcRecord>> _readDtcs(
    ObdProtocolEngine engine,
    int generation,
    Future<void>? poll,
  ) async {
    // Mark the diagnostic operation active before the next polling request.
    // An engine implementation need not serialize concurrent callers.
    await poll;
    _requireActiveSession(generation);
    final results = <DtcRecord>[];
    final readAt = DateTime.now();
    final can = adapterInfo?.usesCan;
    var answered = false;
    for (final mode in ObdDtcMode.values) {
      final response = await engine.execute(
        ObdRequest(
          requestId: 'dtc_${mode.name}',
          service: mode.command,
          userInitiated: true,
        ),
      );
      _requireActiveSession(generation);
      if (response.quality == ResponseQuality.unsupported) continue;
      if (response.quality != ResponseQuality.good) {
        throw StateError('DTC mode ${mode.command}: ${response.quality.name}');
      }
      answered = true;
      results.addAll(
        ObdDtcDecoder.decode(mode, response.rawText, readAt: readAt, can: can),
      );
    }
    if (!answered) throw UnsupportedError('No read-only DTC modes supported');
    return List.unmodifiable(results);
  }

  @override
  Future<void> stop() async {
    final generation = ++_generation;
    final wasOpening = _starting != null && _engine == null;
    _starting = null;
    _running = false;
    _readingDtcs = null;
    _clearingDtcs = null;
    _pollingTick = null;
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
        rawResponse: sample.rawResponse,
      );
    }
  }

  void _tick() {
    if (!_running ||
        _pollingTick != null ||
        _disposed ||
        _readingDtcs != null ||
        _clearingDtcs != null) {
      return;
    }
    final generation = _generation;
    final engine = _engine!;
    _pollingTick = _runTick(engine, generation).whenComplete(() {
      if (_current(generation)) _pollingTick = null;
    });
    unawaited(_pollingTick);
  }

  Future<void> _runTick(ObdProtocolEngine engine, int generation) async {
    try {
      final now = DateTime.now();
      final revision = _profileRevision;
      final due = <String, List<_PollingSignal>>{};
      final normal = !now.isBefore(_lastNormal.add(polling.normalEvery));
      final slow = !now.isBefore(_lastSlow.add(polling.slowEvery));
      for (final group in [
        ProfileUpdateGroup.fast,
        if (normal) ProfileUpdateGroup.normal,
        if (slow) ProfileUpdateGroup.slow,
      ]) {
        for (final signal in _signals.values) {
          final pid = signal.mapping.pid;
          if (!_supported.contains(pid)) continue;
          if (signal.group == group) {
            (due[pid] ??= []).add(signal);
          }
        }
      }
      for (final entry in due.entries) {
        if (!_running ||
            !_current(generation) ||
            revision != _profileRevision ||
            _readingDtcs != null ||
            _clearingDtcs != null) {
          return;
        }
        await _pollPid(entry.key, entry.value, engine, generation, revision);
      }
      if (!_running ||
          !_current(generation) ||
          revision != _profileRevision ||
          _readingDtcs != null ||
          _clearingDtcs != null) {
        return;
      }
      if (slow) {
        _lastSlow = now;
        await _pollVoltage(engine, generation);
      }
      if (!_running || !_current(generation) || revision != _profileRevision) {
        return;
      }
      if (normal) {
        _lastNormal = now;
      }
      _emitStaleMarks(DateTime.now());
    } on Object catch (error) {
      await _handleTransportFailure(engine, generation, error);
    }
  }

  Future<void> _handleTransportFailure(
    ObdProtocolEngine engine,
    int generation,
    Object error,
  ) async {
    if (!_running || !_current(generation)) return;
    _running = false;
    _timer?.cancel();
    _timer = null;
    _invalidateReadings();
    _status(ConnectionStatus.failed, error.toString());
    await engine.close();
  }

  Future<void> _pollPid(
    String pid,
    List<_PollingSignal> signals,
    ObdProtocolEngine engine,
    int generation,
    int revision,
  ) async {
    final request = ObdRequest(
      requestId: signals.first.mapping.signalId,
      service: '01',
      pid: pid.substring(2),
    );
    final response = await engine.execute(request);
    if (!_running || !_current(generation)) return;
    final payloads = response.quality == ResponseQuality.good
        ? response.payloadFrames ?? [response.payload]
        : const [];
    if (revision != _profileRevision) return;
    for (final signal in signals) {
      final mapping = signal.mapping;
      final override = signal.override;
      double? value = mapping.signalId == 'vehicle_speed'
          ? _standardVehicleSpeed(response)
          : null;
      String? text;
      var outOfRange = false;
      for (final payload in payloads) {
        if (mapping.signalId == 'vehicle_speed') break;
        final decoded = mapping.decode(payload);
        if (decoded != null && decoded.isFinite) {
          final min = override?.min;
          final max = override?.max;
          if ((min == null || decoded >= min) &&
              (max == null || decoded <= max)) {
            value = decoded;
            break;
          }
          outOfRange = true;
        }
        text = override?.decodeText?.call(payload);
        if (text != null) break;
      }
      _emitResult(
        signalId: mapping.signalId,
        unit: mapping.unit,
        responseQuality: response.quality,
        value: value,
        timestamp: DateTime.now(),
        rawText: text ?? response.rawText,
        decodedText: text != null,
        outOfRange: outOfRange,
      );
    }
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
    bool decodedText = false,
    bool outOfRange = false,
  }) {
    final quality = switch (responseQuality) {
      ResponseQuality.good when value != null || decodedText =>
        SignalQuality.good,
      ResponseQuality.good when outOfRange => SignalQuality.outOfRange,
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
          rawResponse: entry.value.rawResponse,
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
    if (quality == SignalQuality.good &&
        (value != null || rawResponse != null)) {
      _lastGood[signalId] = sample;
    }
  }
}
