import 'package:flutter/material.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/telemetry_controller.dart';

class AppDependencies extends InheritedWidget {
  const AppDependencies({
    required this.localeController,
    required this.connectionController,
    required this.telemetryController,
    required super.child,
    super.key,
  });

  final LocaleController localeController;
  final ConnectionController connectionController;
  final TelemetryController telemetryController;

  static AppDependencies of(BuildContext context) {
    final dependencies = context
        .dependOnInheritedWidgetOfExactType<AppDependencies>();
    assert(
      dependencies != null,
      'AppDependencies is missing from the widget tree.',
    );
    return dependencies!;
  }

  @override
  bool updateShouldNotify(AppDependencies oldWidget) =>
      localeController != oldWidget.localeController ||
      connectionController != oldWidget.connectionController ||
      telemetryController != oldWidget.telemetryController;
}

AppDependencies createAppDependencies({required Widget child}) {
  final source = SimulatorTelemetrySource();
  return AppDependencies(
    localeController: LocaleController(PlatformLocalePreferenceStore())..load(),
    connectionController: ConnectionController(source),
    telemetryController: TelemetryController(source),
    child: child,
  );
}

// Keep the provider-like name as a migration seam for the future Riverpod graph.
abstract final class AppProviders {
  static const signalCatalog = SignalCatalog.all;
}
