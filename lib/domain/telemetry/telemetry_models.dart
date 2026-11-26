import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'telemetry_models.freezed.dart';
part 'telemetry_models.g.dart';

@JsonEnum(alwaysCreate: true)
enum SignalQuality {
  good,
  stale,
  unsupported,
  timeout,
  decodeError,
  outOfRange,
  estimated,
}

@JsonEnum(alwaysCreate: true)
enum SignalSource { obd, gps, phone, simulator }

@freezed
class TelemetrySample with _$TelemetrySample {
  const factory TelemetrySample({
    required String signalId,
    required double? value,
    required String unit,
    required DateTime timestamp,
    required SignalSource source,
    required SignalQuality quality,
    String? rawResponse,
    required int sequence,
  }) = _TelemetrySample;

  const TelemetrySample._();

  factory TelemetrySample.fromJson(Map<String, dynamic> json) =>
      _$TelemetrySampleFromJson(json);

  bool get isUsable => value != null && quality == SignalQuality.good;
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
    this.semanticType = 'numeric',
    this.defaultMin = 0,
    this.defaultMax = 100,
    this.defaultPrecision = 0,
    this.warningThreshold,
    this.criticalThreshold,
    this.staleAfter = const Duration(seconds: 4),
  });

  final String id;
  final String labelKey;
  final String unit;
  final String updateGroup;
  final String semanticType;
  final double defaultMin;
  final double defaultMax;
  final int defaultPrecision;
  final double? warningThreshold;
  final double? criticalThreshold;
  final Duration staleAfter;
}

abstract final class SignalCatalog {
  static const engineRpm = SignalDefinition(
    id: 'engine_rpm',
    labelKey: 'engineRpm',
    unit: 'rpm',
    updateGroup: 'fast',
    semanticType: 'engine_speed',
    defaultMin: 0,
    defaultMax: 8000,
    defaultPrecision: 0,
    warningThreshold: 5500,
    criticalThreshold: 6500,
    staleAfter: Duration(seconds: 3),
  );
  static const vehicleSpeed = SignalDefinition(
    id: 'vehicle_speed',
    labelKey: 'vehicleSpeed',
    unit: 'km/h',
    updateGroup: 'fast',
    semanticType: 'speed',
    defaultMin: 0,
    defaultMax: 240,
    defaultPrecision: 0,
    warningThreshold: 120,
    criticalThreshold: 160,
    staleAfter: Duration(seconds: 3),
  );
  static const coolantTemperature = SignalDefinition(
    id: 'coolant_temperature',
    labelKey: 'coolantTemperature',
    unit: '°C',
    updateGroup: 'fast',
    semanticType: 'temperature',
    defaultMin: -40,
    defaultMax: 130,
    defaultPrecision: 0,
    warningThreshold: 105,
    criticalThreshold: 115,
    staleAfter: Duration(seconds: 5),
  );
  static const engineLoad = SignalDefinition(
    id: 'engine_load',
    labelKey: 'engineLoad',
    unit: '%',
    updateGroup: 'normal',
    semanticType: 'percentage',
    defaultMin: 0,
    defaultMax: 100,
    defaultPrecision: 0,
    warningThreshold: 85,
    criticalThreshold: 95,
    staleAfter: Duration(seconds: 5),
  );
  static const intakeAirTemperature = SignalDefinition(
    id: 'intake_air_temperature',
    labelKey: 'intakeAirTemperature',
    unit: '°C',
    updateGroup: 'normal',
    semanticType: 'temperature',
    defaultMin: -40,
    defaultMax: 100,
    defaultPrecision: 0,
    warningThreshold: 60,
    criticalThreshold: 75,
    staleAfter: Duration(seconds: 6),
  );
  static const batteryVoltage = SignalDefinition(
    id: 'battery_voltage',
    labelKey: 'batteryVoltage',
    unit: 'V',
    updateGroup: 'normal',
    semanticType: 'voltage',
    defaultMin: 9,
    defaultMax: 16,
    defaultPrecision: 1,
    warningThreshold: 15.0,
    criticalThreshold: 15.5,
    staleAfter: Duration(seconds: 6),
  );

  static const all = <SignalDefinition>[
    engineRpm,
    vehicleSpeed,
    coolantTemperature,
    engineLoad,
    intakeAirTemperature,
    batteryVoltage,
  ];

  static final Map<String, SignalDefinition> _byId = <String, SignalDefinition>{
    for (final signal in all) signal.id: signal,
  };

  static List<String> get ids => all.map((s) => s.id).toList(growable: false);

  static SignalDefinition? byId(String signalId) => _byId[signalId];
}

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

  /// Releases streams, engines and transports. Called by the provider graph
  /// when the source is replaced or the app shuts down.
  Future<void> dispose();
}

/// Optional lifecycle for cancellable hardware sessions. Samples stay data-only.
abstract interface class TelemetryLifecycleSource implements TelemetrySource {
  Stream<TransportEvent> get events;
}

/// Providers with an opening socket expose cancellation before an engine exists.
/// Instances belong to one source so old cleanup cannot cancel a new source.
abstract interface class CancellableTransportProvider
    implements TransportProvider {
  Future<void> cancelPendingConnect();
}
