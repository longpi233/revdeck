import 'dart:convert';

import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Pure formatter for exporting drive sessions to stable CSV and JSON formats.
/// Keeps technical column names and identifiers locale-independent.
abstract final class SessionExportFormatter {
  static String toCsv(DriveSession session, List<TelemetrySample> samples) {
    final buffer = StringBuffer()
      ..writeln(
        'session_id,sequence,timestamp,signal_id,value,unit,source,quality',
      );
    for (final sample in samples) {
      buffer.writeln(
        <String>[
          _csvField(session.id),
          sample.sequence.toString(),
          _csvField(sample.timestamp.toUtc().toIso8601String()),
          _csvField(sample.signalId),
          sample.value?.toString() ?? '',
          _csvField(sample.unit),
          _csvField(sample.source.name),
          _csvField(sample.quality.name),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  static String toJsonString(
    DriveSession session,
    List<TelemetrySample> samples,
  ) {
    return jsonEncode(<String, dynamic>{
      'schemaVersion': 1,
      'session': session.toJson(),
      'samples': samples.map((s) => s.toJson()).toList(growable: false),
    });
  }

  static String _csvField(String value) {
    if (!value.contains(',') &&
        !value.contains('"') &&
        !value.contains('\n') &&
        !value.contains('\r')) {
      return value;
    }
    return '"${value.replaceAll('"', '""')}"';
  }
}
