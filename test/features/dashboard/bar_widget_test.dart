import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/painters/bar_painter.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/bar_widget.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  DashboardWidgetContext buildContext({
    String? barOrientation,
    bool showTicks = true,
  }) {
    final now = DateTime(2026, 1, 1);
    return DashboardWidgetContext(
      item: DashboardItem(
        id: 'bar-1',
        type: 'horizontal_bar',
        rect: const DashboardRect(x: 0, y: 0, w: 6, h: 16),
        bindings: const <String, String>{'value': 'coolant_temperature'},
        settings: <String, dynamic>{
          if (barOrientation != null) 'barOrientation': barOrientation,
          'showTicks': showTicks,
          'showName': true,
          'showValue': true,
          'showUnit': true,
        },
      ),
      telemetry: TelemetrySnapshot(<String, TelemetrySample>{
        'coolant_temperature': TelemetrySample(
          signalId: 'coolant_temperature',
          value: 92,
          unit: '°C',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
      }),
      historyFor: (_) => const <double>[],
      l10n: lookupAppLocalizations(const Locale('en')),
    );
  }

  testWidgets(
    'narrow vertical bar renders vertical rotated label, value, and ticks without overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 36,
                height: 120,
                child: BarWidget(contextData: buildContext()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Coolant temperature'), findsOneWidget);
      expect(find.text('92 °C'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RotatedBox && w.quarterTurns == 3,
        ),
        findsWidgets,
      );

      final customPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BarWidget),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is BarPainter,
          ),
        ),
      );
      final painter = customPaint.painter! as BarPainter;
      expect(painter.vertical, isTrue);
      expect(painter.showTicks, isTrue);
    },
  );

  testWidgets(
    'compact horizontal bar renders full label, value, and ticks without overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                height: 26,
                child: BarWidget(contextData: buildContext()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Coolant temperature'), findsOneWidget);
      expect(find.text('92 °C'), findsOneWidget);

      final customPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BarWidget),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is BarPainter,
          ),
        ),
      );
      final painter = customPaint.painter! as BarPainter;
      expect(painter.vertical, isFalse);
      expect(painter.showTicks, isTrue);
    },
  );

  testWidgets(
    'wide vertical bar places rotated label on side, keeps bar sleek, and shows intermediate scale values',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 120,
                height: 180,
                child: BarWidget(contextData: buildContext()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Coolant temperature'), findsOneWidget);
      expect(find.text('92 °C'), findsOneWidget);
      // Intermediate scale value for coolant_temperature (-40..130 => midpoint 45).
      expect(find.text('45'), findsOneWidget);

      final customPaint = find.descendant(
        of: find.byType(BarWidget),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is BarPainter,
        ),
      );
      final barSize = tester.getSize(customPaint);
      expect(barSize.width, lessThanOrEqualTo(24.0));
      expect(
        find.byWidgetPredicate((w) => w is RotatedBox && w.quarterTurns == 3),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tall horizontal bar renders intermediate scale values without overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                height: 90,
                child: BarWidget(contextData: buildContext()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('45'), findsOneWidget);
    },
  );
}
