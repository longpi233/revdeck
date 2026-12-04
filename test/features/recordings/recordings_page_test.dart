import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/recordings/recordings_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

const _files = MethodChannel('obd_dashboard/files');
const _raw = 'vehicle-identifier';

void main() {
  testWidgets('shows source badges and opens a session summary from its card', (
    tester,
  ) async {
    await _openPage(tester);
    expect(find.widgetWithText(Chip, 'OBD'), findsNWidgets(2));
    expect(find.widgetWithText(Chip, 'Simulator'), findsOneWidget);
    expect(find.textContaining('00:01:30 · 2 samples'), findsOneWidget);

    await tester.tap(find.widgetWithText(Chip, 'OBD').first);
    await tester.pumpAndSettle();

    expect(find.text('Session summary'), findsOneWidget);
    expect(find.text('ELM327'), findsOneWidget);
    expect(find.text('Trip duration · 00:01:30'), findsOneWidget);
    expect(find.text('2 usable samples'), findsOneWidget);
    expect(find.text('Min 1,000 · Avg 1,500 · Max 2,000 rpm'), findsOneWidget);
  });

  testWidgets('saves redacted CSV and copies JSON with raw data on opt-in', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fixture = await _openPage(tester);
    final messenger = tester.binding.defaultBinaryMessenger;
    final saves = <MethodCall>[];
    final copies = _captureClipboard(tester);
    messenger.setMockMethodCallHandler(_files, (call) async {
      saves.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_files, null));

    await _openExport(tester, 'CSV');
    expect(find.text('Export privacy'), findsOneWidget);
    expect(find.textContaining('vehicle identifiers'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    await tester.tap(find.text('Save to file'));
    await tester.pumpAndSettle();

    final save = saves.single;
    expect(save.method, 'saveTextFile');
    expect(
      save.arguments['suggestedName'],
      'drive-session-${fixture.latest}.csv',
    );
    expect(save.arguments['mimeType'], 'text/csv');
    expect(save.arguments['content'], contains('engine_rpm'));
    expect(save.arguments['content'], isNot(contains('raw_response')));
    expect(save.arguments['content'], isNot(contains(_raw)));
    expect(copies, isEmpty);
    expect(find.text('Session saved to file.'), findsOneWidget);

    await _openExport(tester, 'JSON');
    await tester.tap(find.text('Redact raw diagnostic data and adapter name'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    await tester.tap(find.text('Copy to clipboard'));
    await tester.pumpAndSettle();

    final copied = jsonDecode(copies.single) as Map<String, dynamic>;
    expect(copied['redacted'], isFalse);
    expect((copied['samples'] as List).first['rawResponse'], _raw);
    expect(saves, hasLength(1));
  });

  testWidgets('save cancellation leaves the clipboard untouched', (
    tester,
  ) async {
    await _openPage(tester);
    final messenger = tester.binding.defaultBinaryMessenger;
    final copies = _captureClipboard(tester);
    messenger.setMockMethodCallHandler(_files, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(_files, null));

    await _openExport(tester, 'JSON');
    await tester.tap(find.text('Save to file'));
    await tester.pumpAndSettle();
    expect(copies, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('signal selector adds and removes recorded signals via picker', (
    tester,
  ) async {
    await _openPage(tester);
    expect(find.textContaining('Recorded signals'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RecordingsPage)),
    );
    final controller = container.read(recordingControllerProvider);
    expect(controller.recordAllSignals, isTrue);

    await tester.tap(find.byKey(const ValueKey<String>('recordings-add-signal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('signal-picker-search')), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Engine RPM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add (1)'));
    await tester.pumpAndSettle();

    expect(controller.recordAllSignals, isFalse);
    expect(controller.isSignalSelected('engine_rpm'), isTrue);
    expect(controller.isSignalSelected('vehicle_speed'), isFalse);
    expect(find.widgetWithText(InputChip, 'Engine RPM'), findsOneWidget);

    final allSignalsBtn = find.widgetWithText(TextButton, 'All signals');
    await tester.ensureVisible(allSignalsBtn);
    await tester.pumpAndSettle();
    await tester.tap(allSignalsBtn);
    await tester.pumpAndSettle();
    expect(controller.recordAllSignals, isTrue);
  });

  testWidgets('missing file channel falls back to a redacted clipboard copy', (
    tester,
  ) async {
    await _openPage(tester);
    final messenger = tester.binding.defaultBinaryMessenger;
    final copies = _captureClipboard(tester);
    messenger.setMockMethodCallHandler(
      _files,
      (_) async => throw MissingPluginException(),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(_files, null));

    await _openExport(tester, 'JSON');
    await tester.tap(find.text('Save to file'));
    await tester.pumpAndSettle();
    expect(copies.single, isNot(contains(_raw)));
    expect(jsonDecode(copies.single)['redacted'], isTrue);
    expect(
      find.text('File saving is unavailable. Session copied to clipboard.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'unredacted save failure never copies raw telemetry onto the clipboard',
    (tester) async {
      await _openPage(tester);
      final messenger = tester.binding.defaultBinaryMessenger;
      final copies = _captureClipboard(tester);
      messenger.setMockMethodCallHandler(
        _files,
        (_) async => throw MissingPluginException(),
      );
      addTearDown(() => messenger.setMockMethodCallHandler(_files, null));

      await _openExport(tester, 'JSON');
      await tester.tap(
        find.text('Redact raw diagnostic data and adapter name'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save to file'));
      await tester.pumpAndSettle();
      expect(copies, isEmpty);
      expect(find.text('Could not export the session.'), findsOneWidget);
    },
  );

  for (final (locale, cleanup, simulator, older) in [
    (
      const Locale('en'),
      'Storage & cleanup',
      'Delete simulator sessions',
      'Clear older than 30 days',
    ),
    (const Locale('zh'), '存储与清理', '删除模拟器行程', '清理 30 天前的行程'),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      '存储与清理',
      '删除模拟器行程',
      '清理 30 天前的行程',
    ),
  ]) {
    testWidgets('confirms both cleanup actions in ${locale.toLanguageTag()}', (
      tester,
    ) async {
      final fixture = await _openPage(tester, locale: locale);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(RecordingsPage)),
      );

      Future<void> selectCleanup(String label) async {
        await tester.tap(find.byTooltip(cleanup));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await selectCleanup(simulator);
      expect(find.text(l10n.sessionDeleteSimulatorConfirm), findsOneWidget);
      await tester.tap(find.text(l10n.cancel));
      await tester.pumpAndSettle();
      expect(await fixture.ids(), {
        fixture.latest,
        fixture.simulator,
        fixture.old,
      });

      await selectCleanup(simulator);
      await tester.tap(find.widgetWithText(FilledButton, l10n.deleteAction));
      await tester.pumpAndSettle();
      expect(await fixture.ids(), {fixture.latest, fixture.old});
      expect(
        find.widgetWithText(Chip, l10n.recordingSourceSimulator),
        findsNothing,
      );

      await selectCleanup(older);
      expect(find.text(l10n.sessionDeleteOlderConfirm), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l10n.deleteAction));
      await tester.pumpAndSettle();
      expect(await fixture.ids(), {fixture.latest});
      expect(
        find.widgetWithText(Chip, l10n.recordingSourceObd),
        findsOneWidget,
      );
    });
  }

  testWidgets('recordings page uses two-pane layout cleanly in landscape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _openPage(tester);
    expect(
      find.byKey(const ValueKey<String>('recordings-landscape-row')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('recordings-add-signal')), findsOneWidget);
    expect(find.widgetWithText(Chip, 'OBD'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _openExport(WidgetTester tester, String format) async {
  await tester.tap(find.byType(PopupMenuButton<String>).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Export data ($format)'));
  await tester.pumpAndSettle();
}

List<String> _captureClipboard(WidgetTester tester) {
  final copies = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copies.add(call.arguments['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copies;
}

Future<_Fixture> _openPage(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
}) async {
  final database = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(database.close);
  final now = DateTime.now();
  final start = now.subtract(const Duration(hours: 1));
  final latest = await database.createDriveSession(
    start,
    sourceLabel: 'obd',
    adapterName: 'ELM327',
  );
  final simulator = await database.createDriveSession(
    now.subtract(const Duration(days: 2)),
    sourceLabel: 'simulator',
  );
  final old = await database.createDriveSession(
    now.subtract(const Duration(days: 45)),
    sourceLabel: 'obd',
  );
  await database.appendTelemetrySamples(latest, [
    for (final i in [1, 2])
      TelemetrySample(
        signalId: 'engine_rpm',
        value: i * 1000.0,
        unit: 'rpm',
        timestamp: start.add(Duration(seconds: i)),
        source: SignalSource.obd,
        quality: SignalQuality.good,
        rawResponse: _raw,
        sequence: i,
      ),
  ]);
  for (final id in [latest, simulator, old]) {
    await database.finishDriveSession(
      id,
      start.add(const Duration(seconds: 90)),
    );
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: RecordingsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Fixture(database, latest, simulator, old);
}

class _Fixture {
  const _Fixture(this.database, this.latest, this.simulator, this.old);

  final AppDatabase database;
  final String latest;
  final String simulator;
  final String old;

  Future<Set<String>> ids() async =>
      (await database.listDriveSessions()).map((session) => session.id).toSet();
}
