import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/features/recordings/state/recording_controller.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';

/// The application dependency graph. Feature code depends on these providers
/// instead of constructing transports, repositories, or controllers directly.
/// Real OBD implementations can replace the simulator via a ProviderScope
/// override.
final telemetrySourceProvider = Provider<TelemetrySource>((ref) {
  final source = SimulatorTelemetrySource();
  ref.onDispose(source.dispose);
  return source;
});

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
