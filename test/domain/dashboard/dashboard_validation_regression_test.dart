import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_settings_validator.dart';

void main() {
  const validator = DashboardSettingsValidator();
  for (final settings in <Map<String, dynamic>>[
    {'max': double.nan},
    {'max': double.infinity},
    {'min': 100, 'max': 100},
    {'min': 200, 'max': 100},
    {'max': '10000'},
    {'precision': -1},
    {'precision': 7},
    {'precision': 1.5},
    {'alertMin': 100, 'alertMax': 50},
    {'showName': 'true'},
    {'unit': 3},
  ]) {
    test('rejects invalid settings $settings', () {
      expect(validator.validate(settings), isNotEmpty);
    });
  }
  test('accepts composite slot settings and rejects malformed slots', () {
    expect(
      validator.validate({
        'template': 'classic_quad',
        'slots': {
          'rpm': {
            'binding': 'engine_rpm',
            'min': 0,
            'max': 10000,
            'showName': true,
            'showValue': true,
            'showUnit': true,
          },
        },
      }),
      isEmpty,
    );
    expect(
      validator.validate({
        'slots': {
          'rpm': {'min': 100, 'max': 10},
        },
      }),
      isNotEmpty,
    );
    expect(
      validator.validate({
        'slots': {'rpm': 'not-a-map'},
      }),
      isNotEmpty,
    );
  });

  test('validates status thresholds and needle settings', () {
    expect(
      validator.validate({
        'statusWarningAt': 80,
        'statusCriticalAt': 95,
        'needleStyle': 'outer',
        'showTicks': true,
      }),
      isEmpty,
    );
    expect(
      validator.validate({'statusWarningAt': 95, 'statusCriticalAt': 80}),
      contains('statusRange'),
    );
    expect(
      validator.validate({'needleStyle': 'invalid'}),
      contains('needleStyle'),
    );
  });

  test('validates numeric alignment setting', () {
    expect(validator.validate({'align': 'left'}), isEmpty);
    expect(validator.validate({'align': 'center'}), isEmpty);
    expect(validator.validate({'align': 'right'}), isEmpty);
    expect(validator.validate({'align': 'middle'}), contains('align'));
    expect(validator.validate({'align': 3}), contains('text:align'));
  });

  test('accepts five digit maximum, negative minimum and inclusive alerts', () {
    expect(
      validator.validate({
        'min': -40,
        'max': 10000,
        'precision': 6,
        'alertMin': 10,
        'alertMax': 10,
        'unit': 'custom',
      }),
      isEmpty,
    );
  });
  test('rejects unsupported versions, missing pages and bad active page', () {
    final demo = DashboardPreset.demo();
    expect(
      () => DashboardPreset.fromJson(demo.toJson()..['schemaVersion'] = 99),
      throwsFormatException,
    );
    final json = demo.toJson();
    json['pages'] = [];
    expect(() => DashboardPreset.fromJson(json), throwsFormatException);
    final invalid = demo.copyWithPages(demo.pages, activePageId: 'missing');
    expect(const DashboardPresetValidator().validate(invalid).isValid, isFalse);
  });
  test('validates nested settings and rejects duplicate child identities', () {
    final demo = DashboardPreset.demo();
    const child = DashboardItem(
      id: 'duplicate',
      type: 'numeric_value',
      rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
      settings: {'max': -1},
    );
    const parent = DashboardItem(
      id: 'parent',
      type: 'composite_gauge',
      rect: DashboardRect(x: 0, y: 0, w: 10, h: 10),
      children: [child, child],
    );
    final preset = demo.copyWithPages([
      demo.activePage.copyWith(items: [parent]),
    ]);
    final result = const DashboardPresetValidator().validate(preset);
    expect(result.isValid, isFalse);
    expect(result.errors.length, greaterThanOrEqualTo(3));
  });
  test('unknown third-party widget payload remains round-trippable', () {
    final demo = DashboardPreset.demo();
    const item = DashboardItem(
      id: 'custom',
      type: 'vendor.future_widget',
      rect: DashboardRect(x: 0, y: 0, w: 10, h: 10),
      settings: {'vendorFlag': 'keep'},
    );
    final preset = demo.copyWithPages([
      demo.activePage.copyWith(items: [item]),
    ]);
    final roundtrip = DashboardPreset.fromJsonString(preset.toJsonString());
    expect(
      const DashboardPresetValidator().validate(roundtrip).isValid,
      isTrue,
    );
    expect(roundtrip.activePage.items.single.settings['vendorFlag'], 'keep');
  });
  test('rejects oversized and overly deep JSON before model recursion', () {
    expect(
      () => DashboardPreset.fromJsonString(' ' * (2 * 1024 * 1024 + 1)),
      throwsFormatException,
    );
    final json = DashboardPreset.demo().toJson();
    var nested = <String, dynamic>{};
    json['extensions'] = nested;
    for (var i = 0; i < 45; i++) {
      final child = <String, dynamic>{};
      nested['child'] = child;
      nested = child;
    }
    expect(() => DashboardPreset.fromJson(json), throwsFormatException);
  });
}
