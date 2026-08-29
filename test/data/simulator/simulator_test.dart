import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  test('simulator emits the initial catalog signals', () async {
    final source = SimulatorTelemetrySource();
    addTearDown(source.dispose);
    final completer = Completer<List<TelemetrySample>>();
    final samples = <TelemetrySample>[];
    final subscription = source.samples.listen((sample) {
      samples.add(sample);
      if (samples.length == SignalCatalog.all.length &&
          !completer.isCompleted) {
        completer.complete(List<TelemetrySample>.from(samples));
      }
    });
    addTearDown(subscription.cancel);

    await source.start();
    final firstBatch = await completer.future.timeout(
      const Duration(seconds: 2),
    );

    expect(
      firstBatch.map((sample) => sample.signalId),
      containsAll(SignalCatalog.all.map((definition) => definition.id)),
    );
    expect(
      firstBatch.every((sample) => sample.quality == SignalQuality.good),
      isTrue,
    );
  });
}
