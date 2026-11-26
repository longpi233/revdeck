import 'dart:async';
import 'dart:math';

import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Deterministic development source used before real OBD transports exist.
class SimulatorTelemetrySource implements TelemetrySource {
  SimulatorTelemetrySource({Random? random}) : _random = random ?? Random(42);

  final Random _random;
  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  Timer? _timer;
  DateTime? _startedAt;
  int _sequence = 0;
  bool _disposed = false;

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
    final elapsed = DateTime.now().difference(_startedAt ?? DateTime.now());
    final seconds = elapsed.inMilliseconds / 1000;
    final noise = (_random.nextDouble() - 0.5);
    final rpm = 900 + 1200 * (0.5 + 0.5 * sin(seconds / 2.8)) + noise * 80;
    final speed = 42 + 18 * sin(seconds / 5.5) + noise * 2;
    final coolant = 88 + 3.5 * sin(seconds / 12);
    final load = 24 + 18 * (0.5 + 0.5 * sin(seconds / 3.7));
    final intake = 34 + 2 * sin(seconds / 10);
    final voltage = 14.1 + 0.15 * sin(seconds / 8);
    final now = DateTime.now();

    _emitSample('engine_rpm', rpm, 'rpm', now);
    _emitSample('vehicle_speed', max(0, speed), 'km/h', now);
    _emitSample('coolant_temperature', coolant, '°C', now);
    _emitSample('engine_load', load, '%', now);
    _emitSample('intake_air_temperature', intake, '°C', now);
    _emitSample('battery_voltage', voltage, 'V', now);
  }

  void _emitSample(String id, double value, String unit, DateTime timestamp) {
    if (!_controller.isClosed) {
      _controller.add(
        TelemetrySample(
          signalId: id,
          value: value,
          unit: unit,
          timestamp: timestamp,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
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
