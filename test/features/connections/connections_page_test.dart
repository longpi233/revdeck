import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connections_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:obd_dashboard/platform/android_bridge/android_transport_bridge.dart';

const _usbAdapter = TransportDevice(
  id: 'usb-1',
  name: 'ELM327 USB',
  type: TransportType.usbSerial,
  address: '/dev/bus/usb/001/002',
  chipFamily: 'FTDI',
);
const _bleAdapter = TransportDevice(
  id: '00:11:22:33:44:66',
  name: 'Vgate BLE',
  type: TransportType.bleGatt,
  address: '00:11:22:33:44:66',
  gattProfile: 'FFF0',
);
const _otherBleAdapter = TransportDevice(
  id: '00:11:22:33:44:77',
  name: 'Nordic OBD',
  type: TransportType.bleGatt,
  address: '00:11:22:33:44:77',
  gattProfile: 'Nordic UART',
);

Future<void> mount(
  WidgetTester tester,
  ProviderContainer container, {
  Locale locale = const Locale('en'),
  TextScaler? textScaler,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: const Scaffold(body: ConnectionsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> select(WidgetTester tester, Key key, String label) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase database;
  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
  });

  ProviderContainer connectionContainer({List<Override> overrides = const []}) {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(database), ...overrides],
    );
    addTearDown(container.dispose);
    return container;
  }

  testWidgets(
    'denied Bluetooth permission never discovers or opens an adapter',
    (tester) async {
      var created = 0;
      final container = connectionContainer(
        overrides: [
          permissionServiceProvider.overrideWithValue(
            PermissionService(gateway: _DeniedPermissions()),
          ),
          obdTransportFactoriesProvider.overrideWithValue({
            TransportType.bluetoothSpp: () {
              created++;
              return const SimulatorElmTransportProvider();
            },
          }),
        ],
      );
      await mount(tester, container);
      await tester.tap(find.byKey(const ValueKey('adapter-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bluetooth Classic SPP').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh paired devices'));
      await tester.pumpAndSettle();
      expect(created, 0);
      expect(
        find.text(
          'Allow nearby-device access to list and connect paired adapters.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final locale in [
    const Locale('en'),
    const Locale('zh'),
    const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  ]) {
    testWidgets('BLE scans, selects, connects and disconnects in $locale', (
      tester,
    ) async {
      final bridge = _TestBridge();
      addTearDown(bridge.dispose);
      final permissions = _TestPermissions();
      final container = connectionContainer(
        overrides: [
          androidTransportBridgeProvider.overrideWithValue(bridge),
          permissionServiceProvider.overrideWithValue(
            PermissionService(
              gateway: permissions,
              androidSdkInt: () async => 31,
            ),
          ),
        ],
      );
      await mount(tester, container, locale: locale);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(ConnectionsPage)),
      );
      expect(
        l10n.obdBluetoothLe,
        locale.languageCode == 'en' ? 'Bluetooth LE (BLE)' : '低功耗蓝牙（BLE）',
      );
      await select(
        tester,
        const ValueKey('adapter-selector'),
        l10n.obdBluetoothLe,
      );
      await tapText(tester, l10n.obdScanBle);
      expect(find.text(l10n.obdNoBle), findsOneWidget);
      expect(bridge.discoveries, [TransportType.bleGatt]);

      bridge.devices = [_bleAdapter, _otherBleAdapter];
      await tapText(tester, l10n.obdScanBle);
      await select(
        tester,
        const ValueKey((
          TransportType.bleGatt,
          '00:11:22:33:44:66,00:11:22:33:44:77',
        )),
        _otherBleAdapter.name,
      );
      expect(
        find.text('Nordic UART · ${_otherBleAdapter.address}'),
        findsOneWidget,
      );
      await tapText(tester, l10n.connect);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(bridge.opened, [(_otherBleAdapter, null)]);
      expect(bridge.permissions, isEmpty);
      expect(permissions.requested, [
        for (var i = 0; i < 2; i++) ...[
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
        ],
        Permission.bluetoothConnect,
      ]);
      expect(bridge.commands, contains('0100'));
      expect(container.read(connectionControllerProvider).isReady, isTrue);
      await tapText(tester, l10n.disconnect);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(bridge.disconnects, hasLength(1));
      expect(
        container.read(connectionControllerProvider).status,
        ConnectionStatus.disconnected,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'connection form is localized and fits narrow large-text screen $locale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final bridge = _TestBridge()..devices = [_usbAdapter];
        addTearDown(bridge.dispose);
        final container = connectionContainer(
          overrides: [androidTransportBridgeProvider.overrideWithValue(bridge)],
        );
        await mount(
          tester,
          container,
          locale: locale,
          textScaler: const TextScaler.linear(1.5),
        );
        final l10n = AppLocalizations.of(
          tester.element(find.byType(ConnectionsPage)),
        );
        expect(find.text(l10n.obdConnectionTitle), findsOneWidget);
        await select(
          tester,
          const ValueKey('adapter-selector'),
          l10n.obdUsbSerial,
        );
        await tapText(tester, l10n.obdRefreshUsb);
        expect(find.text(_usbAdapter.name), findsOneWidget);
        await select(
          tester,
          const ValueKey('adapter-profile'),
          l10n.obdProfileCloneSafe,
        );
        await select(
          tester,
          const ValueKey('obd-protocol'),
          'ATSP8 · ISO 15765-4 (CAN 11/250)',
        );
        await select(
          tester,
          const ValueKey('adapter-selector'),
          l10n.obdWifiTcp,
        );
        await tapText(tester, '192.168.1.1:35000');
        await tester.ensureVisible(find.text(l10n.connect));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('Android 11 BLE can connect after location denial blocks scans', (
    tester,
  ) async {
    final bridge = _TestBridge();
    addTearDown(bridge.dispose);
    final permissions = _TestPermissions(PermissionStatus.denied);
    final container = connectionContainer(
      overrides: [
        androidTransportBridgeProvider.overrideWithValue(bridge),
        permissionServiceProvider.overrideWithValue(
          PermissionService(
            gateway: permissions,
            androidSdkInt: () async => 30,
          ),
        ),
      ],
    );
    container.read(selectedObdDeviceProvider.notifier).state = _bleAdapter;
    await mount(tester, container);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ConnectionsPage)),
    );
    await tapText(tester, l10n.obdScanBle);
    expect(bridge.discoveries, isEmpty);
    expect(find.text(l10n.obdBlePermission), findsOneWidget);

    await tapText(tester, l10n.connect);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(permissions.requested, [Permission.locationWhenInUse]);
    expect(bridge.opened, [(_bleAdapter, null)]);
    expect(container.read(connectionControllerProvider).isReady, isTrue);

    await tapText(tester, l10n.disconnect);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('BLE cancels scans and reports unsupported GATT profiles', (
    tester,
  ) async {
    final scan = Completer<List<TransportDevice>>();
    final bridge = _TestBridge()
      ..devices = [_bleAdapter]
      ..discoveryResult = scan.future
      ..connectError = PlatformException(code: 'UNSUPPORTED_GATT_PROFILE');
    addTearDown(bridge.dispose);
    final container = connectionContainer(
      overrides: [
        androidTransportBridgeProvider.overrideWithValue(bridge),
        permissionServiceProvider.overrideWithValue(
          PermissionService(gateway: _TestPermissions()),
        ),
      ],
    );
    await mount(tester, container);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ConnectionsPage)),
    );
    await select(
      tester,
      const ValueKey('adapter-selector'),
      l10n.obdBluetoothLe,
    );
    await tapText(tester, l10n.obdScanBle);
    final oldScan = bridge.scanId;
    expect(oldScan, isNotNull);
    await tapText(tester, l10n.cancel);
    expect(bridge.cancelledScans, [oldScan]);
    bridge.discoveryResult = null;
    await tapText(tester, l10n.obdScanBle);
    expect(bridge.scanId, isNot(oldScan));
    scan.complete([_otherBleAdapter]);
    await tester.pumpAndSettle();
    expect(find.text(_otherBleAdapter.name), findsNothing);
    expect(find.text(_bleAdapter.name), findsOneWidget);

    await tapText(tester, l10n.connect);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text(l10n.obdUnsupportedGattProfile), findsOneWidget);
    expect(
      container.read(connectionControllerProvider).status,
      ConnectionStatus.failed,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'USB refresh, permission retry, baud, profile and protocol reach the engine',
    (tester) async {
      final bridge = _TestBridge();
      addTearDown(bridge.dispose);
      final container = connectionContainer(
        overrides: [androidTransportBridgeProvider.overrideWithValue(bridge)],
      );
      await mount(tester, container);
      await select(tester, const ValueKey('adapter-selector'), 'USB Serial');
      await tapText(tester, 'Refresh USB adapters');
      expect(bridge.discoveries, [TransportType.usbSerial]);
      expect(
        find.text(
          'No USB serial adapter found. Attach an adapter and refresh.',
        ),
        findsOneWidget,
      );

      const other = TransportDevice(
        id: 'usb-2',
        name: 'USB OBDLink',
        type: TransportType.usbSerial,
        address: '/dev/bus/usb/001/003',
        chipFamily: 'CP210x',
      );
      bridge.devices = [_usbAdapter, other];
      await tapText(tester, 'Refresh USB adapters');
      expect(find.text('FTDI · /dev/bus/usb/001/002'), findsOneWidget);
      await select(
        tester,
        const ValueKey((TransportType.usbSerial, 'usb-1,usb-2')),
        'USB OBDLink',
      );
      await select(tester, const ValueKey('usb-baud-rate'), '500000');
      await select(tester, const ValueKey('adapter-profile'), 'STN / OBDLink');
      await select(
        tester,
        const ValueKey('obd-protocol'),
        'ATSP7 · ISO 15765-4 (CAN 29/500)',
      );
      expect(container.read(selectedUsbBaudRateProvider), 500000);
      expect(
        container.read(selectedAdapterProfileProvider),
        ElmAdapterProfile.stnObdLink,
      );
      expect(
        container.read(selectedObdProtocolProvider),
        ObdProtocolSelection.iso15765Can29Bit500k,
      );

      await tapText(tester, 'Connect');
      expect(bridge.permissions, [other.address]);
      expect(bridge.opened, isEmpty);
      expect(container.read(selectedObdDeviceProvider), isNull);
      expect(
        find.text(
          'USB access was not granted. Tap Connect to request access again.',
        ),
        findsOneWidget,
      );

      bridge.granted = true;
      await tapText(tester, 'Connect');
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(bridge.permissions, [other.address, other.address]);
      expect(bridge.opened, [(other, 500000)]);
      expect(bridge.commands, contains('ATSP7'));
      expect(bridge.commands, isNot(contains('ATSP0')));
      expect(container.read(connectionControllerProvider).isReady, isTrue);
      final source =
          container.read(telemetrySourceProvider) as ObdTelemetrySource;
      expect(source.adapterInfo?.profileId, ElmAdapterProfile.stnObdLink.name);
      expect(source.adapterInfo?.protocolNumber, 7);
      await tapText(tester, 'Disconnect');
      expect(
        container.read(connectionControllerProvider).status,
        ConnectionStatus.disconnected,
      );
      // StreamSubscription.cancel can complete through the root zone.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(bridge.disconnects, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('adapter labels can wrap at the largest text scales', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = connectionContainer();
    container
        .read(selectedObdDeviceProvider.notifier)
        .state = const TransportDevice(
      id: 'paired',
      name: 'Paired adapter',
      type: TransportType.bluetoothSpp,
    );
    await mount(tester, container, textScaler: const TextScaler.linear(2.5));
    expect(
      tester.getSize(find.text('Bluetooth Classic SPP').first).height,
      greaterThan(50),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cancel ignores a late grant from the USB permission dialog', (
    tester,
  ) async {
    final permission = Completer<bool>();
    final bridge = _TestBridge()
      ..devices = [_usbAdapter]
      ..permissionResult = permission.future;
    addTearDown(bridge.dispose);
    final container = connectionContainer(
      overrides: [androidTransportBridgeProvider.overrideWithValue(bridge)],
    );
    await mount(tester, container);
    await select(tester, const ValueKey('adapter-selector'), 'USB Serial');
    await tapText(tester, 'Refresh USB adapters');
    await tapText(tester, 'Connect');
    expect(bridge.permissions, [_usbAdapter.address]);
    await tapText(tester, 'Cancel');
    permission.complete(true);
    await tester.pumpAndSettle();
    expect(bridge.opened, isEmpty);
    expect(container.read(selectedObdDeviceProvider), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'TCP form rejects invalid endpoint and cannot switch ready source accidentally',
    (tester) async {
      final container = connectionContainer(
        overrides: [
          obdTransportFactoriesProvider.overrideWithValue({
            TransportType.wifiTcp: () => const SimulatorElmTransportProvider(),
          }),
        ],
      );
      await mount(tester, container);
      await tester.tap(find.byKey(const ValueKey('adapter-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wi-Fi TCP').last);
      await tester.pumpAndSettle();
      for (final (endpoint, host, port) in [
        ('192.168.1.1:35000', '192.168.1.1', '35000'),
        ('192.168.0.10:35000', '192.168.0.10', '35000'),
        ('192.168.0.10:23', '192.168.0.10', '23'),
      ]) {
        await tapText(tester, endpoint);
        expect(
          tester
              .widget<TextField>(
                find.widgetWithText(TextField, 'Host / IP address'),
              )
              .controller!
              .text,
          host,
        );
        expect(
          tester
              .widget<TextField>(find.widgetWithText(TextField, 'TCP port'))
              .controller!
              .text,
          port,
        );
      }
      await tester.enterText(find.widgetWithText(TextField, 'TCP port'), '0');
      await tester.ensureVisible(find.text('Connect'));
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid host and a port from 1 to 65535.'),
        findsOneWidget,
      );
      expect(container.read(selectedObdDeviceProvider), isNull);
      await tester.enterText(
        find.widgetWithText(TextField, 'Host / IP address'),
        'adapter.local',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'TCP port'),
        '35000',
      );
      await tester.ensureVisible(find.text('Connect'));
      await tester.tap(find.text('Connect'));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(container.read(connectionControllerProvider).isReady, isTrue);
      expect(
        container.read(selectedObdDeviceProvider)!.type,
        TransportType.wifiTcp,
      );
      expect(
        container.read(selectedObdDeviceProvider)!.address,
        'adapter.local:35000',
      );
      await tester.ensureVisible(find.text('Disconnect'));
      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(
        container.read(connectionControllerProvider).status,
        ConnectionStatus.disconnected,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'cancel during handshake does not show ready after late completion',
    (tester) async {
      final container = connectionContainer();
      await mount(tester, container);
      await tester.tap(find.byKey(const ValueKey('adapter-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ELM327 loopback adapter').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Connect'));
      await tester.tap(find.text('Connect'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 5));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(seconds: 1));
      expect(
        container.read(connectionControllerProvider).status,
        ConnectionStatus.disconnected,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('disconnect finalizes an active drive recording first', (
    tester,
  ) async {
    final container = connectionContainer();
    await mount(tester, container);
    await tester.tap(find.byKey(const ValueKey('adapter-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ELM327 loopback adapter').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Connect'));
    await tester.tap(find.text('Connect'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(connectionControllerProvider).isReady, isTrue);

    final recording = container.read(recordingControllerProvider);
    expect(await recording.startRecording(), isTrue);
    expect(recording.isRecording, isTrue);

    await tester.ensureVisible(find.text('Disconnect'));
    await tester.tap(find.text('Disconnect'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(recording.error, isNull);
    expect(
      container.read(connectionControllerProvider).status,
      ConnectionStatus.disconnected,
    );
    expect(recording.isRecording, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _TestBridge implements AndroidTransportBridge {
  final discoveries = <TransportType>[];
  final permissions = <String>[];
  final opened = <(TransportDevice, int?)>[];
  final commands = <String>[];
  final disconnects = <String>[];
  final cancelledScans = <String>[];
  String? scanId;
  Future<List<TransportDevice>>? discoveryResult;
  PlatformException? connectError;
  List<TransportDevice> devices = [];
  bool granted = false;
  Future<bool>? permissionResult;
  final _packets = StreamController<AndroidBridgePacket>.broadcast();
  final _events = StreamController<AndroidBridgeEvent>.broadcast();
  SimulatorElmConnection? _adapter;
  StreamSubscription<Uint8List>? _subscription;

  @override
  Stream<AndroidBridgePacket> get incomingBytes => _packets.stream;
  @override
  Stream<AndroidBridgeEvent> get events => _events.stream;

  @override
  Future<List<TransportDevice>> discoverDevices(
    TransportType type, {
    String? scanId,
  }) async {
    discoveries.add(type);
    this.scanId = scanId;
    return discoveryResult == null ? devices : await discoveryResult!;
  }

  @override
  Future<void> cancelBleGattScan(String scanId) async {
    cancelledScans.add(scanId);
  }

  @override
  Future<bool> requestUsbPermission(String address) async {
    permissions.add(address);
    return permissionResult == null ? granted : await permissionResult!;
  }

  @override
  Future<void> connect(
    TransportDevice device,
    String sessionId, {
    int? baudRate,
  }) async {
    opened.add((device, baudRate));
    if (connectError case final error?) throw error;
    final adapter = _adapter = SimulatorElmConnection();
    _subscription = adapter.bytes.listen(
      (bytes) => _packets.add(AndroidBridgePacket(sessionId, bytes)),
    );
  }

  @override
  Future<void> write(Uint8List bytes, String sessionId) async {
    commands.add(String.fromCharCodes(bytes).trim());
    await _adapter!.write(bytes);
  }

  @override
  Future<void> disconnect(String sessionId) async {
    disconnects.add(sessionId);
    await _subscription?.cancel();
    await _adapter?.close();
    _adapter = null;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _adapter?.close();
    await _packets.close();
    await _events.close();
  }
}

class _TestPermissions implements PermissionGateway {
  _TestPermissions([this.result = PermissionStatus.granted]);
  final PermissionStatus result;
  final requested = <Permission>[];

  @override
  Future<bool> openSettings() async => true;
  @override
  Future<PermissionStatus> request(Permission permission) async {
    requested.add(permission);
    return result;
  }

  @override
  Future<PermissionStatus> status(Permission permission) async => result;
}

class _DeniedPermissions implements PermissionGateway {
  @override
  Future<bool> openSettings() async => true;
  @override
  Future<PermissionStatus> request(Permission permission) async =>
      PermissionStatus.denied;
  @override
  Future<PermissionStatus> status(Permission permission) async =>
      PermissionStatus.denied;
}
