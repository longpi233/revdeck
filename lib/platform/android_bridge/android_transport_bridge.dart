import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Typed boundary for Android-owned Bluetooth Classic SPP and USB serial
/// implementations. Feature code should depend on this contract instead of a
/// raw MethodChannel. Wi-Fi TCP remains a Dart transport and can share the
/// same TransportProvider abstraction.
abstract interface class AndroidTransportBridge {
  Future<List<TransportDevice>> discoverDevices(TransportType type);
  Future<void> connect(TransportDevice device);
  Future<void> write(List<int> bytes);
  Future<void> disconnect();
}

class MethodChannelAndroidTransportBridge implements AndroidTransportBridge {
  MethodChannelAndroidTransportBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('obd_dashboard/transport');

  final MethodChannel _channel;

  @override
  Future<List<TransportDevice>> discoverDevices(TransportType type) async {
    final result = await _channel.invokeMethod<List<dynamic>>(
      'discoverDevices',
      <String, Object?>{'type': type.name},
    );
    return (result ?? const <dynamic>[])
        .map((raw) => _deviceFromMap(Map<Object?, Object?>.from(raw as Map)))
        .toList(growable: false);
  }

  @override
  Future<void> connect(TransportDevice device) {
    return _channel.invokeMethod<void>('connect', <String, Object?>{
      'id': device.id,
      'name': device.name,
      'type': device.type.name,
      'address': device.address,
    });
  }

  @override
  Future<void> write(List<int> bytes) {
    return _channel.invokeMethod<void>('write', <String, Object?>{
      'bytes': bytes,
    });
  }

  @override
  Future<void> disconnect() => _channel.invokeMethod<void>('disconnect');

  TransportDevice _deviceFromMap(Map<Object?, Object?> map) {
    final rawType = map['type'] as String? ?? TransportType.bluetoothSpp.name;
    final type = TransportType.values.firstWhere(
      (candidate) => candidate.name == rawType,
      orElse: () => TransportType.bluetoothSpp,
    );
    return TransportDevice(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'Unknown adapter',
      type: type,
      address: map['address'] as String?,
    );
  }
}
