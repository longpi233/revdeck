import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Signal-scoped telemetry state store.
///
/// Updates per-signal [ValueListenable] channels immediately so dashboard
/// widgets subscribe ONLY to the signals they bind, avoiding whole-page
/// rebuilds on every telemetry tick. Coarse [ChangeNotifier] notifications are
/// microtask-coalesced so a burst of 6 samples emits a single notification.
class TelemetryController extends ChangeNotifier {
  TelemetryController(this._source) {
    _subscription = _source.samples.listen(_onSample);
  }

  static const int maxHistoryPoints = 64;

  TelemetrySource _source;
  final Map<String, TelemetrySample> _latest = <String, TelemetrySample>{};
  final Map<String, List<double>> _history = <String, List<double>>{};
  final Map<String, ValueNotifier<TelemetrySample?>> _sampleNotifiers =
      <String, ValueNotifier<TelemetrySample?>>{};
  final Map<String, ValueNotifier<List<double>>> _historyNotifiers =
      <String, ValueNotifier<List<double>>>{};

  StreamSubscription<TelemetrySample>? _subscription;
  Timer? _coalesceTimer;
  DateTime? _lastUpdated;
  bool _disposed = false;

  /// Rebinds the controller to a new [TelemetrySource] (e.g. when switching
  /// between simulator, Bluetooth SPP, and Wi-Fi TCP) without disposing active
  /// per-signal [ValueListenable] channels held by dashboard widgets.
  void updateSource(TelemetrySource nextSource) {
    if (_disposed || identical(_source, nextSource)) return;
    _subscription?.cancel();
    _source = nextSource;
    _latest.clear();
    _history.clear();
    _lastUpdated = null;
    for (final notifier in _sampleNotifiers.values) {
      notifier.value = null;
    }
    for (final notifier in _historyNotifiers.values) {
      notifier.value = const <double>[];
    }
    _subscription = _source.samples.listen(_onSample);
    _scheduleNotify();
  }

  TelemetrySnapshot get snapshot =>
      TelemetrySnapshot(Map<String, TelemetrySample>.unmodifiable(_latest));

  DateTime? get lastUpdated => _lastUpdated;

  TelemetrySample? latestFor(String signalId) => _latest[signalId];

  double? get vehicleSpeedKmh {
    final sample = latestFor('vehicle_speed');
    return sample != null && sample.isUsable && sample.unit == 'km/h'
        ? sample.value
        : null;
  }

  List<double> history(String signalId) =>
      List<double>.unmodifiable(_history[signalId] ?? const <double>[]);

  /// Fine-grained listenable that fires ONLY when [signalId] receives a sample.
  ValueListenable<TelemetrySample?> sampleListenable(String signalId) {
    return _sampleNotifiers.putIfAbsent(
      signalId,
      () => ValueNotifier<TelemetrySample?>(_latest[signalId]),
    );
  }

  /// Fine-grained listenable for the rolling numeric history of [signalId].
  ValueListenable<List<double>> historyListenable(String signalId) {
    return _historyNotifiers.putIfAbsent(
      signalId,
      () => ValueNotifier<List<double>>(history(signalId)),
    );
  }

  void _onSample(TelemetrySample incoming) {
    if (_disposed) return;
    final sample = incoming.value != null && !incoming.value!.isFinite
        ? incoming.copyWith(value: null)
        : incoming;

    _latest[sample.signalId] = sample;
    if (sample.isUsable) {
      final values = _history.putIfAbsent(sample.signalId, () => <double>[]);
      values.add(sample.value!);
      if (values.length > maxHistoryPoints) {
        values.removeAt(0);
      }
      _historyNotifiers[sample.signalId]?.value = List<double>.unmodifiable(
        values,
      );
    }
    _sampleNotifiers[sample.signalId]?.value = sample;
    _lastUpdated = sample.timestamp;
    _scheduleNotify();
  }

  void _scheduleNotify() {
    if (_coalesceTimer != null || _disposed) return;
    _coalesceTimer = Timer(Duration.zero, () {
      _coalesceTimer = null;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _coalesceTimer?.cancel();
    _coalesceTimer = null;
    _subscription?.cancel();
    _subscription = null;
    for (final notifier in _sampleNotifiers.values) {
      notifier.dispose();
    }
    for (final notifier in _historyNotifiers.values) {
      notifier.dispose();
    }
    _sampleNotifiers.clear();
    _historyNotifiers.clear();
    super.dispose();
  }
}
