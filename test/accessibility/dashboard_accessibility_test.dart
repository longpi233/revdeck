import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'dashboard widgets expose WCAG semantic descriptions for normal, alerting, and stale readings',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      final now = DateTime(2026, 11, 19);
      final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
        'vehicle_speed': TelemetrySample(
          signalId: 'vehicle_speed',
          value: 88,
          unit: 'km/h',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
        'coolant_temperature': TelemetrySample(
          signalId: 'coolant_temperature',
          value: 122,
          unit: '°C',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 2,
        ),
        'engine_rpm': TelemetrySample(
          signalId: 'engine_rpm',
          value: 2150,
          unit: 'rpm',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.stale,
          sequence: 3,
        ),
      });
      const registry = DashboardWidgetRegistry();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context);
                return Column(
                  children: <Widget>[
                    SizedBox(
                      width: 220,
                      height: 100,
                      child: registry.build(
                        context,
                        DashboardWidgetContext(
                          item: const DashboardItem(
                            id: 'speed',
                            type: 'numeric_value',
                            rect: DashboardRect(x: 0, y: 0, w: 20, h: 10),
                            bindings: <String, String>{
                              'value': 'vehicle_speed',
                            },
                          ),
                          telemetry: telemetry,
                          historyFor: (_) => const <double>[],
                          l10n: l10n,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      height: 80,
                      child: registry.build(
                        context,
                        DashboardWidgetContext(
                          item: const DashboardItem(
                            id: 'coolant',
                            type: 'horizontal_bar',
                            rect: DashboardRect(x: 0, y: 0, w: 20, h: 8),
                            bindings: <String, String>{
                              'value': 'coolant_temperature',
                            },
                            settings: <String, dynamic>{
                              'min': -40,
                              'max': 130,
                              'alertEnabled': true,
                              'alertMin': -20,
                              'alertMax': 110,
                            },
                          ),
                          telemetry: telemetry,
                          historyFor: (_) => const <double>[],
                          l10n: l10n,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      height: 160,
                      child: registry.build(
                        context,
                        DashboardWidgetContext(
                          item: const DashboardItem(
                            id: 'rpm',
                            type: 'arc_gauge',
                            rect: DashboardRect(x: 0, y: 0, w: 24, h: 24),
                            bindings: <String, String>{'value': 'engine_rpm'},
                          ),
                          telemetry: telemetry,
                          historyFor: (_) => const <double>[],
                          l10n: l10n,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Vehicle speed, 88 km/h'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Coolant temperature, 122 °C, Alert'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Engine RPM, 2150 rpm, Data is stale'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semanticsHandle.dispose();
    },
  );
}
