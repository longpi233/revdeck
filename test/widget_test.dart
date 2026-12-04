import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_projects_page.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_runtime_page.dart';

void main() {
  testWidgets('manages and starts a dashboard project', (tester) async {
    final demo = DashboardPreset.demo();
    final repository = _MemoryDashboardRepository(
      DashboardPresetLibrary(
        presets: <DashboardPreset>[demo],
        activePresetId: demo.id,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardPresetRepositoryProvider.overrideWithValue(repository),
        ],
        child: const ObdDashboardApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(DashboardPresetsPage), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsWidgets);

    await tester.tap(find.byIcon(Icons.play_arrow).first);
    await tester.pumpAndSettle();

    expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('app shell switches to navigation rail in landscape without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final demo = DashboardPreset.demo();
    final repository = _MemoryDashboardRepository(
      DashboardPresetLibrary(
        presets: <DashboardPreset>[demo],
        activePresetId: demo.id,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardPresetRepositoryProvider.overrideWithValue(repository),
        ],
        child: const ObdDashboardApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app shell status badge shows SIM for ready simulator', (
    tester,
  ) async {
    final demo = DashboardPreset.demo();
    final repository = _MemoryDashboardRepository(
      DashboardPresetLibrary(
        presets: <DashboardPreset>[demo],
        activePresetId: demo.id,
      ),
    );
    final source = _FakeTelemetrySource();
    final connection = ConnectionController(
      source,
      simulationDelay: Duration.zero,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardPresetRepositoryProvider.overrideWithValue(repository),
          telemetrySourceOverrideProvider.overrideWith((_) => source),
          connectionControllerProvider.overrideWith((_) => connection),
        ],
        child: const ObdDashboardApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    unawaited(connection.connectSimulator());
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(connection.isReady, isTrue);
    expect(find.text('SIM'), findsOneWidget);
    expect(find.text('Adapter ready'), findsNothing);
  });

  testWidgets(
    'app shell status badge shows failure state and never SIM for failed physical adapter',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );
      final source = _FakeTelemetrySource(failOnStart: true);
      final connection = ConnectionController(
        source,
        simulationDelay: Duration.zero,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
            selectedObdDeviceProvider.overrideWith(
              (_) => const TransportDevice(
                id: 'wifi-1',
                name: 'Wi-Fi ELM327',
                type: TransportType.wifiTcp,
                address: '192.168.0.10:35000',
              ),
            ),
            telemetrySourceOverrideProvider.overrideWith((_) => source),
            connectionControllerProvider.overrideWith((_) => connection),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Disconnected'), findsOneWidget);
      expect(find.text('SIM'), findsNothing);

      unawaited(connection.connect());
      await tester.pump();
      await tester.pumpAndSettle();

      expect(connection.status, ConnectionStatus.failed);
      expect(find.text('Connection failed'), findsOneWidget);
      expect(find.text('SIM'), findsNothing);
    },
  );
}

class _FakeTelemetrySource implements TelemetrySource {
  _FakeTelemetrySource({this.failOnStart = false});

  final bool failOnStart;
  final StreamController<TelemetrySample> _samples =
      StreamController<TelemetrySample>.broadcast();

  @override
  Stream<TelemetrySample> get samples => _samples.stream;

  @override
  Future<void> start() async {
    if (failOnStart) {
      throw StateError('connect failed');
    }
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {
    await _samples.close();
  }
}

class _MemoryDashboardRepository implements DashboardPresetRepository {
  _MemoryDashboardRepository(this.library);

  DashboardPresetLibrary library;

  @override
  Future<void> clearSaved() async {}

  @override
  Future<DashboardPresetLibrary> loadLibrary() async => library;

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    this.library = library;
  }
}
