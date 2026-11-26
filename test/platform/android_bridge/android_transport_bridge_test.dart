import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/platform/android_bridge/android_transport_bridge.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

const device = TransportDevice(
  id: 'paired',
  name: 'ELM',
  type: TransportType.bluetoothSpp,
  address: '00:11:22:33:44:55',
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'MethodChannel sends typed bytes and session identity to Kotlin',
    () async {
      const channel = MethodChannel('test.obd.transport');
      MethodCall? received;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        received = call;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final bridge = MethodChannelAndroidTransportBridge(channel: channel);
      await bridge.write(Uint8List.fromList([65, 84, 13]), 'session-1');
      expect(received!.method, 'write');
      expect(received!.arguments['bytes'], isA<Uint8List>());
      expect(received!.arguments['sessionId'], 'session-1');
    },
  );

  test(
    'connection buffers early bytes, filters old sessions, and closes on EOF',
    () async {
      final bridge = _Bridge();
      final provider = AndroidBridgeTransportProvider(
        bridge,
        TransportType.bluetoothSpp,
      );
      final connection = await provider.connect(device);
      final values = <Uint8List>[];
      final errors = <Object>[];
      var done = false;
      final subscription = connection.bytes.listen(
        values.add,
        onError: errors.add,
        onDone: () => done = true,
      );
      bridge.bytes.add(AndroidBridgePacket('old', Uint8List.fromList([9])));
      bridge.bytes.add(
        AndroidBridgePacket(bridge.id!, Uint8List.fromList([2])),
      );
      await Future<void>.delayed(Duration.zero);
      expect(values, [
        [1],
        [2],
      ]);
      bridge.lifecycle.add(
        AndroidBridgeEvent(
          sessionId: bridge.id!,
          kind: AndroidBridgeEventKind.disconnected,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));
      expect(done, isTrue);
      await expectLater(
        connection.write(Uint8List.fromList([1])),
        throwsStateError,
      );
      await connection.close();
      await connection.close();
      expect(bridge.disconnects, [bridge.id]);
      await subscription.cancel();
      await bridge.dispose();
    },
  );

  test(
    'cancelling opening releases native session before connect completes',
    () async {
      final bridge = _Bridge(gate: Completer<void>());
      final provider = AndroidBridgeTransportProvider(
        bridge,
        TransportType.bluetoothSpp,
      );
      final pending = expectLater(provider.connect(device), throwsStateError);
      await provider.cancelPendingConnect();
      bridge.gate!.complete();
      await pending;
      expect(bridge.disconnects, [bridge.id]);
      await bridge.dispose();
    },
  );

  test('unsupported USB does not silently open an SPP socket', () async {
    final bridge = _Bridge();
    final provider = AndroidBridgeTransportProvider(
      bridge,
      TransportType.usbSerial,
    );
    await expectLater(provider.connect(device), throwsUnsupportedError);
    expect(bridge.id, isNull);
    await bridge.dispose();
  });
}

class _Bridge implements AndroidTransportBridge {
  _Bridge({this.gate});
  final Completer<void>? gate;
  final bytes = StreamController<AndroidBridgePacket>.broadcast();
  final lifecycle = StreamController<AndroidBridgeEvent>.broadcast();
  final disconnects = <String>[];
  String? id;
  @override
  Stream<AndroidBridgePacket> get incomingBytes => bytes.stream;
  @override
  Stream<AndroidBridgeEvent> get events => lifecycle.stream;
  @override
  Future<List<TransportDevice>> discoverDevices(TransportType type) async => [
    device,
  ];
  @override
  Future<void> connect(TransportDevice device, String sessionId) async {
    id = sessionId;
    bytes.add(AndroidBridgePacket(sessionId, Uint8List.fromList([1])));
    await gate?.future;
  }

  @override
  Future<void> write(Uint8List bytes, String sessionId) async {}
  @override
  Future<void> disconnect(String sessionId) async {
    disconnects.add(sessionId);
  }

  Future<void> dispose() async {
    await bytes.close();
    await lifecycle.close();
  }
}
