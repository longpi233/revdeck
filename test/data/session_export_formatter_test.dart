import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/export/session_export_formatter.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  final start = DateTime.utc(2026, 12, 2);
  final session = DriveSession(
    id: '  =1+1',
    startedAt: start,
    adapterName: 'Adapter-serial-1234',
    sourceLabel: 'Unclassified device label',
  );
  final sample = TelemetrySample(
    signalId: '\t+formula',
    value: -10,
    unit: 'unit,"quoted"\nnext line',
    timestamp: start,
    source: SignalSource.obd,
    quality: SignalQuality.good,
    rawResponse: '  @raw-data',
    sequence: 0,
  );

  test(
    'escapes spreadsheet prefixes and CSV delimiters in every text field',
    () {
      final csv = SessionExportFormatter.toCsv(session, [
        sample,
      ], redactSensitive: false);
      expect(
        csv,
        contains("'  =1+1,0,2026-12-02T00:00:00.000Z,'\t+formula,-10.0,"),
      );
      expect(
        csv,
        contains('"unit,""quoted""\nnext line",obd,good,\'  @raw-data'),
      );
      expect(
        SessionExportFormatter.toCsv(session, [
          sample.copyWith(rawResponse: '\r\n-raw'),
        ], redactSensitive: false),
        contains('"\'\r\n-raw"'),
      );
    },
  );

  test(
    'redacts raw data and adapter metadata and serializes non-finite samples',
    () {
      final invalid = sample.copyWith(value: double.infinity);
      final raw =
          jsonDecode(
                SessionExportFormatter.toJsonString(session, [
                  invalid,
                ], redactSensitive: false),
              )
              as Map;
      expect(raw['session']['adapterName'], 'Adapter-serial-1234');
      expect(raw['samples'].single['rawResponse'], '  @raw-data');
      expect(raw['samples'].single['value'], isNull);
      final json = SessionExportFormatter.toJsonString(session, [invalid]);
      expect(json, isNot(contains('rawResponse')));
      expect(json, isNot(contains('Adapter-serial-1234')));
      expect(json, isNot(contains('Unclassified device label')));
      expect(jsonDecode(json)['samples'].single['value'], isNull);
      final csv = SessionExportFormatter.toCsv(session, [invalid]);
      expect(csv, isNot(contains('Infinity')));
      expect(csv, isNot(contains('raw-data')));
    },
  );
}
