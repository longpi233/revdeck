import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/telemetry_controller.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_preset_controller.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';

/// The application dependency graph. Feature code should depend on these
/// providers instead of constructing transports, repositories, or controllers
/// directly. Real OBD implementations can replace the simulator with an
/// override at the ProviderScope boundary.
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

final dashboardPresetControllerProvider =
    ChangeNotifierProvider<DashboardPresetController>((ref) {
      final controller = DashboardPresetController(
        ref.watch(dashboardPresetRepositoryProvider),
      );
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

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  return RecordingDatabaseRepository(ref.watch(databaseProvider));
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});

/// ProviderScope is deliberately kept behind this helper while the app grows.
/// It gives tests and future hardware integrations one place to override the
/// simulator, database, and platform services.
Widget createAppDependencies({required Widget child}) {
  return ProviderScope(child: child);
}

abstract final class AppProviders {
  static const signalCatalog = SignalCatalog.all;
}
