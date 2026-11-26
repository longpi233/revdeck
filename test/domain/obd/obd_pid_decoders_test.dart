import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';

void main() {
  Uint8List bytes(List<int> values) => Uint8List.fromList(values);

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
