import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('renders responsive bars, trend chart, and cluster templates', (
    tester,
  ) async {
    final now = DateTime(2026, 8, 30);
    final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
      'engine_rpm': _sample('engine_rpm', 3200, 'rpm', now),
      'vehicle_speed': _sample('vehicle_speed', 88, 'km/h', now),
      'coolant_temperature': _sample('coolant_temperature', 96, '°C', now),
      'engine_load': _sample('engine_load', 48, '%', now),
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
              Widget buildItem(DashboardItem item) {
                return registry.build(
                  context,
                  DashboardWidgetContext(
                    item: item,
                    telemetry: telemetry,
                    historyFor: (_) => const <double>[20, 40, 35, 60, 88],
                    l10n: l10n,
                  ),
                );
              }

              return ListView(
                children: <Widget>[
                  SizedBox(
                    width: 260,
                    height: 36,
                    child: buildItem(
                      const DashboardItem(
                        id: 'horizontal',
                        type: 'horizontal_bar',
                        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                        bindings: <String, String>{'value': 'vehicle_speed'},
                        settings: <String, dynamic>{
                          'min': 0,
                          'max': 240,
                          'showName': true,
                          'showValue': true,
                          'showUnit': true,
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    height: 180,
                    child: buildItem(
                      const DashboardItem(
                        id: 'vertical',
                        type: 'vertical_bar',
                        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                        bindings: <String, String>{'value': 'engine_load'},
                        settings: <String, dynamic>{'min': 0, 'max': 100},
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    height: 120,
                    child: buildItem(
                      const DashboardItem(
                        id: 'chart',
                        type: 'sparkline',
                        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                        bindings: <String, String>{'value': 'vehicle_speed'},
                        settings: <String, dynamic>{
                          'autoScale': true,
                          'showName': true,
                          'showValue': true,
                          'showUnit': true,
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 500,
                    height: 240,
                    child: buildItem(
                      const DashboardItem(
                        id: 'cluster',
                        type: 'composite_gauge',
                        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                        bindings: <String, String>{
                          'rpm': 'engine_rpm',
                          'speed': 'vehicle_speed',
                          'coolant': 'coolant_temperature',
                          'load': 'engine_load',
                        },
                        settings: <String, dynamic>{'template': 'classic_quad'},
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

    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.text('88 km/h'), findsWidgets);
  });

  testWidgets('renders every cluster template and centered numeric value', (
    tester,
  ) async {
    final now = DateTime(2026, 8, 30);
    final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
      'engine_rpm': _sample('engine_rpm', 3200, 'rpm', now),
      'vehicle_speed': _sample('vehicle_speed', 88, 'km/h', now),
      'coolant_temperature': _sample('coolant_temperature', 96, '°C', now),
      'engine_load': _sample('engine_load', 48, '%', now),
      'battery_voltage': _sample('battery_voltage', 12.4, 'V', now),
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
              Widget buildItem(DashboardItem item) {
                return registry.build(
                  context,
                  DashboardWidgetContext(
                    item: item,
                    telemetry: telemetry,
                    historyFor: (_) => const <double>[20, 40, 35, 60, 88],
                    l10n: l10n,
                  ),
                );
              }

              return ListView(
                children: <Widget>[
                  for (final template in <String>[
                    'classic_quad',
                    'audi_sport',
                    'twin_dial',
                    'digital_dash',
                  ])
                    SizedBox(
                      width: 500,
                      height: 240,
                      child: buildItem(
                        DashboardItem(
                          id: 'cluster-$template',
                          type: 'composite_gauge',
                          rect: const DashboardRect(x: 0, y: 0, w: 1, h: 1),
                          bindings: const <String, String>{
                            'rpm': 'engine_rpm',
                            'speed': 'vehicle_speed',
                            'coolant': 'coolant_temperature',
                            'load': 'engine_load',
                            'center': 'battery_voltage',
                          },
                          settings: <String, dynamic>{'template': template},
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 120,
                    height: 80,
                    child: buildItem(
                      const DashboardItem(
                        id: 'numeric-centered',
                        type: 'numeric_value',
                        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                        bindings: <String, String>{'value': 'vehicle_speed'},
                        settings: <String, dynamic>{
                          'min': 0,
                          'max': 240,
                          'align': 'center',
                        },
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

    expect(tester.takeException(), isNull);
    expect(find.text('88'), findsWidgets);
  });

  testWidgets(
    'classic_quad center slot never mixes speed value with configured voltage unit when center sample is missing',
    (tester) async {
      final now = DateTime(2026, 8, 30);
      final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
        'engine_rpm': _sample('engine_rpm', 3200, 'rpm', now),
        'vehicle_speed': _sample('vehicle_speed', 88, 'km/h', now),
        'coolant_temperature': _sample('coolant_temperature', 96, '°C', now),
        'engine_load': _sample('engine_load', 48, '%', now),
        // battery_voltage intentionally absent
      });
      const registry = DashboardWidgetRegistry();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 500,
              height: 240,
              child: Builder(
                builder: (context) => registry.build(
                  context,
                  DashboardWidgetContext(
                    item: const DashboardItem(
                      id: 'cluster-missing-center',
                      type: 'composite_gauge',
                      rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
                      bindings: <String, String>{
                        'rpm': 'engine_rpm',
                        'speed': 'vehicle_speed',
                        'coolant': 'coolant_temperature',
                        'load': 'engine_load',
                        'center': 'battery_voltage',
                      },
                      settings: <String, dynamic>{
                        'template': 'classic_quad',
                        'slots': <String, dynamic>{
                          'center': <String, dynamic>{'unit': 'V'},
                        },
                      },
                    ),
                    telemetry: telemetry,
                    historyFor: (_) => const <double>[],
                    l10n: AppLocalizations.of(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('--'), findsOneWidget);
      expect(find.text('V'), findsOneWidget);
      // Speed dial shows 88 once; center slot must NOT show 88 with V.
      expect(find.text('88'), findsOneWidget);
    },
  );

  testWidgets(
    'progress bar auto-orients by dimensions and keeps label visible on vertical bars',
    (tester) async {
      final now = DateTime(2026, 8, 30);
      final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
        'engine_load': _sample('engine_load', 48, '%', now),
      });
      const registry = DashboardWidgetRegistry();
      const barItem = DashboardItem(
        id: 'auto-bar',
        type: 'horizontal_bar',
        rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
        bindings: <String, String>{'value': 'engine_load'},
        settings: <String, dynamic>{
          'min': 0,
          'max': 100,
          'showName': true,
          'showValue': true,
          'showUnit': true,
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 80,
                  height: 110,
                  child: Builder(
                    builder: (context) => registry.build(
                      context,
                      DashboardWidgetContext(
                        item: barItem,
                        telemetry: telemetry,
                        historyFor: (_) => const <double>[],
                        l10n: AppLocalizations.of(context),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 220,
                  height: 44,
                  child: Builder(
                    builder: (context) => registry.build(
                      context,
                      DashboardWidgetContext(
                        item: barItem,
                        telemetry: telemetry,
                        historyFor: (_) => const <double>[],
                        l10n: AppLocalizations.of(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      // Both tall compact vertical bar and horizontal bar display the label.
      expect(find.text('Engine load'), findsNWidgets(2));
      expect(find.text('48 %'), findsNWidgets(2));
    },
  );
}

TelemetrySample _sample(
  String id,
  double value,
  String unit,
  DateTime timestamp,
) {
  return TelemetrySample(
    signalId: id,
    value: value,
    unit: unit,
    timestamp: timestamp,
    source: SignalSource.simulator,
    quality: SignalQuality.good,
    sequence: 1,
  );
}
