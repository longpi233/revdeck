import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';

void main() {
  testWidgets('disconnect invalidates a pending simulated connection', (
    tester,
  ) async {
    final source = FakeSource();
    final controller = ConnectionController(source);
    addTearDown(controller.dispose);
    final opening = controller.connectSimulator();
    await controller.disconnect();
    await tester.pump(const Duration(seconds: 1));
    await opening;
    expect(source.starts, 0);
    expect(source.stops, 1);
    expect(controller.status, ConnectionStatus.disconnected);
  });
  testWidgets(
    'dispose during handshake prevents late start and notifications',
    (tester) async {
      final source = FakeSource();
      final controller = ConnectionController(source);
      final opening = controller.connectSimulator();
      await tester.pump(const Duration(milliseconds: 350));
      expect(controller.status, ConnectionStatus.handshaking);
      controller.dispose();
      await tester.pump(const Duration(seconds: 1));
      await opening;
      expect(source.starts, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('new connection waits for old start and stop to complete', (
    tester,
  ) async {
    final gate = Completer<void>();
    final source = FakeSource(startGate: gate.future);
    final controller = ConnectionController(source);
    addTearDown(controller.dispose);
    final first = controller.connectSimulator();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(source.starts, 1);
    final closing = controller.disconnect();
    final second = controller.connectSimulator();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(source.events, ['start']);
    gate.complete();
    await tester.pump();
    await Future.wait([first, closing, second]);
    expect(source.events, ['start', 'stop', 'start']);
    expect(controller.status, ConnectionStatus.ready);
  });
  test('late locale load cannot override user choice', () async {
    final store = ControlledLocaleStore();
    final controller = LocaleController(store);
    addTearDown(controller.dispose);
    final load = controller.load();
    final write = controller.useLocale(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    );
    store.read.complete('manual');
    store.write.complete();
    await Future.wait([load, write]);
    expect(controller.effectiveLocale?.toLanguageTag(), 'zh-Hans');
    expect(controller.isLoaded, isTrue);
  });
  test(
    'locale writes are ordered and completion is safe after disposal',
    () async {
      final store = ControlledLocaleStore();
      final controller = LocaleController(store);
      final first = controller.useLocale(const Locale('zh', 'CN'));
      final second = controller.useLocale(const Locale('en'));
      await Future<void>.delayed(Duration.zero);
      expect(store.events, ['locale.mode=manual']);
      controller.dispose();
      store.write.complete();
      await Future.wait([first, second]);
      expect(store.events, [
        'locale.mode=manual',
        'locale.language=zh-CN',
        'locale.mode=manual',
        'locale.language=en',
      ]);
    },
  );
  test('non-finite telemetry never enters readings or history', () async {
    final source = FakeSource();
    final controller = TelemetryController(source);
    addTearDown(controller.dispose);
    addTearDown(source.stream.close);
    for (final value in [12.0, double.nan, double.infinity]) {
      source.stream.add(
        TelemetrySample(
          signalId: 'engine_rpm',
          value: value,
          unit: 'rpm',
          timestamp: DateTime(2026, 9, 5),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 0,
        ),
      );
    }
    await Future<void>.delayed(Duration.zero);
    expect(controller.snapshot['engine_rpm']?.value, isNull);
    expect(controller.history('engine_rpm'), [12]);
  });
}

class FakeSource implements TelemetrySource {
  FakeSource({this.startGate});
  final Future<void>? startGate;
  final stream = StreamController<TelemetrySample>.broadcast();
  final events = <String>[];
  int starts = 0;
  int stops = 0;
  @override
  Stream<TelemetrySample> get samples => stream.stream;
  @override
  Future<void> start() async {
    starts++;
    events.add('start');
    await startGate;
  }

  @override
  Future<void> stop() async {
    stops++;
    events.add('stop');
  }

  @override
  Future<void> dispose() async {}
}

class ControlledLocaleStore implements LocalePreferenceStore {
  final read = Completer<String?>();
  final write = Completer<void>();
  final events = <String>[];
  @override
  Future<String?> getString(String key) =>
      key == 'locale.mode' ? read.future : Future.value('en');
  @override
  Future<void> setString(String key, String value) async {
    events.add('$key=$value');
    await write.future;
  }
}
