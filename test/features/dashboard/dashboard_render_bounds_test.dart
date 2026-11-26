import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/sparkline_painter.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  for (final entry in <String, List<Size>>{
    'vertical_bar': [
      const Size(40, 65),
      const Size(80, 120),
      const Size(100, 180),
    ],
    'horizontal_bar': [
      const Size(70, 25),
      const Size(100, 48),
      const Size(100, 100),
    ],
    'sparkline': [const Size(120, 100)],
  }.entries) {
    for (final size in entry.value) {
      testWidgets(
        '${entry.key} has nonzero paint bounds at $size with long reading',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: SizedBox.fromSize(
                    size: size,
                    child: Builder(
                      builder: (context) =>
                          const DashboardWidgetRegistry().build(
                            context,
                            DashboardWidgetContext(
                              item: DashboardItem(
                                id: 'test',
                                type: entry.key,
                                rect: const DashboardRect(
                                  x: 0,
                                  y: 0,
                                  w: 1,
                                  h: 1,
                                ),
                                bindings: const {'value': 'engine_rpm'},
                                settings: const {
                                  'min': 0,
                                  'max': 10000,
                                  'unit': 'very-long-custom-unit',
                                  'precision': 6,
                                },
                              ),
                              telemetry: TelemetrySnapshot({
                                'engine_rpm': TelemetrySample(
                                  signalId: 'engine_rpm',
                                  value: 9999.999999,
                                  unit: 'rpm',
                                  timestamp: DateTime(2026, 9, 5),
                                  source: SignalSource.simulator,
                                  quality: SignalQuality.good,
                                  sequence: 0,
                                ),
                              }),
                              historyFor: (_) => [
                                1,
                                double.nan,
                                2,
                                double.infinity,
                                3,
                              ],
                              l10n: AppLocalizations.of(context),
                            ),
                          ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          final paints = find.byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                (w.painter is BarPainter || w.painter is SparklinePainter),
          );
          expect(paints, findsOneWidget);
          final painted = tester.getSize(paints);
          expect(painted.width, greaterThan(0));
          expect(painted.height, greaterThan(0));
          expect(painted.width, lessThanOrEqualTo(size.width));
          expect(painted.height, lessThanOrEqualTo(size.height));
        },
      );
    }
  }
}
