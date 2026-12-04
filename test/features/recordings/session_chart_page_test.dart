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
      expect(find.textContaining('Pinch or drag'), findsNothing);

      // Zoom in and reset.
      await tester.tap(find.byKey(const ValueKey<String>('chart-zoom-in')));
      await tester.pumpAndSettle();
      expect(find.text('1.6x'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('chart-zoom-reset')));
      await tester.pumpAndSettle();
      expect(find.text('1.0x'), findsOneWidget);

      // Toggle second signal without unnecessary normalized-scale banner.
      await tester.tap(find.widgetWithText(FilterChip, 'Vehicle speed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('normalized scale'), findsNothing);

      // Tap curve area to inspect values.
      await tester.tap(find.byKey(const ValueKey<String>('session-chart-gesture')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Engine RPM:'), findsOneWidget);
      expect(find.textContaining('Vehicle speed:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('SessionChartPage adapts side-by-side layout in landscape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final start = DateTime(2026, 1, 1, 9, 0, 0);
    final session = DriveSession(
      id: 'sess-chart-land',
      startedAt: start,
      endedAt: start.add(const Duration(seconds: 45)),
      sourceLabel: 'simulator',
      sampleCount: 4,
    );
    final samples = <TelemetrySample>[
      for (var i = 0; i < 4; i++)
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1000.0 + i * 700,
          unit: 'rpm',
          timestamp: start.add(Duration(seconds: i * 15)),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: i + 1,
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
    expect(
      find.byKey(const ValueKey<String>('session-chart-landscape-row')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('session-chart-gesture')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'splits mixed units into distinct series, hides stale cursor values in outages, and uses onSurface readout text',
    (tester) async {
      final start = DateTime(2026, 1, 1, 9, 0, 0);
      final session = DriveSession(
        id: 'sess-chart-outage',
        startedAt: start,
        endedAt: start.add(const Duration(seconds: 60)),
        sourceLabel: 'obd',
        sampleCount: 5,
      );
      final samples = <TelemetrySample>[
        TelemetrySample(
          signalId: 'coolant_temperature',
          value: 80,
          unit: '°C',
          timestamp: start,
          source: SignalSource.obd,
          quality: SignalQuality.good,
          sequence: 1,
        ),
        TelemetrySample(
          signalId: 'coolant_temperature',
          value: null,
          unit: '°C',
          timestamp: start.add(const Duration(seconds: 30)),
          source: SignalSource.obd,
          quality: SignalQuality.timeout,
          sequence: 2,
        ),
        TelemetrySample(
          signalId: 'coolant_temperature',
          value: 176,
          unit: '°F',
          timestamp: start.add(const Duration(seconds: 60)),
          source: SignalSource.obd,
          quality: SignalQuality.good,
          sequence: 3,
        ),
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1200,
          unit: 'rpm',
          timestamp: start,
          source: SignalSource.obd,
          quality: SignalQuality.good,
          sequence: 4,
        ),
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1500,
          unit: 'rpm',
          timestamp: start.add(const Duration(seconds: 60)),
          source: SignalSource.obd,
          quality: SignalQuality.good,
          sequence: 5,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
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

      // Unit change creates distinct labeled series chips.
      expect(
        find.widgetWithText(FilterChip, 'Coolant temperature (°C)'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilterChip, 'Coolant temperature (°F)'),
        findsOneWidget,
      );

      // Tapping midpoint (30s away from endpoints across >15s gap) shows `--`
      // instead of a stale reading, rendered with onSurface contrast.
      await tester.tap(find.byKey(const ValueKey<String>('session-chart-gesture')));
      await tester.pumpAndSettle();
      final readout = find.text('Coolant temperature (°C): --');
      expect(readout, findsOneWidget);
      final theme = Theme.of(tester.element(readout));
      expect(
        tester.widget<Text>(readout).style?.color,
        theme.colorScheme.onSurface,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
