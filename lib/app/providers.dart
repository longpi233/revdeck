import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/data/database/app_database.dart'
    hide VehicleProfile;
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_vehicle_profile_repository.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/data/transport/wifi_tcp_transport.dart';
import 'package:obd_dashboard/platform/android_bridge/android_transport_bridge.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';
import 'package:obd_dashboard/features/profiles/state/vehicle_profile_controller.dart';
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
final selectedAdapterProfileProvider = StateProvider<ElmAdapterProfile>(
  (ref) => ElmAdapterProfile.auto,
);
final selectedObdProtocolProvider = StateProvider<ObdProtocolSelection>(
  (ref) => ObdProtocolSelection.auto,
);
final selectedUsbBaudRateProvider = StateProvider<int>((ref) => 38400);
final androidTransportBridgeProvider = Provider<AndroidTransportBridge>(
  (ref) => MethodChannelAndroidTransportBridge(),
);
final obdTransportFactoriesProvider =
    Provider<Map<TransportType, TransportProvider Function()>>((ref) {
      final bridge = ref.watch(androidTransportBridgeProvider);
      return {
        TransportType.bluetoothSpp: () => bluetoothSppTransportProvider(bridge),
        TransportType.bleGatt: () => bleGattTransportProvider(bridge),
        TransportType.usbSerial: () => usbSerialTransportProvider(
          bridge,
          baudRate: ref.read(selectedUsbBaudRateProvider),
        ),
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
  if (override != null) {
    // Caller-owned override: do not watch device/transport or dispose it here.
    return override;
  }
  final device = ref.watch(selectedObdDeviceProvider);
  final factories = device == null
      ? null
      : ref.watch(obdTransportFactoriesProvider);
  CancellableTransportProvider? opening;
  final source = device == null
      ? SimulatorTelemetrySource()
      : ObdTelemetrySource(
          cancelOpening: () async => opening?.cancelPendingConnect(),
          engineFactory: () async {
            // Apply settings at connect time so editing a disconnected form
            // does not replace the telemetry source or stop a recording.
            final profile = ref.read(selectedAdapterProfileProvider);
            final protocol = ref.read(selectedObdProtocolProvider);
            final transport = factories![device.type]?.call();
            if (transport == null) {
              throw UnsupportedError('Transport is not implemented');
            }
            final cancellable = transport is CancellableTransportProvider
                ? transport
                : null;
            opening = cancellable;
            try {
              return Elm327ProtocolEngine(
                await transport.connect(device),
                profile: profile,
                protocolSelection: protocol,
              );
            } finally {
              if (identical(opening, cancellable)) opening = null;
            }
          },
          source: device.type == TransportType.simulator
              ? SignalSource.simulator
              : SignalSource.obd,
        );
  if (source is ObdTelemetrySource) {
    final activeProfile = vehicleProfileControllerProvider.select(
      (controller) => controller.activeProfile,
    );
    source.updateVehicleProfile(ref.read(activeProfile));
    ref.listen<VehicleProfile?>(activeProfile, (_, next) {
      source.updateVehicleProfile(next);
    });
  }
  ref.onDispose(source.dispose);
  return source;
});

final elmLoopbackSourceFactoryProvider = Provider<TelemetrySource Function()>(
  (ref) =>
      () => ObdTelemetrySource(
        engineFactory: () async => Elm327ProtocolEngine(
          SimulatorElmConnection(),
          profile: ref.read(selectedAdapterProfileProvider),
          protocolSelection: ref.read(selectedObdProtocolProvider),
        ),
        source: SignalSource.simulator,
      ),
);

final connectionControllerProvider =
    ChangeNotifierProvider<ConnectionController>((ref) {
      return ConnectionController(ref.watch(telemetrySourceProvider));
    });

final diagnosticsControllerProvider =
    ChangeNotifierProvider<DiagnosticsController>((ref) {
      final source = ref.watch(telemetrySourceProvider);
      final database = ref.watch(databaseProvider);
      final preferences = ref.watch(appPreferencesControllerProvider.notifier);
      final telemetry = ref.watch(telemetryControllerProvider.notifier);
      final recording = ref.watch(recordingControllerProvider.notifier);
      return DiagnosticsController(
        source,
        ref.watch(connectionControllerProvider.notifier),
        persist: database.insertDtcRead,
        auditDatabase: database,
        auditSource: switch (source) {
          ObdTelemetrySource(:final source) => source,
          SimulatorTelemetrySource() => SignalSource.simulator,
          _ => null,
        },
        isDrivingModeLocked: () => preferences.drivingModeLocked,
        latestVehicleSpeedKmh: () => telemetry.vehicleSpeedKmh,
        isDriveRecordingActive: () => recording.isRecording || recording.isBusy,
      );
    });

final telemetryControllerProvider = ChangeNotifierProvider<TelemetryController>(
  (ref) {
    final controller = TelemetryController(ref.read(telemetrySourceProvider));
    ref.listen<TelemetrySource>(
      telemetrySourceProvider,
      (_, next) => controller.updateSource(next),
    );
    return controller;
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
      final controller = AppPreferencesController();
      unawaited(controller.load());
      return controller;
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

final vehicleProfileRepositoryProvider = Provider<VehicleProfileStore>(
  (ref) => DriftVehicleProfileRepository(ref.watch(databaseProvider)),
);

final vehicleProfileControllerProvider =
    ChangeNotifierProvider<VehicleProfileController>((ref) {
      final controller = VehicleProfileController(
        ref.watch(vehicleProfileRepositoryProvider),
      );
      unawaited(
        controller.loadProfiles().then<void>((_) {}, onError: (_, __) {}),
      );
      return controller;
    });

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  return RecordingDatabaseRepository(ref.watch(databaseProvider));
});

final recordingControllerProvider = ChangeNotifierProvider<RecordingController>(
  (ref) {
    final controller = RecordingController(
      () => ref.read(recordingRepositoryProvider),
      ref.read(telemetrySourceProvider),
    );
    ref.listen<TelemetrySource>(telemetrySourceProvider, (_, next) {
      unawaited(controller.updateSource(next));
    });
    return controller;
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
