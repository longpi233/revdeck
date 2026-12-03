import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  Uint8List bytes(List<int> values) => Uint8List.fromList(values);

  for (final (pid, id, unit, input, expected) in const [
    ('010B', 'intake_manifold_pressure', 'kPa', [0x2B], 43),
    ('010E', 'timing_advance', 'deg', [0x90], 8),
    ('0110', 'maf_air_flow', 'g/s', [0x04, 0xD2], 12.34),
    ('0111', 'throttle_position', '%', [0x66], 40),
    ('012F', 'fuel_tank_level', '%', [0x99], 60),
    ('0142', 'control_module_voltage', 'V', [0x35, 0xD4], 13.78),
    ('015C', 'engine_oil_temperature', '°C', [0x8C], 100),
    ('0106', 'short_term_fuel_trim_b1', '%', [0x84], 3.125),
    ('0107', 'long_term_fuel_trim_b1', '%', [0x7C], -3.125),
  ]) {
    test('$pid decodes $id and is present in the signal catalog', () {
      final mapping = ObdPidCatalog.byPid(pid)!;
      expect(mapping.signalId, id);
      expect(mapping.unit, unit);
      expect(SignalCatalog.byId(id)?.unit, unit);
      expect(mapping.decode(bytes(input)), closeTo(expected, 0.0001));
      expect(
        mapping.decode(bytes(input.take(input.length - 1).toList())),
        isNull,
      );
    });
  }

  test('engine RPM divides the 16-bit word by four', () {
    final mapping = ObdPidCatalog.byPid('010C')!;
    // 0x1AB0 = 6832 → 1708 rpm.
    expect(mapping.decode(bytes(<int>[0x1A, 0xB0])), 1708.0);
    // 0x0FA0 = 4000 → 1000 rpm.
    expect(mapping.decode(bytes(<int>[0x0F, 0xA0])), 1000.0);
    expect(mapping.decode(bytes(<int>[0x0F])), isNull);
  });

  test('vehicle speed is a direct byte value', () {
    final mapping = ObdPidCatalog.byPid('010D')!;
    expect(mapping.decode(bytes(<int>[0x2A])), 42.0);
  });

  test('coolant and intake subtract the 40 degree offset', () {
    final coolant = ObdPidCatalog.byPid('0105')!;
    expect(coolant.decode(bytes(<int>[0x80])), 88.0);
    final intake = ObdPidCatalog.byPid('010F')!;
    expect(intake.decode(bytes(<int>[0x54])), 44.0);
  });

  test('engine load scales the byte to a percentage', () {
    final mapping = ObdPidCatalog.byPid('0104')!;
    expect(mapping.decode(bytes(<int>[0xFF])), 100.0);
    // 0x33 = 51 → 20%.
    expect(mapping.decode(bytes(<int>[0x33])), closeTo(20.0, 0.01));
  });

  test('ATRV replies parse regardless of unit suffix', () {
    expect(ObdPidCatalog.parseBatteryVoltage('13.2V'), 13.2);
    expect(ObdPidCatalog.parseBatteryVoltage('12.8'), 12.8);
    expect(ObdPidCatalog.parseBatteryVoltage('NO DATA'), isNull);
    expect(ObdPidCatalog.parseBatteryVoltage('ELM327 v1.5'), isNull);
    expect(ObdPidCatalog.parseBatteryVoltage('ERROR 12.5'), isNull);
    expect(ObdPidCatalog.parseBatteryVoltage('-12.5V'), isNull);
  });
}
