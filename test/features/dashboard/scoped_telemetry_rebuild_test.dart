import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/canvas/dashboard_page_canvas.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'updating one signal only rebuilds widgets bound to that signal',
    (tester) async {
      final source = _ManualTelemetrySource();
      final telemetry = TelemetryController(source);
      addTearDown(telemetry.dispose);
      addTearDown(source.dispose);

      final buildCounts = <String, int>{};
      final registry = DashboardWidgetRegistry(
        customBuilders: <String, DashboardWidgetBuilder>{
          'counting_gauge': (context, widgetContext) {
            final id = widgetContext.item.id;
            buildCounts[id] = (buildCounts[id] ?? 0) + 1;
            final val = widgetContext.sampleFor('value')?.value;
            return Text('$id:${val?.toStringAsFixed(0) ?? "--"}');
          },
          'counting_label': (context, widgetContext) {
            final id = widgetContext.item.id;
            buildCounts[id] = (buildCounts[id] ?? 0) + 1;
            return Text('static:$id');
          },
        },
      );

      const page = DashboardPage(
        id: 'main',
        name: 'Main',
        order: 0,
        items: <DashboardItem>[
          DashboardItem(
            id: 'rpm-widget',
            type: 'counting_gauge',
            rect: DashboardRect(x: 2, y: 2, w: 20, h: 12),
            bindings: <String, String>{'value': 'engine_rpm'},
          ),
          DashboardItem(
            id: 'speed-widget',
            type: 'counting_gauge',
            rect: DashboardRect(x: 24, y: 2, w: 20, h: 12),
            bindings: <String, String>{'value': 'vehicle_speed'},
          ),
          DashboardItem(
            id: 'static-widget',
            type: 'counting_label',
            rect: DashboardRect(x: 46, y: 2, w: 20, h: 12),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => DashboardPageCanvas(
                page: page,
                policy: const DashboardGridPolicy(),
                telemetry: telemetry,
                registry: registry,
                l10n: AppLocalizations.of(context),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(buildCounts['rpm-widget'], 1);
      expect(buildCounts['speed-widget'], 1);
      expect(buildCounts['static-widget'], 1);

      // Emit 4 updates to engine_rpm ONLY.
      for (final rpm in <double>[1500, 2200, 3100, 4200]) {
        source.emit('engine_rpm', rpm, 'rpm');
        await tester.pump(const Duration(milliseconds: 10));
      }

      expect(find.text('rpm-widget:4200'), findsOneWidget);
      expect(buildCounts['rpm-widget'], 5);
      // Speed widget and static widget must NOT have rebuilt at all!
      expect(buildCounts['speed-widget'], 1);
      expect(buildCounts['static-widget'], 1);
    },
  );

  test(
    'burst of 6 synchronous samples coalesces to a single global notification',
    () async {
      final source = _ManualTelemetrySource();
      final telemetry = TelemetryController(source);
      addTearDown(telemetry.dispose);
      addTearDown(source.dispose);

      var globalNotifications = 0;
      telemetry.addListener(() => globalNotifications++);

      source.emit('engine_rpm', 2000, 'rpm');
      source.emit('vehicle_speed', 60, 'km/h');
      source.emit('coolant_temperature', 90, '°C');
      source.emit('engine_load', 35, '%');
      source.emit('intake_air_temperature', 32, '°C');
      source.emit('battery_voltage', 14.2, 'V');

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(globalNotifications, 1);
      expect(telemetry.snapshot.samples, hasLength(6));
    },
  );
}

class _ManualTelemetrySource implements TelemetrySource {
  final StreamController<TelemetrySample> _controller =
      StreamController<TelemetrySample>.broadcast();
  int _seq = 0;

  void emit(String signalId, double value, String unit) {
    _controller.add(
      TelemetrySample(
        signalId: signalId,
        value: value,
        unit: unit,
        timestamp: DateTime(2026, 11, 19),
        source: SignalSource.simulator,
        quality: SignalQuality.good,
        sequence: _seq++,
      ),
    );
  }

  @override
  Stream<TelemetrySample> get samples => _controller.stream;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() => _controller.close();
}
