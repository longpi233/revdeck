import 'dart:async';

import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

enum AndroidBridgeEventKind { connected, disconnected, error }

class AndroidBridgeEvent {
  const AndroidBridgeEvent({
    required this.sessionId,
    required this.kind,
    this.message,
  });
  final String sessionId;
  final AndroidBridgeEventKind kind;
  final String? message;
}

class AndroidBridgePacket {
  const AndroidBridgePacket(this.sessionId, this.bytes);
  final String sessionId;
  final Uint8List bytes;
}

abstract interface class AndroidTransportBridge {
  Future<List<TransportDevice>> discoverDevices(TransportType type);
  Future<void> connect(TransportDevice device, String sessionId);
  Future<void> write(Uint8List bytes, String sessionId);
  Future<void> disconnect(String sessionId);
  Stream<AndroidBridgePacket> get incomingBytes;
  Stream<AndroidBridgeEvent> get events;
}

class MethodChannelAndroidTransportBridge implements AndroidTransportBridge {
  MethodChannelAndroidTransportBridge({
    MethodChannel? channel,
    EventChannel? bytesChannel,
    EventChannel? eventsChannel,
  }) : _channel = channel ?? const MethodChannel('obd_dashboard/transport') {
    // Cache the native broadcast streams, rather than allocating controllers
    // whose onCancel could tear down a later subscriber's channel.
    incomingBytes =
        (bytesChannel ?? const EventChannel('obd_dashboard/transport/bytes'))
            .receiveBroadcastStream()
            .map((dynamic data) {
              final map = data as Map;
              return AndroidBridgePacket(
                map['sessionId'] as String,
                map['bytes'] as Uint8List,
              );
            });
    events =
        (eventsChannel ?? const EventChannel('obd_dashboard/transport/events'))
            .receiveBroadcastStream()
            .map((dynamic data) {
              final map = data as Map;
              return AndroidBridgeEvent(
                sessionId: map['sessionId'] as String,
                kind: switch (map['kind']) {
                  'connected' => AndroidBridgeEventKind.connected,
                  'disconnected' => AndroidBridgeEventKind.disconnected,
                  _ => AndroidBridgeEventKind.error,
                },
                message: map['message'] as String?,
              );
            });
  }

  final MethodChannel _channel;
  @override
  late final Stream<AndroidBridgePacket> incomingBytes;
  @override
  late final Stream<AndroidBridgeEvent> events;

  @override
  Future<List<TransportDevice>> discoverDevices(TransportType type) async {
    final result = await _channel.invokeListMethod<dynamic>('discoverDevices', {
      'type': type.name,
    });
    return (result ?? [])
        .map((dynamic raw) {
          final map = raw as Map;
          return TransportDevice(
            id: map['id'] as String,
            name: map['name'] as String,
            type: type,
            address: map['address'] as String?,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> connect(TransportDevice device, String sessionId) =>
      _channel.invokeMethod<void>('connect', {
        'type': device.type.name,
        'address': device.address,
        'sessionId': sessionId,
      });
  @override
  Future<void> write(Uint8List bytes, String sessionId) => _channel
      .invokeMethod<void>('write', {'bytes': bytes, 'sessionId': sessionId});
  @override
  Future<void> disconnect(String sessionId) =>
      _channel.invokeMethod<void>('disconnect', {'sessionId': sessionId});
}

class AndroidBridgeTransportProvider implements CancellableTransportProvider {
  AndroidBridgeTransportProvider(this._bridge, this.type);
  final AndroidTransportBridge _bridge;
  @override
  final TransportType type;
  static int _sequence = 0;
  _BridgeTransportConnection? _opening;
  @override
  Future<void> cancelPendingConnect() async {
    await _opening?.close();
  }

  @override
  Stream<TransportEvent> get events => _bridge.events.map(
    (event) => TransportEvent(
      // A socket being connected is NOT an ELM/ECU-ready session.
      status: event.kind == AndroidBridgeEventKind.connected
          ? ConnectionStatus.handshaking
          : ConnectionStatus.disconnected,
      message: event.message ?? event.kind.name,
      timestamp: DateTime.now(),
    ),
  );

  @override
  Future<List<TransportDevice>> discover() => _bridge.discoverDevices(type);

  @override
  Future<TransportConnection> connect(TransportDevice device) async {
    if (type != TransportType.bluetoothSpp || device.type != type) {
      throw UnsupportedError(
        'Only Bluetooth SPP is implemented by the Android bridge',
      );
    }
    final id = '${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';
    if (_opening != null) throw StateError('A connection is already opening');
    final connection = _BridgeTransportConnection(_bridge, id);
    _opening = connection;
    try {
      // Subscribe before opening, so immediate EOF and bytes are not lost.
      await _bridge.connect(device, id).timeout(const Duration(seconds: 12));
      if (connection.isClosed) {
        throw StateError('Adapter disconnected during opening');
      }
      return connection;
    } on Object {
      await connection.close();
      rethrow;
    } finally {
      if (identical(_opening, connection)) _opening = null;
    }
  }
}

class _BridgeTransportConnection implements TransportConnection {
  _BridgeTransportConnection(this._bridge, this.id) {
    _data.onListen = () {
      _listening = true;
    };
    _bytes = _bridge.incomingBytes.listen((packet) {
      if (packet.sessionId == id && !_closed) {
        if (!_listening && (_earlyBytes += packet.bytes.length) > 16384) {
          _failed(StateError('Adapter early input exceeded budget'));
        } else {
          _data.add(packet.bytes);
        }
      }
    }, onError: _failed);
    _events = _bridge.events.listen((event) {
      if (event.sessionId == id &&
          event.kind != AndroidBridgeEventKind.connected) {
        _failed(StateError(event.message ?? 'Adapter disconnected'));
      }
    }, onError: _failed);
  }
  final AndroidTransportBridge _bridge;
  final String id;
  // Single subscription buffers early bytes until the engine subscribes.
  final _data = StreamController<Uint8List>();
  late final StreamSubscription<AndroidBridgePacket> _bytes;
  late final StreamSubscription<AndroidBridgeEvent> _events;
  bool _closed = false;
  bool _listening = false;
  int _earlyBytes = 0;
  Future<void>? _closing;
  bool get isClosed => _closed;
  @override
  Stream<Uint8List> get bytes => _data.stream;

  void _failed(Object error) {
    if (_closed) return;
    _data.addError(error);
    unawaited(close());
  }

  @override
  Future<void> write(Uint8List data) {
    if (_closed) return Future.error(StateError('Adapter session closed'));
    return _bridge.write(data, id);
  }

  @override
  Future<void> close() {
    _closed = true;
    return _closing ??= _release();
  }

  Future<void> _release() async {
    await Future.wait([_bytes.cancel(), _events.cancel()]);
    // Do not await a single-subscription controller's close before it has a
    // listener (connect may fail before the engine is created).
    unawaited(_data.close());
    try {
      await _bridge.disconnect(id).timeout(const Duration(seconds: 2));
    } on Object {
      // Native disconnect is idempotent; engine detach may remove the channel.
    }
  }
}

TransportProvider bluetoothSppTransportProvider(
  AndroidTransportBridge bridge,
) => AndroidBridgeTransportProvider(bridge, TransportType.bluetoothSpp);
TransportProvider usbSerialTransportProvider(AndroidTransportBridge bridge) =>
    AndroidBridgeTransportProvider(bridge, TransportType.usbSerial);
TransportProvider bleGattTransportProvider(AndroidTransportBridge bridge) =>
    AndroidBridgeTransportProvider(bridge, TransportType.bleGatt);
