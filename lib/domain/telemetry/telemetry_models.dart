import 'dart:typed_data';

/// Data quality attached to every normalized telemetry sample.
enum SignalQuality {
  good,
  stale,
  unsupported,
  timeout,
  decodeError,
  outOfRange,
  estimated,
}

enum SignalSource { obd, gps, phone, simulator }

class TelemetrySample {
  const TelemetrySample({
    required this.signalId,
    required this.value,
    required this.unit,
    required this.timestamp,
    required this.source,
    required this.quality,
    this.rawResponse,
    required this.sequence,
  });

  final String signalId;
  final double? value;
  final String unit;
  final DateTime timestamp;
  final SignalSource source;
  final SignalQuality quality;
  final String? rawResponse;
  final int sequence;

  bool get isUsable => value != null && quality == SignalQuality.good;

  TelemetrySample copyWith({
    double? value,
    SignalQuality? quality,
    DateTime? timestamp,
  }) {
    return TelemetrySample(
      signalId: signalId,
      value: value ?? this.value,
      unit: unit,
      timestamp: timestamp ?? this.timestamp,
      source: source,
      quality: quality ?? this.quality,
      rawResponse: rawResponse,
      sequence: sequence,
    );
  }
}

class TelemetrySnapshot {
  const TelemetrySnapshot(this.samples);

  final Map<String, TelemetrySample> samples;

  TelemetrySample? operator [](String signalId) => samples[signalId];
}

class SignalDefinition {
  const SignalDefinition({
    required this.id,
    required this.labelKey,
    required this.unit,
    required this.updateGroup,
  });

  final String id;
  final String labelKey;
  final String unit;
  final String updateGroup;
}

/// Initial catalog. The request/decoder details will be supplied by profiles.
abstract final class SignalCatalog {
  static const engineRpm = SignalDefinition(
    id: 'engine_rpm',
    labelKey: 'engineRpm',
    unit: 'rpm',
    updateGroup: 'fast',
  );
  static const vehicleSpeed = SignalDefinition(
    id: 'vehicle_speed',
    labelKey: 'vehicleSpeed',
    unit: 'km/h',
    updateGroup: 'fast',
  );
  static const coolantTemperature = SignalDefinition(
    id: 'coolant_temperature',
    labelKey: 'coolantTemperature',
    unit: '°C',
    updateGroup: 'fast',
  );
  static const engineLoad = SignalDefinition(
    id: 'engine_load',
    labelKey: 'engineLoad',
    unit: '%',
    updateGroup: 'normal',
  );
  static const intakeAirTemperature = SignalDefinition(
    id: 'intake_air_temperature',
    labelKey: 'intakeAirTemperature',
    unit: '°C',
    updateGroup: 'normal',
  );
  static const batteryVoltage = SignalDefinition(
    id: 'battery_voltage',
    labelKey: 'batteryVoltage',
    unit: 'V',
    updateGroup: 'normal',
  );

  static const all = <SignalDefinition>[
    engineRpm,
    vehicleSpeed,
    coolantTemperature,
    engineLoad,
    intakeAirTemperature,
    batteryVoltage,
  ];
}

/// Transport is intentionally byte-oriented so the real adapters and simulator
/// can share the same protocol layer.
enum TransportType { bluetoothSpp, wifiTcp, usbSerial, bleGatt, simulator }

enum ConnectionStatus {
  disconnected,
  discovering,
  connecting,
  handshaking,
  ready,
  degraded,
  reconnecting,
  failed,
}

class TransportDevice {
  const TransportDevice({
    required this.id,
    required this.name,
    required this.type,
    this.address,
  });

  final String id;
  final String name;
  final TransportType type;
  final String? address;
}

class TransportEvent {
  const TransportEvent({
    required this.status,
    required this.message,
    required this.timestamp,
  });

  final ConnectionStatus status;
  final String message;
  final DateTime timestamp;
}

abstract interface class TransportConnection {
  Stream<Uint8List> get bytes;
  Future<void> write(Uint8List data);
  Future<void> close();
}

abstract interface class TransportProvider {
  TransportType get type;
  Stream<TransportEvent> get events;
  Future<List<TransportDevice>> discover();
  Future<TransportConnection> connect(TransportDevice device);
}

abstract interface class TelemetrySource {
  Stream<TelemetrySample> get samples;
  Future<void> start();
  Future<void> stop();
}
