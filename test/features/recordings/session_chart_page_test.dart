import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/recordings/session_chart_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'SessionChartPage renders curves, zooms, toggles signals, and inspects points',
    (tester) async {
      final start = DateTime(2026, 1, 1, 9, 0, 0);
      final session = DriveSession(
        id: 'sess-chart-1',
        startedAt: start,
        endedAt: start.add(const Duration(seconds: 60)),
        sourceLabel: 'simulator',
        sampleCount: 6,
      );
      final samples = <TelemetrySample>[
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1000,
          unit: 'rpm',
          timestamp: start,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 2500,
          unit: 'rpm',
          timestamp: start.add(const Duration(seconds: 30)),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 2,
        ),
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 4200,
          unit: 'rpm',
          timestamp: start.add(const Duration(seconds: 60)),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 3,
        ),
        TelemetrySample(
          signalId: 'vehicle_speed',
          value: 20,
          unit: 'km/h',
          timestamp: start,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 4,
        ),
        TelemetrySample(
          signalId: 'vehicle_speed',
          value: 60,
          unit: 'km/h',
          timestamp: start.add(const Duration(seconds: 30)),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 5,
        ),
        TelemetrySample(
          signalId: 'vehicle_speed',
          value: 95,
          unit: 'km/h',
          timestamp: start.add(const Duration(seconds: 60)),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 6,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SessionChartPage(
            session: session,
            samplesFuture: Future<List<TelemetrySample>>.value(samples),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1.0x'), findsOneWidget);

      // Zoom in and reset.
      await tester.tap(find.byKey(const ValueKey<String>('chart-zoom-in')));
      await tester.pumpAndSettle();
      expect(find.text('1.6x'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('chart-zoom-reset')));
      await tester.pumpAndSettle();
      expect(find.text('1.0x'), findsOneWidget);

      // Toggle second signal to show normalized multi-signal hint.
      await tester.tap(find.widgetWithText(FilterChip, 'Vehicle speed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('normalized scale'), findsOneWidget);

      // Tap curve area to inspect values.
      await tester.tap(find.byKey(const ValueKey<String>('session-chart-gesture')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Engine RPM:'), findsOneWidget);
      expect(find.textContaining('Vehicle speed:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
