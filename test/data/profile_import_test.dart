import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/drift_vehicle_profile_repository.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';

import '../support/profile_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const importer = VehicleProfileImportService();

  void rejects(String json, ProfileValidationCode code, {String? path}) {
    var error = isA<ProfileValidationException>().having(
      (e) => e.code,
      'code',
      code,
    );
    if (path != null) error = error.having((e) => e.path, 'path', path);
    expect(() => importer.validateAndSummarize(json), throwsA(error));
  }

  test('validates the bundled profile and preserves the summary API', () async {
    final source = await rootBundle.loadString(
      DriftVehicleProfileRepository.bundledAsset,
    );
    final result = importer.validateAndSummarize(source);
    expect(result.id, 'demo.generic-obd');
    expect(result.signalCount, 3);
    expect(result.diagnosticsEnabled, isFalse);
    expect(importer.validate(source).rawJson, source);
    expect(importer.validate('\uFEFF$source').id, result.id);
  });

  test('rejects invalid JSON, duplicate keys and invalid schema', () {
    rejects('["wrong"]', ProfileValidationCode.schema);
    rejects('{"id":', ProfileValidationCode.json);
    rejects(r'{"id":"aa","\u0069d":"bb"}', ProfileValidationCode.duplicate);
    rejects('{"id": "bad"}', ProfileValidationCode.schema);
    rejects(
      profileJson().replaceFirst('"schemaVersion": 1', '"schemaVersion": 1.0'),
      ProfileValidationCode.schema,
    );
    rejects(
      jsonEncode(profileFixture()..['version'] = 'x.y'),
      ProfileValidationCode.version,
    );
    rejects(
      jsonEncode(profileFixture()..['name'] = '  '),
      ProfileValidationCode.schema,
    );
    rejects(
      profileJson(signals: []),
      ProfileValidationCode.schema,
      path: 'signals',
    );
    rejects(
      profileJson(signals: List.generate(129, (i) => profileSignal(id: 's$i'))),
      ProfileValidationCode.schema,
      path: 'signals',
    );
    rejects(
      profileJson(signals: [profileSignal(), profileSignal()]),
      ProfileValidationCode.duplicate,
      path: 'signals[1].id',
    );
    expect(importer.validate(profileJson(id: 'a0')).id, 'a0');
  });

  test(
    'rejects UTF-8 byte, JSON nesting and node budgets before installation',
    () {
      rejects(
        ' ' * VehicleProfileImportService.maxBytes + '0',
        ProfileValidationCode.size,
      );
      rejects('"${'中' * 700000}"', ProfileValidationCode.size);
      rejects(
        '${'[' * 33}'
        '0'
        '${']' * 33}',
        ProfileValidationCode.depth,
      );
      rejects(
        '[${'0,' * 50000}'
        '0]',
        ProfileValidationCode.nodeCount,
      );
      final withBrackets = profileFixture()..['description'] = '[' * 80 + r'\"';
      expect(
        importer.validate(jsonEncode(withBrackets)).description,
        withBrackets['description'],
      );
    },
  );

  test('rejects insecure IDs, units and every non-Mode 01 request', () {
    for (final id in ['x', 'Uppercase', '_reserved', 'bad/id', 'escaped\n']) {
      rejects(profileJson(id: id), ProfileValidationCode.id);
    }
    rejects(
      profileJson(signals: [profileSignal(id: 'battery_voltage')]),
      ProfileValidationCode.id,
    );
    rejects(
      profileJson(signals: [profileSignal(unit: '<b>')]),
      ProfileValidationCode.unit,
    );
    for (final service in ['04', '03', 'AT', 'ATSH', 'ATMA', '22', '7DF']) {
      rejects(
        profileJson(signals: [profileSignal(service: service)]),
        ProfileValidationCode.request,
      );
    }
    for (final pid in ['0130', 'aa', '00', '20', 'E0', '0C\n04', '0D ']) {
      rejects(
        profileJson(signals: [profileSignal(pid: pid)]),
        ProfileValidationCode.request,
      );
    }
    for (final key in ['rawBytes', 'command', 'canId']) {
      final signal = profileSignal()
        ..['request'] = {'service': '01', 'pid': '0C', key: 'ATSH 7DF'};
      rejects(profileJson(signals: [signal]), ProfileValidationCode.request);
    }
    for (final diagnostics in [
      {'allowClear': true},
      {'allowClear': false, 'clearService': '04'},
      {
        'readServices': ['03'],
      },
    ]) {
      rejects(
        jsonEncode(profileFixture()..['diagnostics'] = diagnostics),
        ProfileValidationCode.request,
      );
    }
  });

  test('validates decoder types, field sets, formula AST, and byte bounds', () {
    for (final decoder in <Map<String, Object?>>[
      {'type': 'script', 'expression': 'A'},
      {'type': 'u8', 'byte': -1},
      {'type': 'u8', 'byte': 256},
      {'type': 'u8', 'byte': 0.0},
      {'type': 'u8', 'byte': 0, 'command': '04'},
      {
        'type': 'u16_be',
        'bytes': [1, 1],
      },
      {
        'type': 'u16_divide',
        'bytes': [0, 1],
        'divisor': 0,
      },
      {'type': 'raw_hex', 'start': 255, 'length': 2},
      {'type': 'bit_field', 'byte': 0, 'mask': 3, 'shift': 3},
    ]) {
      rejects(
        profileJson(signals: [profileSignal(decoder: decoder)]),
        ProfileValidationCode.decoder,
      );
    }
    rejects(
      profileJson(
        signals: [
          profileSignal(decoder: {'type': 'formula', 'expression': 'run(A)'}),
        ],
      ),
      ProfileValidationCode.formula,
      path: 'signals[0].decoder.expression',
    );
  });

  test('built-in decoders use checked payload indices', () {
    final bytes = Uint8List.fromList([0x41, 0x42]);
    final definitions = <(Map<String, Object?>, double)>[
      ({'type': 'u8', 'byte': 1}, 66),
      ({'type': 'u8_minus', 'byte': 1, 'offset': 40}, 26),
      (
        {
          'type': 'u16_be',
          'bytes': [0, 1],
        },
        0x4142,
      ),
      (
        {
          'type': 'u16_le',
          'bytes': [0, 1],
        },
        0x4241,
      ),
      (
        {
          'type': 'u16_divide',
          'bytes': [0, 1],
          'divisor': 4,
        },
        0x4142 / 4,
      ),
      ({'type': 'bit_field', 'byte': 1, 'mask': 192, 'shift': 6}, 1),
      ({'type': 'scaled_range', 'byte': 1, 'min': 0, 'max': 255}, 66),
      ({'type': 'formula_ast', 'expression': '(A + B) / 2'}, 65.5),
    ];
    for (final (decoder, expected) in definitions) {
      final signal = importer
          .validate(profileJson(signals: [profileSignal(decoder: decoder)]))
          .signals
          .single;
      expect(signal.decodeNumber!(bytes), closeTo(expected, 0.0001));
      expect(signal.decodeNumber!(Uint8List(0)), isNull);
    }
    for (final (type, expected) in [('ascii', 'AB'), ('raw_hex', '4142')]) {
      final signal = importer
          .validate(
            profileJson(
              signals: [
                profileSignal(
                  decoder: {'type': type, 'start': 0, 'length': 2},
                  unit: 'none',
                ),
              ],
            ),
          )
          .signals
          .single;
      expect(signal.decodeText!(bytes), expected);
      expect(signal.decodeText!(Uint8List(1)), isNull);
    }
  });

  test('checks range order, finite numbers and localized fallbacks', () {
    for (final range in [
      {'min': 4, 'max': 4},
      {'min': 8, 'max': 4},
      {'min': '0'},
      {},
    ]) {
      final signal = profileSignal()..['range'] = range;
      rejects(profileJson(signals: [signal]), ProfileValidationCode.range);
    }
    final signal = profileSignal()..['range'] = {'max': 999};
    final raw = profileJson(signals: [signal]);
    rejects(raw.replaceFirst('999', '1e999'), ProfileValidationCode.range);
    final profile = importer.validate(raw);
    expect(profile.localizedName('zh-Hans-CN'), '测试配置');
    expect(profile.localizedName('en-US'), 'Test profile');
    expect(profile.signals.single.localizedLabel('zh_Hans'), '扩展信号');
    expect(profile.signals.single.localizedLabel('zh-TW'), '额外信号');
    expect(profile.signals.single.localizedLabel('de'), 'Extra signal');
    signal['localizedLabels'] = {'fr': 'invalid locale'};
    rejects(profileJson(signals: [signal]), ProfileValidationCode.schema);
  });

  test('overflowing legacy layout coordinates raise ProfileValidationException', () {
    final payload = profileFixture()
      ..['layout'] = {
        'id': 'p1',
        'name': 'Overflow layout',
        'items': [
          {
            'id': 'w1',
            'type': 'numeric_value',
            'rect': {'left': 1e308, 'top': 0, 'width': 1, 'height': 1},
          },
        ],
      };
    rejects(
      jsonEncode(payload),
      ProfileValidationCode.schema,
      path: 'layout',
    );
  });
}
