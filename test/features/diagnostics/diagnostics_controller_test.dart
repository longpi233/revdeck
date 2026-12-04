import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart' show AppDatabase;
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/data/transport/simulator_elm_transport.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/status_widgets.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_page.dart';
import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  final fixture = DtcRecord(
    code: 'P0420',
    status: 'stored',
    readAt: DateTime(2026),
  );

  test(
    'Riverpod ELM loopback exposes adapter info and saves read codes to Drift',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(database)],
      );
      addTearDown(container.dispose);
      container
          .read(selectedObdDeviceProvider.notifier)
          .state = const TransportDevice(
        id: 'loopback',
        name: 'Loopback',
        type: TransportType.simulator,
      );
      final controller = container.read(diagnosticsControllerProvider);
      expect(controller.status, DiagnosticsReadStatus.disconnected);
      expect(controller.canRead, isFalse);
      await container.read(connectionControllerProvider).connect();
      expect(controller.status, DiagnosticsReadStatus.idle);
      expect(controller.adapterInfo?.detectedProtocol, contains('CAN 11/500'));
      await controller.readDtcs();
      expect(controller.status, DiagnosticsReadStatus.loaded);
      expect(controller.records, hasLength(5));
      final stored = await database.select(database.dtcRecords).get();
      expect(
        stored.map((r) => (r.code, r.status)),
        controller.records.map((r) => (r.code, r.status)),
      );
      expect(stored.map((r) => r.readAt).toSet(), hasLength(1));
      expect(stored.map((r) => r.sessionId), everyElement(isNull));

      await container.read(connectionControllerProvider).disconnect();
      expect(controller.status, DiagnosticsReadStatus.disconnected);
      expect(controller.adapterInfo, isNull);
      expect(controller.records, isEmpty);
      expect(await database.select(database.dtcRecords).get(), hasLength(5));
    },
  );

  test(
    'ordinary simulator supplies deterministic fixtures or an empty result',
    () async {
      final source = SimulatorTelemetrySource();
      addTearDown(source.dispose);
      expect(await source.readDtcs(), isEmpty);
      final simulator = SimulatorTelemetrySource(dtcFixtures: [fixture]);
      addTearDown(simulator.dispose);
      final records = await simulator.readDtcs();
      expect(records.single.code, fixture.code);
      expect(records.single.status, fixture.status);
      expect(records.single.readAt, isNot(fixture.readAt));
    },
  );

  test(
    'unsupported sources and unsupported ELM modes have explicit status',
    () async {
      final (unsupported, _, disposeUnsupported) = _controller(_Source());
      addTearDown(disposeUnsupported);
      await unsupported.readDtcs();
      expect(unsupported.status, DiagnosticsReadStatus.unsupported);
      expect(unsupported.canRead, isFalse);

      final source = ObdTelemetrySource(
        engine: Elm327ProtocolEngine(
          SimulatorElmConnection(
            replyOverrides: {
              '03': ['?'],
              '07': ['7F0712'],
              '0A': ['?'],
            },
          ),
        ),
      );
      final (diagnostics, connection, dispose) = _controller(source);
      addTearDown(dispose);
      await connection.connect();
      await diagnostics.readDtcs();
      expect(diagnostics.status, DiagnosticsReadStatus.unsupported);
      expect(diagnostics.error, isA<UnsupportedError>());
    },
  );

  test(
    'read and persistence failures are surfaced and the scan can retry',
    () async {
      final source = _DtcSource();
      var failSave = true;
      final (controller, connection, dispose) = _controller(
        source,
        persist: (codes) async {
          if (failSave) throw StateError('disk failure');
        },
      );
      addTearDown(dispose);
      await connection.connect();
      Future<void> scan(FutureOr<List<DtcRecord>> Function() result) async {
        source.result = result;
        await controller.readDtcs();
      }

      await scan(() => throw const FormatException('bad frame'));
      expect(controller.status, DiagnosticsReadStatus.error);
      expect(controller.error, isA<FormatException>());
      await scan(() => [fixture]);
      expect(controller.status, DiagnosticsReadStatus.loaded);
      expect(controller.records, [fixture]);
      expect(controller.persistError, isA<StateError>());
      expect(controller.error, isNull);
      failSave = false;
      await scan(() => []);
      expect(controller.status, DiagnosticsReadStatus.empty);
      expect(controller.persistError, isNull);
      expect(controller.error, isNull);
    },
  );

  test('disconnect invalidates in-flight results before persistence', () async {
    final gate = Completer<List<DtcRecord>>();
    final source = _DtcSource()..result = () => gate.future;
    var writes = 0;
    final (controller, connection, dispose) = _controller(
      source,
      persist: (_) async {
        writes++;
      },
    );
    addTearDown(dispose);
    await connection.connect();
    final scan = controller.readDtcs();
    expect(controller.status, DiagnosticsReadStatus.reading);
    await controller.readDtcs();
    expect(source.reads, 1);
    await connection.disconnect();
    await connection.connect();
    gate.complete([fixture]);
    await scan;
    expect(controller.status, DiagnosticsReadStatus.idle);
    expect(controller.records, isEmpty);
    expect(writes, 0);
  });

  test('all safety gates block and append sanitized audit outcomes', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final source = _DtcSource();
    final (controller, connection, dispose) = _controller(
      source,
      auditDatabase: database,
    );
    addTearDown(dispose);
    await connection.connect();
    for (final (stationary, warning, locked, speed, reason) in [
      (true, true, true, 0.0, 'drivingLocked'),
      (true, true, false, 1.01, 'moving'),
      (false, true, false, 0.0, 'confirmations'),
      (true, false, false, null, 'confirmations'),
    ]) {
      expect(
        await controller.clearDtcs(
          confirmedStationary: stationary,
          confirmedWarning: warning,
          drivingModeLocked: locked,
          vehicleSpeedKmh: speed,
        ),
        isFalse,
      );
      final newest = controller.auditEvents.first;
      expect(newest.message, 'blocked');
      expect(jsonDecode(newest.metadataJson!), containsPair('reason', reason));
    }
    expect(controller.auditEvents, hasLength(4));
    expect(source.clears, 0);
  });

  test(
    'live safety is rechecked and a rejected clear keeps raw errors out of the audit',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final source = _DtcSource()
        ..clearResult = () =>
            throw StateError('VIN TESTVIN and MAC AA:BB:CC:DD:EE:FF');
      final connection = ConnectionController(source);
      addTearDown(connection.dispose);
      var locked = false;
      final controller = DiagnosticsController(
        source,
        connection,
        persist: database.insertDtcRead,
        auditDatabase: database,
        isDrivingModeLocked: () => locked,
      );
      addTearDown(controller.dispose);
      await connection.connect();
      Future<bool> clear() => controller.clearDtcs(
        confirmedStationary: true,
        confirmedWarning: true,
        drivingModeLocked: false,
        vehicleSpeedKmh: 1,
      );
      final queued = clear();
      locked = true;
      expect(await queued, isFalse);
      expect(controller.auditEvents.single.message, 'blocked');
      expect(source.clears, 0);

      locked = false;
      expect(await clear(), isFalse);
      expect(source.clears, 1);
      expect(controller.auditEvents.first.message, 'failed');
      final audit = controller.auditEvents.first.metadataJson!;
      expect(jsonDecode(audit), containsPair('reason', 'clearUnconfirmed'));
      expect(audit, isNot(contains('TESTVIN')));
      expect(audit, isNot(contains('AA:BB')));
    },
  );

  test(
    'clear audit survives a failed refresh and SQLite rejects mutation',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final source = _DtcSource()
        ..result = () => throw StateError('read failed');
      final (controller, connection, dispose) = _controller(
        source,
        auditDatabase: database,
      );
      addTearDown(dispose);
      await connection.connect();
      expect(
        await controller.clearDtcs(
          confirmedStationary: true,
          confirmedWarning: true,
          drivingModeLocked: false,
          vehicleSpeedKmh: null,
        ),
        isTrue,
      );
      expect(controller.status, DiagnosticsReadStatus.error);
      final history = await database.listAuditEvents(
        action: DiagnosticsController.clearAuditAction,
      );
      expect(history.single.message, 'success');
      expect(history.single.timestamp, isA<DateTime>());
      expect(
        jsonDecode(history.single.metadataJson!),
        containsPair('reason', 'refreshFailed'),
      );
      for (final sql in [
        "UPDATE audit_events SET message = 'changed'",
        'DELETE FROM audit_events',
        "INSERT OR REPLACE INTO audit_events (id, event_type, message, timestamp) "
            "VALUES (${history.single.id}, 'dtc_clear', 'replaced', 0)",
      ]) {
        await expectLater(
          database.customStatement(sql),
          throwsA(
            predicate<Object>(
              (error) =>
                  error.toString().contains('Audit events are append-only'),
            ),
          ),
        );
      }
      expect(await database.listAuditEvents(limit: 1), history);
      expect(await database.listAuditEvents(action: 'other'), isEmpty);
    },
  );

  test(
    'a failing attempt insert blocks clear even when audit reads succeed',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final source = _DtcSource();
      final (controller, connection, dispose) = _controller(
        source,
        auditDatabase: database,
      );
      addTearDown(dispose);
      await connection.connect();
      Future<bool> clear() => controller.clearDtcs(
        confirmedStationary: true,
        confirmedWarning: true,
        drivingModeLocked: false,
        vehicleSpeedKmh: 0,
      );
      await database.customStatement("""
      CREATE TRIGGER fail_clear_attempt BEFORE INSERT ON audit_events
      WHEN NEW.event_type = 'dtc_clear_attempt'
      BEGIN SELECT RAISE(ABORT, 'cannot write audit'); END
    """);
      expect(await clear(), isFalse);
      expect(source.clears, 0);
      expect(controller.auditUnavailable, isTrue);
      await database.customStatement('DROP TRIGGER fail_clear_attempt');
      expect(await clear(), isTrue);
      expect(source.clears, 1);
      expect(controller.auditUnavailable, isFalse);
    },
  );

  test(
    'clear rechecks recording and connection revision inside the send guard',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final source = _DtcSource();
      final connection = ConnectionController(source);
      addTearDown(connection.dispose);
      var recording = false;
      final controller = DiagnosticsController(
        source,
        connection,
        persist: database.insertDtcRead,
        auditDatabase: database,
        isDriveRecordingActive: () => recording,
      );
      addTearDown(controller.dispose);
      await connection.connect();
      Future<bool> clear() => controller.clearDtcs(
        confirmedStationary: true,
        confirmedWarning: true,
        drivingModeLocked: false,
        vehicleSpeedKmh: 0,
      );
      source.beforeClear = () => recording = true;
      expect(await clear(), isFalse);
      expect(
        jsonDecode(controller.auditEvents.first.metadataJson!),
        containsPair('reason', 'recordingActive'),
      );
      expect(source.clears, 0);

      recording = false;
      source.beforeClear = () async {
        await connection.disconnect();
        await connection.connect();
      };
      expect(await clear(), isFalse);
      expect(
        jsonDecode(controller.auditEvents.first.metadataJson!),
        containsPair('reason', 'disconnected'),
      );
      expect(source.clears, 0);
    },
  );

  testWidgets(
    'read and live summary update while a scan temporarily locks clearing',
    (tester) async {
      final gate = Completer<List<DtcRecord>>();
      final source = _DtcSource()..result = () => gate.future;
      addTearDown(source.dispose);
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [
          telemetrySourceOverrideProvider.overrideWith((_) => source),
          diagnosticsControllerProvider.overrideWith(
            (ref) => DiagnosticsController(
              ref.watch(telemetrySourceProvider),
              ref.watch(connectionControllerProvider.notifier),
              persist: (_) async {},
              auditDatabase: database,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(connectionControllerProvider).connect();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    height: 70,
                    child: Builder(
                      builder: (context) => buildLiveDtcSummary(
                        context,
                        DashboardWidgetContext(
                          item: const DashboardItem(
                            id: 'dtc',
                            type: 'dtc_summary',
                            rect: DashboardRect(x: 0, y: 0, w: 2, h: 2),
                          ),
                          telemetry: const TelemetrySnapshot({}),
                          historyFor: (_) => [],
                          l10n: AppLocalizations.of(context),
                        ),
                      ),
                    ),
                  ),
                  const Expanded(child: DiagnosticsPage()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final readButton = find.ancestor(
        of: find.text('Read fault codes'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );
      final clearButton = find.ancestor(
        of: find.text('Clear fault codes'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(clearButton).onPressed, isNotNull);
      expect(
        find.text('Fault codes have not been read yet.'),
        findsNWidgets(2),
      );

      await tester.tap(readButton);
      await tester.pump();
      expect(tester.widget<FilledButton>(readButton).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(clearButton).onPressed, isNull);
      expect(
        find.text('Wait for the current diagnostics operation to finish.'),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      gate.complete([fixture]);
      await tester.pumpAndSettle();
      expect(find.text('P0420'), findsOneWidget);
      expect(find.text('Stored'), findsOneWidget);
      expect(find.text('1 fault code'), findsNWidgets(2));
      expect(tester.widget<OutlinedButton>(clearButton).onPressed, isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'interrupted dtc_clear_attempt without an outcome appears in auditEvents',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.recordAuditEvent(
        eventType: DiagnosticsController.clearAttemptAuditAction,
        message: 'requested',
        metadata: {'outcome': 'requested', 'source': 'obd'},
      );
      final (controller, _, dispose) = _controller(
        _DtcSource(),
        auditDatabase: database,
      );
      addTearDown(dispose);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.auditEvents, hasLength(1));
      expect(
        controller.auditEvents.single.eventType,
        DiagnosticsController.clearAttemptAuditAction,
      );
    },
  );
}

(DiagnosticsController, ConnectionController, Future<void> Function())
_controller(
  TelemetrySource source, {
  Future<void> Function(List<DtcRecord>)? persist,
  AppDatabase? auditDatabase,
}) {
  final connection = ConnectionController(source);
  final controller = DiagnosticsController(
    source,
    connection,
    persist: persist ?? (_) async {},
    auditDatabase: auditDatabase,
  );
  return (
    controller,
    connection,
    () async {
      controller.dispose();
      connection.dispose();
      await source.dispose();
    },
  );
}

class _Source implements TelemetrySource {
  @override
  Stream<TelemetrySample> get samples => const Stream.empty();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class _DtcSource extends _Source implements DtcClearableTelemetrySource {
  FutureOr<List<DtcRecord>> Function() result = () => [];
  FutureOr<void> Function() clearResult = () {};
  FutureOr<void> Function()? beforeClear;
  int reads = 0;
  int clears = 0;

  @override
  Future<List<DtcRecord>> readDtcs() async {
    reads++;
    return result();
  }

  @override
  Future<void> clearDtcs({
    required bool userConfirmed,
    required void Function(double?) beforeSend,
  }) async {
    expect(userConfirmed, isTrue);
    await beforeClear?.call();
    beforeSend(null);
    clears++;
    await clearResult();
  }
}
