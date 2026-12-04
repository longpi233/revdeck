import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart' show AppDatabase;
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_page.dart';
import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'locked and moving states block the dialog, then both confirmations clear and audit',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final source = SimulatorTelemetrySource(
        initialScenario: SimulatorScenario.parked,
        dtcFixtures: [
          for (final (code, status) in [
            ('P0420', 'stored'),
            ('P0301', 'pending'),
            ('P0133', 'permanent'),
          ])
            DtcRecord(code: code, status: status, readAt: DateTime(2026)),
        ],
      );
      addTearDown(source.dispose);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          telemetrySourceOverrideProvider.overrideWith((_) => source),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DiagnosticsPage()),
          ),
        ),
      );
      final clearButton = find.ancestor(
        of: find.text('Clear fault codes'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      bool clearEnabled() =>
          tester.widget<OutlinedButton>(clearButton).onPressed != null;
      expect(clearEnabled(), isFalse);
      expect(
        find.text('Connect to a ready OBD session to clear codes.'),
        findsOneWidget,
      );

      await container.read(connectionControllerProvider).connect();
      final preferences = container.read(appPreferencesControllerProvider);
      preferences.setDrivingModeLocked(true);
      await tester.pumpAndSettle();
      expect(clearEnabled(), isFalse);
      expect(
        find.text(
          'Turn off the driving mode lock when safely parked to clear codes.',
        ),
        findsOneWidget,
      );

      preferences.setDrivingModeLocked(false);
      source.scenario = SimulatorScenario.cruising;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(clearEnabled(), isFalse);
      expect(
        find.text('Stop and safely park the vehicle to clear codes.'),
        findsOneWidget,
      );

      source.scenario = SimulatorScenario.parked;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(clearEnabled(), isTrue);
      await tester.tap(find.text('Read fault codes'));
      await tester.pumpAndSettle();
      expect(find.text('P0420'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Stored'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Pending'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Permanent'), findsOneWidget);
      expect(
        find.textContaining('Powertrain · Auxiliary emissions controls'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Catalyst efficiency below threshold'),
        findsOneWidget,
      );

      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, 'Clear fault codes');
      bool confirmEnabled() =>
          tester.widget<FilledButton>(confirm).onPressed != null;
      final stationary = find.text('Vehicle is safely parked and stationary');
      final warning = find.text(
        'I understand clearing codes does not repair the fault',
      );
      expect(confirmEnabled(), isFalse);
      expect(
        find.textContaining('Clearing codes does not repair the fault.'),
        findsOneWidget,
      );

      await tester.tap(stationary);
      await tester.pumpAndSettle();
      expect(confirmEnabled(), isFalse);
      await tester.tap(stationary);
      await tester.tap(warning);
      await tester.pumpAndSettle();
      expect(confirmEnabled(), isFalse);
      await tester.tap(stationary);
      await tester.pumpAndSettle();
      expect(confirmEnabled(), isTrue);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('P0420'), findsNothing);
      expect(find.text('P0301'), findsNothing);
      expect(find.text('P0133'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Permanent'), findsOneWidget);
      expect(find.text('1 fault code'), findsOneWidget);
      expect(find.text('Audit history'), findsOneWidget);
      expect(find.textContaining('Succeeded ·'), findsOneWidget);
      expect(find.textContaining('2 codes cleared'), findsOneWidget);

      final history = await database.listAuditEvents(
        action: DiagnosticsController.clearAuditAction,
      );
      expect(history.single.message, 'success');
      final attempts = await database.listAuditEvents(
        action: DiagnosticsController.clearAttemptAuditAction,
      );
      expect(attempts.single.message, 'requested');
      expect(jsonDecode(history.single.metadataJson!), {
        'outcome': 'success',
        'source': 'simulator',
        'clearedCount': 2,
        'attemptId': attempts.single.id,
      });
      expect(await database.select(database.dtcRecords).get(), hasLength(4));
      final cards = find.byType(Card);
      expect(cards, findsAtLeastNWidgets(3));
      final firstCardBottom = tester.getBottomLeft(cards.at(0)).dy;
      final secondCardTop = tester.getTopLeft(cards.at(1)).dy;
      expect(secondCardTop - firstCardBottom, greaterThanOrEqualTo(12));
      await tester.pumpWidget(const SizedBox.shrink());
      await source.stop();
    },
  );

  testWidgets(
    'shows decoded DTCs with warning banner on save failure and renders interrupted clear attempt',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.recordAuditEvent(
        eventType: DiagnosticsController.clearAttemptAuditAction,
        message: 'requested',
        metadata: {'outcome': 'requested', 'source': 'obd'},
      );
      final source = SimulatorTelemetrySource(
        initialScenario: SimulatorScenario.parked,
        dtcFixtures: [
          DtcRecord(code: 'P0420', status: 'stored', readAt: DateTime(2026)),
        ],
      );
      addTearDown(source.dispose);
      final connection = ConnectionController(source);
      final controller = DiagnosticsController(
        source,
        connection,
        persist: (_) async => throw StateError('sqlite full'),
        auditDatabase: database,
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          telemetrySourceOverrideProvider.overrideWith((_) => source),
          connectionControllerProvider.overrideWith((_) => connection),
          diagnosticsControllerProvider.overrideWith((_) => controller),
        ],
      );
      addTearDown(container.dispose);

      await connection.connect();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DiagnosticsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Read fault codes'));
      await tester.pumpAndSettle();

      expect(find.text('P0420'), findsOneWidget);
      expect(
        find.text('Fault codes were read, but could not be saved locally.'),
        findsOneWidget,
      );
      expect(find.textContaining('Interrupted (outcome unknown)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await source.stop();
    },
  );
}
