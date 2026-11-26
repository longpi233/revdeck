import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connections_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

Future<void> mount(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ConnectionsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'denied Bluetooth permission never discovers or opens an adapter',
    (tester) async {
      var created = 0;
      final container = ProviderContainer(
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
      addTearDown(container.dispose);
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

  for (final locale in [const Locale('en'), const Locale('zh')]) {
    testWidgets(
      'connection form is localized and fits narrow large-text screen $locale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final container = ProviderContainer();
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: const Scaffold(body: ConnectionsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            locale.languageCode == 'en'
                ? 'OBD adapter connection'
                : 'OBD 适配器连接',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'TCP form rejects invalid endpoint and cannot switch ready source accidentally',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          obdTransportFactoriesProvider.overrideWithValue({
            TransportType.wifiTcp: () => const SimulatorElmTransportProvider(),
          }),
        ],
      );
      addTearDown(container.dispose);
      await mount(tester, container);
      await tester.tap(find.byKey(const ValueKey('adapter-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wi-Fi TCP').last);
      await tester.pumpAndSettle();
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
      final container = ProviderContainer();
      addTearDown(container.dispose);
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
