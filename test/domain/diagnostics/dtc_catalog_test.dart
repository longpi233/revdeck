import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/diagnostics/dtc_catalog.dart';

void main() {
  test('identifies common powertrain, chassis, body and network codes', () {
    for (final (code, en, zh, enText, zhText) in [
      (' p0420 ', 'Powertrain', '动力总成', 'Catalyst', '催化转化'),
      ('C0035', 'Chassis', '底盘', 'wheel speed sensor', '轮速传感器'),
      ('B0001', 'Body', '车身', 'airbag', '安全气囊'),
      ('U0100', 'Network', '网络', 'Lost communication', '失去通信'),
    ]) {
      final english = DtcCatalog.describe(code, isChinese: false)!;
      final chinese = DtcCatalog.describe(code, isChinese: true)!;
      expect(english.code, code.trim().toUpperCase());
      expect(english.isGeneric, isTrue);
      expect(chinese.manufacturerSpecific, isFalse);
      expect(english.system, en);
      expect(chinese.system, zh);
      expect(english.description, contains(enText));
      expect(chinese.description, contains(zhText));
    }
  });

  test('falls back to the system and, where available, the subsystem', () {
    final p0 = DtcCatalog.describe('P03FE', isChinese: false)!;
    expect(p0.isListed, isFalse);
    expect(p0.subsystem, 'Ignition or misfire');
    expect(p0.description, 'Powertrain · Ignition or misfire · Generic code');
    final p2 = DtcCatalog.describe('P25FE', isChinese: true)!;
    expect(p2.isGeneric, isTrue);
    expect(p2.subsystem, '辅助输入');
    expect(p2.description, '动力总成 · 辅助输入 · 通用故障码');
    final u2 = DtcCatalog.describe('U2ABC', isChinese: false)!;
    expect(u2.description, 'Network · Manufacturer-specific code');

    final manufacturer = DtcCatalog.describe('P1420', isChinese: true)!;
    expect(manufacturer.manufacturerSpecific, isTrue);
    expect(manufacturer.subsystem, isNull);
    expect(manufacturer.description, '动力总成 · 制造商专用故障码');
    expect(DtcCatalog.describe('B3ABC', isChinese: false)!.isGeneric, isFalse);
    for (var digit = 0; digit <= 9; digit++) {
      for (final prefix in ['P0', 'P2']) {
        expect(
          DtcCatalog.describe('$prefix${digit}FE', isChinese: false)!.subsystem,
          isNotNull,
        );
      }
    }
  });

  test(
    'classifies manufacturer, standardized, and reserved ranges by system',
    () {
      for (final (code, scope) in [
        ('B2FFF', DtcCodeScope.manufacturer),
        ('C2FFF', DtcCodeScope.manufacturer),
        ('U2FFF', DtcCodeScope.manufacturer),
        ('B3000', DtcCodeScope.reserved),
        ('C3FFF', DtcCodeScope.reserved),
        ('U3000', DtcCodeScope.standardized),
        ('P33FF', DtcCodeScope.manufacturer),
        ('P3400', DtcCodeScope.standardized),
        ('P3FFF', DtcCodeScope.standardized),
      ]) {
        final entry = DtcCatalog.describe(code, isChinese: false)!;
        expect(entry.scope, scope, reason: code);
        expect(entry.manufacturerSpecific, scope == DtcCodeScope.manufacturer);
        expect(entry.isGeneric, scope == DtcCodeScope.standardized);
      }
      expect(
        DtcCatalog.describe('B3000', isChinese: true)!.description,
        '车身 · 保留故障码范围',
      );
    },
  );

  test('invalid inputs return no catalog entry', () {
    for (final code in [
      '',
      'X0123',
      'P4123',
      'U01G0',
      'P123',
      'P12345',
      'P01\n23',
    ]) {
      expect(DtcCatalog.describe(code, isChinese: false), isNull, reason: code);
    }
  });
}
