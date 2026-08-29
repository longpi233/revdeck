import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class TelemetryController extends ChangeNotifier {
  TelemetryController(this._source) {
    _subscription = _source.samples.listen((sample) {
      _latest[sample.signalId] = sample;
      _lastUpdated = sample.timestamp;
      notifyListeners();
    });
  }

  final TelemetrySource _source;
  final Map<String, TelemetrySample> _latest = <String, TelemetrySample>{};
  late final StreamSubscription<TelemetrySample> _subscription;
  DateTime? _lastUpdated;

  TelemetrySnapshot get snapshot =>
      TelemetrySnapshot(Map.unmodifiable(_latest));
  DateTime? get lastUpdated => _lastUpdated;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
