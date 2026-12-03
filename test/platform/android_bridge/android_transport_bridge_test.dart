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
const usbDevice = TransportDevice(
  id: '/dev/bus/usb/001/002',
  name: 'USB ELM',
  type: TransportType.usbSerial,
  address: '/dev/bus/usb/001/002',
);
const bleDevice = TransportDevice(
  id: '00:11:22:33:44:66',
  name: 'BLE ELM',
  type: TransportType.bleGatt,
  address: '00:11:22:33:44:66',
  gattProfile: 'FFF0',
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

  test('USB MethodChannel contract and typed session event streams', () async {
    const channel = MethodChannel('test.obd.usb');
    const bytesChannel = EventChannel('test.obd.usb/bytes');
    const eventsChannel = EventChannel('test.obd.usb/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'discoverDevices' => [
          {
            'id': usbDevice.id,
            'name': usbDevice.name,
            'address': usbDevice.address,
            'type': 'usbSerial',
            'vendorId': 0x0403,
            'productId': 0x6001,
            'chipFamily': 'FTDI',
            'hasPermission': false,
          },
        ],
        'requestUsbPermission' => true,
        _ => null,
      };
    });
    for (final eventChannel in [bytesChannel, eventsChannel]) {
      final methodChannel = MethodChannel(eventChannel.name);
      messenger.setMockMethodCallHandler(methodChannel, (_) async => null);
      addTearDown(
        () => messenger.setMockMethodCallHandler(methodChannel, null),
      );
    }
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final bridge = MethodChannelAndroidTransportBridge(
      channel: channel,
      bytesChannel: bytesChannel,
      eventsChannel: eventsChannel,
    );
    final provider = usbSerialTransportProvider(bridge, baudRate: 115200);
    final discovered = (await provider.discover()).single;
    expect(discovered.id, usbDevice.id);
    expect(discovered.name, usbDevice.name);
    expect(discovered.address, usbDevice.address);
    expect(discovered.type, usbDevice.type);
    expect(discovered.vendorId, 0x0403);
    expect(discovered.productId, 0x6001);
    expect(discovered.chipFamily, 'FTDI');
    expect(discovered.hasPermission, isFalse);
    expect(await bridge.requestUsbPermission(discovered.address!), isTrue);

    await bridge.connect(device, 'spp');
    final connection = await provider.connect(discovered);
    final session = calls.last.arguments['sessionId'] as String;
    final writes = Uint8List.fromList('ATI\r'.codeUnits);
    await connection.write(writes);
    expect(calls.map((call) => call.method), [
      'discoverDevices',
      'requestUsbPermission',
      'connect',
      'connect',
      'write',
    ]);
    expect(calls[0].arguments, {'type': 'usbSerial'});
    expect(calls[1].arguments, {'address': usbDevice.address});
    expect(calls[2].arguments, {
      'type': 'bluetoothSpp',
      'address': device.address,
      'sessionId': 'spp',
    });
    expect(calls[3].arguments, {
      'type': 'usbSerial',
      'address': usbDevice.address,
      'sessionId': session,
      'baudRate': 115200,
    });
    expect(calls[4].arguments, {'bytes': writes, 'sessionId': session});
    expect(calls[4].arguments['bytes'], isA<Uint8List>());

    const codec = StandardMethodCodec();
    Future<void> publish(EventChannel channel, Map<String, Object> data) =>
        messenger.handlePlatformMessage(
          channel.name,
          codec.encodeSuccessEnvelope(data),
          null,
        );
    final received = <Uint8List>[];
    final errors = <Object>[];
    final done = Completer<void>();
    final subscription = connection.bytes.listen(
      received.add,
      onError: errors.add,
      onDone: done.complete,
    );
    addTearDown(subscription.cancel);
    final status = <ConnectionStatus>[];
    final lifecycle = provider.events.listen(
      (event) => status.add(event.status),
    );
    addTearDown(lifecycle.cancel);

    await publish(bytesChannel, {
      'sessionId': 'spp',
      'bytes': Uint8List.fromList([9]),
    });
    await publish(eventsChannel, {'sessionId': 'spp', 'kind': 'disconnected'});
    await publish(bytesChannel, {
      'sessionId': session,
      'bytes': Uint8List.fromList([1, 2]),
    });
    await publish(eventsChannel, {
      'sessionId': session,
      'kind': 'disconnected',
      'message': 'USB adapter was unplugged',
    });
    await done.future;
    await connection.close();
    expect(received, [
      [1, 2],
    ]);
    expect(errors.single.toString(), contains('USB adapter was unplugged'));
    expect(status, [ConnectionStatus.disconnected]);
    expect(calls.last.method, 'disconnect');
    expect(calls.last.arguments, {'sessionId': session});
  });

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

  test(
    'USB cancellation closes the pending session before open returns',
    () async {
      final bridge = _Bridge(gate: Completer<void>());
      addTearDown(bridge.dispose);
      final provider = usbSerialTransportProvider(bridge);
      final pending = expectLater(
        provider.connect(usbDevice),
        throwsStateError,
      );
      expect(bridge.baudRate, 38400);
      await provider.cancelPendingConnect();
      bridge.gate!.complete();
      await pending;
      expect(bridge.disconnects, [bridge.id]);
    },
  );

  test('USB provider rejects a Bluetooth device', () async {
    final bridge = _Bridge();
    final provider = AndroidBridgeTransportProvider(
      bridge,
      TransportType.usbSerial,
    );
    await expectLater(provider.connect(device), throwsUnsupportedError);
    expect(bridge.id, isNull);
    await bridge.dispose();
  });

  test('BLE MethodChannel discovery, writes, and events are scoped', () async {
    const channel = MethodChannel('test.obd.ble');
    const bytesChannel = EventChannel('test.obd.ble/bytes');
    const eventsChannel = EventChannel('test.obd.ble/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method != 'discoverDevices') return null;
      return [
        {
          'id': bleDevice.id,
          'name': bleDevice.name,
          'type': 'bleGatt',
          'address': bleDevice.address,
          'gattProfile': bleDevice.gattProfile,
        },
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    for (final eventChannel in [bytesChannel, eventsChannel]) {
      final methodChannel = MethodChannel(eventChannel.name);
      messenger.setMockMethodCallHandler(methodChannel, (_) async => null);
      addTearDown(
        () => messenger.setMockMethodCallHandler(methodChannel, null),
      );
    }
    final provider = bleGattTransportProvider(
      MethodChannelAndroidTransportBridge(
        channel: channel,
        bytesChannel: bytesChannel,
        eventsChannel: eventsChannel,
      ),
    );
    final discovered = (await provider.discover()).single;
    expect(discovered.type, TransportType.bleGatt);
    expect(discovered.name, bleDevice.name);
    expect(discovered.address, bleDevice.address);
    expect(discovered.gattProfile, 'FFF0');
    expect(calls.single.arguments['type'], 'bleGatt');
    expect(calls.single.arguments['scanId'], isA<String>());

    final previous = await provider.connect(discovered);
    final oldId = calls.last.arguments['sessionId'] as String;
    await previous.close();
    final connection = await provider.connect(discovered);
    final id = calls.last.arguments['sessionId'] as String;
    expect(id, isNot(oldId));
    expect(calls.last.arguments, {
      'type': 'bleGatt',
      'address': bleDevice.address,
      'sessionId': id,
    });
    final payload = Uint8List.fromList('ATI\r'.codeUnits);
    await connection.write(payload);
    expect(calls.last.method, 'write');
    expect(calls.last.arguments, {'bytes': payload, 'sessionId': id});

    const codec = StandardMethodCodec();
    Future<void> publish(EventChannel channel, Map<String, Object> data) =>
        messenger.handlePlatformMessage(
          channel.name,
          codec.encodeSuccessEnvelope(data),
          null,
        );
    final values = <Uint8List>[];
    final errors = <Object>[];
    final statuses = <ConnectionStatus>[];
    final finished = Completer<void>();
    final subscription = connection.bytes.listen(
      values.add,
      onError: errors.add,
      onDone: finished.complete,
    );
    addTearDown(subscription.cancel);
    final lifecycle = provider.events.listen(
      (event) => statuses.add(event.status),
    );
    addTearDown(lifecycle.cancel);

    await publish(bytesChannel, {
      'sessionId': oldId,
      'bytes': Uint8List.fromList([99]),
    });
    await publish(eventsChannel, {'sessionId': oldId, 'kind': 'disconnected'});
    await publish(eventsChannel, {'sessionId': id, 'kind': 'connected'});
    await publish(bytesChannel, {'sessionId': id, 'bytes': payload});
    await publish(eventsChannel, {'sessionId': id, 'kind': 'disconnected'});
    await finished.future;
    await connection.close();
    expect(values, [payload]);
    expect(errors.single, isA<StateError>());
    expect(statuses, [
      ConnectionStatus.handshaking,
      ConnectionStatus.disconnected,
    ]);
    expect(
      calls
          .where((call) => call.method == 'disconnect')
          .map((call) => call.arguments),
      [
        {'sessionId': oldId},
        {'sessionId': id},
      ],
    );
  });

  test('BLE can cancel discovery and pending connect independently', () async {
    final bridge = _Bridge(gate: Completer<void>(), scanning: Completer());
    addTearDown(bridge.dispose);
    final provider = bleGattTransportProvider(bridge);
    final discovery = expectLater(
      provider.discover(),
      throwsA(isA<PlatformException>()),
    );
    final pending = expectLater(provider.connect(bleDevice), throwsStateError);
    await (provider as CancellableTransportDiscovery).cancelPendingDiscovery();
    await discovery;
    expect(bridge.cancelledScans, [bridge.scanId]);
    expect(bridge.disconnects, isEmpty);
    await provider.cancelPendingConnect();
    bridge.gate!.complete();
    await pending;
    expect(bridge.disconnects, [bridge.id]);
  });

  test('a second BLE open preserves the active session events', () async {
    final bridge = _Bridge();
    addTearDown(bridge.dispose);
    final provider = bleGattTransportProvider(bridge);
    final connection = await provider.connect(bleDevice);
    final id = bridge.id!;
    final disconnected = provider.events.first;

    await expectLater(provider.connect(bleDevice), throwsStateError);
    expect(bridge.id, id);
    expect(bridge.disconnects, isEmpty);

    bridge.lifecycle.add(
      AndroidBridgeEvent(
        sessionId: id,
        kind: AndroidBridgeEventKind.disconnected,
      ),
    );
    expect((await disconnected).status, ConnectionStatus.disconnected);
    await connection.close();
    expect(bridge.disconnects, [id]);
  });
}

class _Bridge implements AndroidTransportBridge {
  _Bridge({this.gate, this.scanning});
  final Completer<void>? gate;
  final Completer<List<TransportDevice>>? scanning;
  final bytes = StreamController<AndroidBridgePacket>.broadcast();
  final lifecycle = StreamController<AndroidBridgeEvent>.broadcast();
  final disconnects = <String>[];
  final cancelledScans = <String>[];
  String? scanId;
  String? id;
  int? baudRate;
  @override
  Stream<AndroidBridgePacket> get incomingBytes => bytes.stream;
  @override
  Stream<AndroidBridgeEvent> get events => lifecycle.stream;
  @override
  Future<List<TransportDevice>> discoverDevices(
    TransportType type, {
    String? scanId,
  }) async {
    this.scanId = scanId;
    return scanning == null ? [device] : await scanning!.future;
  }

  @override
  Future<void> cancelBleGattScan(String scanId) async {
    cancelledScans.add(scanId);
    if (scanId == this.scanId) {
      scanning?.completeError(PlatformException(code: 'CANCELLED'));
    }
  }

  @override
  Future<bool> requestUsbPermission(String address) async => true;
  @override
  Future<void> connect(
    TransportDevice device,
    String sessionId, {
    int? baudRate,
  }) async {
    id = sessionId;
    this.baudRate = baudRate;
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
