import 'dart:math' as math;

import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class DriveSessionSummary {
  const DriveSessionSummary._({
    required this.duration,
    required this.totalSamples,
    required this.usableSamples,
    required this.signals,
  });

  factory DriveSessionSummary.fromSamples(
    DriveSession session,
    List<TelemetrySample> samples, {
    DateTime? asOf,
  }) {
    var latest = session.startedAt;
    var usableSamples = 0;
    final signals = <(String, String), _SignalAccumulator>{};
    for (final sample in samples) {
      if (sample.timestamp.isAfter(latest)) latest = sample.timestamp;
      if (!sample.isUsable || !sample.value!.isFinite) continue;
      usableSamples++;
      // Keep measurements with different units in distinct rows.
      final key = (sample.signalId, sample.unit);
      signals.putIfAbsent(key, _SignalAccumulator.new).add(sample.value!);
    }
    final sortedKeys = signals.keys.toList()
      ..sort((a, b) {
        final bySignal = a.$1.compareTo(b.$1);
        return bySignal == 0 ? a.$2.compareTo(b.$2) : bySignal;
      });
    return DriveSessionSummary._(
      duration: durationFor(session, asOf: asOf ?? latest),
      totalSamples: samples.length,
      usableSamples: usableSamples,
      signals: List.unmodifiable([
        for (final (signalId, unit) in sortedKeys)
          signals[(signalId, unit)]!.toSummary(signalId, unit),
      ]),
    );
  }

  static Duration durationFor(DriveSession session, {DateTime? asOf}) {
    final end = session.endedAt ?? asOf ?? session.startedAt;
    final duration = end.difference(session.startedAt);
    return duration.isNegative ? Duration.zero : duration;
  }

  final Duration duration;
  final int totalSamples;
  final int usableSamples;
  final List<DriveSignalSummary> signals;
}

class DriveSignalSummary {
  const DriveSignalSummary({
    required this.signalId,
    required this.min,
    required this.max,
    required this.average,
    required this.count,
    required this.unit,
  });

  final String signalId;
  final double min;
  final double max;
  final double average;
  final int count;
  final String unit;
}

class _SignalAccumulator {
  double _min = double.infinity;
  double _max = double.negativeInfinity;
  double _average = 0;
  int _count = 0;

  void add(double value) {
    _min = math.min(_min, value);
    _max = math.max(_max, value);
    _count++;
    _average += value / _count - _average / _count;
  }

  DriveSignalSummary toSummary(String signalId, String unit) =>
      DriveSignalSummary(
        signalId: signalId,
        min: _min,
        max: _max,
        average: _average,
        count: _count,
        unit: unit,
      );
}
