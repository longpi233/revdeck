import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class TelemetryController extends ChangeNotifier {
  TelemetryController(this._source) {
    _subscription = _source.samples.listen((sample) {
      if (sample.value != null && !sample.value!.isFinite) {
        sample = sample.copyWith(value: null);
      }
      _latest[sample.signalId] = sample;
      if (sample.value != null) {
        final values = _history.putIfAbsent(sample.signalId, () => <double>[]);
        values.add(sample.value!);
        if (values.length > 64) values.removeAt(0);
      }
      _lastUpdated = sample.timestamp;
      notifyListeners();
    });
  }

  final TelemetrySource _source;
  final Map<String, TelemetrySample> _latest = <String, TelemetrySample>{};
  final Map<String, List<double>> _history = <String, List<double>>{};
  late final StreamSubscription<TelemetrySample> _subscription;
  DateTime? _lastUpdated;

  TelemetrySnapshot get snapshot =>
      TelemetrySnapshot(Map.unmodifiable(_latest));
  DateTime? get lastUpdated => _lastUpdated;
  List<double> history(String signalId) =>
      List<double>.unmodifiable(_history[signalId] ?? const <double>[]);

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
