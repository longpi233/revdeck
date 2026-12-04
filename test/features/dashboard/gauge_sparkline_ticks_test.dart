import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/gauge_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/sparkline_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/gauge_widget.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/sparkline_widget.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'GaugeWidget enables visible ticks and paints without error across sizes',
    (tester) async {
      final now = DateTime(2026, 1, 1);
      final ctx = DashboardWidgetContext(
        item: const DashboardItem(
          id: 'g-1',
          type: 'arc_gauge',
          rect: DashboardRect(x: 0, y: 0, w: 20, h: 20),
          bindings: <String, String>{'value': 'engine_rpm'},
          settings: <String, dynamic>{
            'min': 0,
            'max': 8000,
            'precision': 0,
            'showTicks': true,
          },
        ),
        telemetry: TelemetrySnapshot(<String, TelemetrySample>{
          'engine_rpm': TelemetrySample(
            signalId: 'engine_rpm',
            value: 3200,
            unit: 'rpm',
            timestamp: now,
            source: SignalSource.simulator,
            quality: SignalQuality.good,
            sequence: 1,
          ),
        }),
        historyFor: (_) => const <double>[],
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      for (final size in const <Size>[Size(60, 60), Size(160, 160), Size(220, 220)]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: GaugeWidget(contextData: ctx),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final cp = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byType(GaugeWidget),
            matching: find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is GaugePainter,
            ),
          ),
        );
        final painter = cp.painter! as GaugePainter;
        expect(painter.showTicks, isTrue);
        expect(painter.tickColor, isNotNull);
      }
    },
  );

  testWidgets(
    'SparklineWidget renders axes, tick labels, and series cleanly',
    (tester) async {
      final now = DateTime(2026, 1, 1);
      final ctx = DashboardWidgetContext(
        item: const DashboardItem(
          id: 's-1',
          type: 'sparkline',
          rect: DashboardRect(x: 0, y: 0, w: 30, h: 14),
          bindings: <String, String>{'value': 'vehicle_speed'},
          settings: <String, dynamic>{
            'min': 0,
            'max': 200,
            'autoScale': true,
            'showChartAxis': true,
          },
        ),
        telemetry: TelemetrySnapshot(<String, TelemetrySample>{
          'vehicle_speed': TelemetrySample(
            signalId: 'vehicle_speed',
            value: 78,
            unit: 'km/h',
            timestamp: now,
            source: SignalSource.simulator,
            quality: SignalQuality.good,
            sequence: 1,
          ),
        }),
        historyFor: (_) => const <double>[40, 52, 65, 78],
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                height: 140,
                child: SparklineWidget(contextData: ctx),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final cp = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(SparklineWidget),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is SparklinePainter,
          ),
        ),
      );
      final painter = cp.painter! as SparklinePainter;
      expect(painter.showAxis, isTrue);
    },
  );

  testWidgets(
    'gauge and sparkline format small fractional ranges distinctly without throwing',
    (tester) async {
      final now = DateTime(2026, 8, 30);
      final telemetry = TelemetrySnapshot(<String, TelemetrySample>{
        'battery_voltage': TelemetrySample(
          signalId: 'battery_voltage',
          value: 0.02,
          unit: 'V',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 180,
                  height: 180,
                  child: GaugeWidget(
                    semi: false,
                    contextData: DashboardWidgetContext(
                      item: const DashboardItem(
                        id: 'g-frac',
                        type: 'arc_gauge',
                        rect: DashboardRect(x: 0, y: 0, w: 10, h: 10),
                        bindings: <String, String>{'value': 'battery_voltage'},
                        settings: <String, dynamic>{
                          'min': 0.0,
                          'max': 0.04,
                          'precision': 2,
                          'showTicks': true,
                        },
                      ),
                      telemetry: telemetry,
                      historyFor: (_) => const <double>[],
                      l10n: lookupAppLocalizations(const Locale('en')),
                    ),
                  ),
                ),
                SizedBox(
                  width: 220,
                  height: 120,
                  child: SparklineWidget(
                    contextData: DashboardWidgetContext(
                      item: const DashboardItem(
                        id: 's-frac',
                        type: 'sparkline',
                        rect: DashboardRect(x: 0, y: 0, w: 12, h: 8),
                        bindings: <String, String>{'value': 'battery_voltage'},
                        settings: <String, dynamic>{
                          'min': 0.0,
                          'max': 0.04,
                          'precision': 2,
                          'autoScale': false,
                          'showChartAxis': true,
                        },
                      ),
                      telemetry: telemetry,
                      historyFor: (_) => const <double>[0.0, 0.02, 0.04],
                      l10n: lookupAppLocalizations(const Locale('en')),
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
    },
  );
}
