import 'dart:async';
import 'dart:math';

import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Configurable development scenarios for the read-only telemetry simulator.
enum SimulatorScenario { cruising, spirited, overheating, degraded }

/// Deterministic development source used before real OBD transports exist.
class SimulatorTelemetrySource implements TelemetrySource {
  SimulatorTelemetrySource({
    Random? random,
    SimulatorScenario initialScenario = SimulatorScenario.cruising,
  }) : _random = random ?? Random(42),
       scenario = initialScenario;

  final Random _random;
  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  Timer? _timer;
  DateTime? _startedAt;
  int _sequence = 0;
  int _tickCount = 0;
  bool _disposed = false;
  SimulatorScenario scenario;

  @override
  Stream<TelemetrySample> get samples => _controller.stream;

  @override
  Future<void> start() async {
    if (_disposed || _timer != null) return;
    _startedAt = DateTime.now();
    _emit();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _emit());
  }

  void _emit() {
    _tickCount++;
    final elapsed = DateTime.now().difference(_startedAt ?? DateTime.now());
    final seconds = elapsed.inMilliseconds / 1000;
    final noise = (_random.nextDouble() - 0.5);
    final now = DateTime.now();

    final (
      rpm,
      speed,
      coolant,
      load,
      intake,
      voltage,
      quality,
    ) = switch (scenario) {
      SimulatorScenario.cruising => (
        900 + 1200 * (0.5 + 0.5 * sin(seconds / 2.8)) + noise * 80,
        42 + 18 * sin(seconds / 5.5) + noise * 2,
        88 + 3.5 * sin(seconds / 12),
        24 + 18 * (0.5 + 0.5 * sin(seconds / 3.7)),
        34 + 2 * sin(seconds / 10),
        14.1 + 0.15 * sin(seconds / 8),
        SignalQuality.good,
      ),
      SimulatorScenario.spirited => (
        3600 + 3400 * (0.5 + 0.5 * sin(seconds / 1.6)) + noise * 120,
        96 + 52 * (0.5 + 0.5 * sin(seconds / 3.4)) + noise * 3,
        97 + 4.5 * sin(seconds / 8),
        62 + 34 * (0.5 + 0.5 * sin(seconds / 2.1)),
        46 + 4 * sin(seconds / 7),
        14.3 + 0.12 * sin(seconds / 6),
        SignalQuality.good,
      ),
      SimulatorScenario.overheating => (
        2800 + 1800 * (0.5 + 0.5 * sin(seconds / 2.5)) + noise * 70,
        74 + 16 * sin(seconds / 4.5),
        112 + 8 * (0.5 + 0.5 * sin(seconds / 5)),
        76 + 18 * (0.5 + 0.5 * sin(seconds / 3.1)),
        66 + 8 * (0.5 + 0.5 * sin(seconds / 6)),
        15.1 + 0.4 * (0.5 + 0.5 * sin(seconds / 5)),
        SignalQuality.good,
      ),
      SimulatorScenario.degraded => (
        1800 + 400 * sin(seconds / 3),
        52 + 8 * sin(seconds / 5),
        90 + 2 * sin(seconds / 9),
        32 + 10 * sin(seconds / 4),
        36 + 2 * sin(seconds / 10),
        13.6 + 0.2 * sin(seconds / 8),
        _tickCount % 3 == 0 ? SignalQuality.stale : SignalQuality.estimated,
      ),
    };

    _emitSample('engine_rpm', rpm, 'rpm', now, quality);
    _emitSample('vehicle_speed', max(0, speed), 'km/h', now, quality);
    _emitSample('coolant_temperature', coolant, '°C', now, quality);
    _emitSample('engine_load', load.clamp(0, 100), '%', now, quality);
    _emitSample('intake_air_temperature', intake, '°C', now, quality);
    _emitSample('battery_voltage', voltage, 'V', now, quality);
  }

  void _emitSample(
    String id,
    double value,
    String unit,
    DateTime timestamp,
    SignalQuality quality,
  ) {
    if (!_controller.isClosed) {
      _controller.add(
        TelemetrySample(
          signalId: id,
          value: value,
          unit: unit,
          timestamp: timestamp,
          source: SignalSource.simulator,
          quality: quality,
          sequence: _sequence++,
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _startedAt = null;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _controller.close();
  }
}
