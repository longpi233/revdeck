import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Deterministic telemetry preview scenarios selectable inside the visual
/// dashboard editor so users can inspect normal, sport, warning, critical,
/// stale, and missing states without connecting a vehicle.
enum EditorPreviewScenario {
  live,
  normal,
  sport,
  warning,
  critical,
  stale,
  noData,
}

class EditorPreviewTelemetry {
  const EditorPreviewTelemetry({
    required this.snapshot,
    required this.histories,
  });

  final TelemetrySnapshot snapshot;
  final Map<String, List<double>> histories;

  List<double> historyFor(String signalId) =>
      histories[signalId] ?? const <double>[];

  static EditorPreviewTelemetry? forScenario(EditorPreviewScenario scenario) {
    if (scenario == EditorPreviewScenario.live) return null;
    if (scenario == EditorPreviewScenario.noData) {
      return const EditorPreviewTelemetry(
        snapshot: TelemetrySnapshot(<String, TelemetrySample>{}),
        histories: <String, List<double>>{},
      );
    }

    final timestamp = DateTime(2026, 11, 19, 12, 0);
    final quality = scenario == EditorPreviewScenario.stale
        ? SignalQuality.stale
        : SignalQuality.good;

    final values = switch (scenario) {
      EditorPreviewScenario.normal ||
      EditorPreviewScenario.stale => const <String, double>{
        'engine_rpm': 2150,
        'vehicle_speed': 68,
        'coolant_temperature': 89,
        'engine_load': 34,
        'intake_air_temperature': 32,
        'battery_voltage': 14.2,
      },
      EditorPreviewScenario.sport => const <String, double>{
        'engine_rpm': 5200,
        'vehicle_speed': 132,
        'coolant_temperature': 97,
        'engine_load': 78,
        'intake_air_temperature': 44,
        'battery_voltage': 14.3,
      },
      EditorPreviewScenario.warning => const <String, double>{
        'engine_rpm': 5950,
        'vehicle_speed': 145,
        'coolant_temperature': 108,
        'engine_load': 88,
        'intake_air_temperature': 64,
        'battery_voltage': 15.1,
      },
      EditorPreviewScenario.critical => const <String, double>{
        'engine_rpm': 7150,
        'vehicle_speed': 186,
        'coolant_temperature': 119,
        'engine_load': 97,
        'intake_air_temperature': 78,
        'battery_voltage': 15.7,
      },
      EditorPreviewScenario.live ||
      EditorPreviewScenario.noData => const <String, double>{},
    };

    final samples = <String, TelemetrySample>{};
    final histories = <String, List<double>>{};
    var seq = 0;
    for (final signal in SignalCatalog.all) {
      final value = values[signal.id];
      if (value == null) continue;
      samples[signal.id] = TelemetrySample(
        signalId: signal.id,
        value: value,
        unit: signal.unit,
        timestamp: timestamp,
        source: SignalSource.simulator,
        quality: quality,
        sequence: seq++,
      );
      final span = (signal.defaultMax - signal.defaultMin) * 0.12;
      histories[signal.id] = List<double>.generate(16, (index) {
        final t = index / 15.0;
        final wave = (t - 0.5) * span;
        return (value - span * 0.35 + wave)
            .clamp(signal.defaultMin, signal.defaultMax)
            .toDouble();
      });
    }

    return EditorPreviewTelemetry(
      snapshot: TelemetrySnapshot(samples),
      histories: histories,
    );
  }
}
