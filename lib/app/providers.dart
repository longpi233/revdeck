import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/data/transport/wifi_tcp_transport.dart';
import 'package:obd_dashboard/platform/android_bridge/android_transport_bridge.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/features/recordings/state/recording_controller.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';
import 'package:obd_dashboard/platform/files/dashboard_text_file_picker.dart';

/// Application dependency graph. Feature code depends on these providers
/// instead of constructing transports, repositories, or controllers directly.

/// Null selects the ordinary simulator. A selected device uses a fresh
/// transport/engine per attempt; changing language never rebuilds this graph.
final selectedObdDeviceProvider = StateProvider<TransportDevice?>(
  (ref) => null,
);
final androidTransportBridgeProvider = Provider<AndroidTransportBridge>(
  (ref) => MethodChannelAndroidTransportBridge(),
);
final obdTransportFactoriesProvider =
    Provider<Map<TransportType, TransportProvider Function()>>((ref) {
      final bridge = ref.watch(androidTransportBridgeProvider);
      return {
        TransportType.bluetoothSpp: () => bluetoothSppTransportProvider(bridge),
        TransportType.wifiTcp: () => WiFiTcpTransportProvider(),
        TransportType.simulator: () => const SimulatorElmTransportProvider(),
      };
    });

/// Test/integration override. Production selection is a device, not a live source.
final telemetrySourceOverrideProvider = StateProvider<TelemetrySource?>(
  (ref) => null,
);
final telemetrySourceProvider = Provider<TelemetrySource>((ref) {
  final override = ref.watch(telemetrySourceOverrideProvider);
  final device = ref.watch(selectedObdDeviceProvider);
  final factories = device == null
      ? null
      : ref.watch(obdTransportFactoriesProvider);
  // One provider per source: cancellation never reaches another source's socket.
  final transport = device == null ? null : factories![device.type]?.call();
  final source =
      override ??
      (device == null
          ? SimulatorTelemetrySource()
          : ObdTelemetrySource(
              cancelOpening: transport is CancellableTransportProvider
                  ? transport.cancelPendingConnect
                  : null,
              engineFactory: () async {
                if (transport == null) {
                  throw UnsupportedError('Transport is not implemented');
                }
                return Elm327ProtocolEngine(await transport.connect(device));
              },
              source: device.type == TransportType.simulator
                  ? SignalSource.simulator
                  : SignalSource.obd,
            ));
  ref.onDispose(source.dispose);
  return source;
});

final elmLoopbackSourceFactoryProvider = Provider<TelemetrySource Function()>(
  (ref) =>
      () => ObdTelemetrySource(
        engineFactory: () async =>
            Elm327ProtocolEngine(SimulatorElmConnection()),
        source: SignalSource.simulator,
      ),
);

final connectionControllerProvider =
    ChangeNotifierProvider<ConnectionController>((ref) {
      return ConnectionController(ref.watch(telemetrySourceProvider));
    });

final telemetryControllerProvider = ChangeNotifierProvider<TelemetryController>(
  (ref) {
    return TelemetryController(ref.watch(telemetrySourceProvider));
  },
);

final dashboardPresetRepositoryProvider = Provider<DashboardPresetRepository>(
  (ref) => DriftDashboardPresetRepository(
    ref.watch(databaseProvider),
    legacy: LocalDashboardPresetRepository(),
  ),
);

final dashboardLibraryControllerProvider =
    ChangeNotifierProvider<DashboardLibraryController>((ref) {
      return DashboardLibraryController(
        ref.watch(dashboardPresetRepositoryProvider),
      );
    });

final appPreferencesControllerProvider =
    ChangeNotifierProvider<AppPreferencesController>((ref) {
      return AppPreferencesController();
    });

final localeControllerProvider = ChangeNotifierProvider<LocaleController>((
  ref,
) {
  final controller = LocaleController(SharedPreferencesLocalePreferenceStore());
  controller.load();
  return controller;
});

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  return RecordingDatabaseRepository(ref.watch(databaseProvider));
});

final recordingControllerProvider = ChangeNotifierProvider<RecordingController>(
  (ref) {
    return RecordingController(
      () => ref.read(recordingRepositoryProvider),
      ref.watch(telemetrySourceProvider),
    );
  },
);

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});

/// Single composition root wrapper for dependency injection.
Widget createAppDependencies({required Widget child}) {
  return ProviderScope(child: child);
}

abstract final class AppProviders {
  static const signalCatalog = SignalCatalog.all;
}

final dashboardTextFilePickerProvider = Provider<DashboardTextFilePicker>(
  (ref) => MethodChannelDashboardTextFilePicker(),
);
