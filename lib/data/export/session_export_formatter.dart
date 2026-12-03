import 'dart:convert';

import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Pure formatter for exporting drive sessions to stable CSV and JSON formats.
/// Keeps technical column names and identifiers locale-independent.
abstract final class SessionExportFormatter {
  static String toCsv(
    DriveSession session,
    List<TelemetrySample> samples, {
    bool redactSensitive = true,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        'session_id,sequence,timestamp,signal_id,value,unit,source,quality'
        '${redactSensitive ? '' : ',raw_response'}',
      );
    for (final sample in samples) {
      buffer.writeln(
        <String>[
          _csvField(session.id),
          sample.sequence.toString(),
          _csvField(sample.timestamp.toUtc().toIso8601String()),
          _csvField(sample.signalId),
          _finiteValue(sample)?.toString() ?? '',
          _csvField(sample.unit),
          _csvField(sample.source.name),
          _csvField(sample.quality.name),
          if (!redactSensitive) _csvField(sample.rawResponse ?? ''),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  static String toJsonString(
    DriveSession session,
    List<TelemetrySample> samples, {
    bool redactSensitive = true,
  }) {
    final sessionFields = session.toJson();
    if (redactSensitive) {
      sessionFields.remove('adapterName');
      if (session.sourceLabel != 'obd' && session.sourceLabel != 'simulator') {
        sessionFields.remove('sourceLabel');
      }
    }
    final header = jsonEncode({
      'schemaVersion': 1,
      'redacted': redactSensitive,
      'session': sessionFields,
    });
    final buffer = StringBuffer(header.substring(0, header.length - 1))
      ..write(',"samples":[');
    for (var i = 0; i < samples.length; i++) {
      if (i > 0) buffer.write(',');
      final sample = samples[i];
      final fields = sample.toJson()..['value'] = _finiteValue(sample);
      if (redactSensitive) fields.remove('rawResponse');
      buffer.write(jsonEncode(fields));
    }
    return (buffer..write(']}')).toString();
  }

  static double? _finiteValue(TelemetrySample sample) {
    final value = sample.value;
    return value != null && value.isFinite ? value : null;
  }

  static final _formulaPrefix = RegExp(r'^[=+\-@＝＋－＠]');
  static final _controlPrefix = RegExp(r'^[\t\r\n]');

  static String _csvField(String value) {
    if (_formulaPrefix.hasMatch(value.trimLeft()) ||
        _controlPrefix.hasMatch(value)) {
      value = "'$value";
    }
    if (!value.contains(',') &&
        !value.contains('"') &&
        !value.contains('\n') &&
        !value.contains('\r')) {
      return value;
    }
    return '"${value.replaceAll('"', '""')}"';
  }
}
