import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_dtc_decoder.dart';

void main() {
  for (final (mode, reply) in const [
    (ObdDtcMode.stored, '43 01 01 33'),
    (ObdDtcMode.pending, '47010133'),
    (ObdDtcMode.permanent, '4a 01 01 33'),
  ]) {
    test('decodes the ${mode.name} service and retains the read timestamp', () {
      final timestamp = DateTime.utc(2026, 12, 2);
      final records = ObdDtcDecoder.decode(mode, reply, readAt: timestamp);
      expect(records.single.code, 'P0133');
      expect(records.single.status, mode.name);
      expect(records.single.readAt, timestamp);
    });
  }

  test('reassembles CAN frames with a declared hexadecimal length', () {
    final records = ObdDtcDecoder.decode(
      ObdDtcMode.stored,
      '03\r00E\r0: 43 06 01 33 41 23\r1: 82 34 C3 45 00 00 01\r2: 33',
    );
    expect(records.map((r) => r.code), ['P0133', 'C0123', 'B0234', 'U0345']);
  });

  test('reassembles a clone transcript without its length line', () {
    final records = ObdDtcDecoder.decode(
      ObdDtcMode.pending,
      '0:470301334123\n1:8234\n0:47010133',
    );
    expect(records.map((r) => r.code), ['P0133', 'C0123', 'B0234']);
  });

  test('reassembles a declared response across ISO-TP sequence rollover', () {
    final bytes = '43 39 01 33 ${'00 ' * 112}'.trim().split(' ');
    final lines = ['074', '0: ${bytes.take(6).join(' ')}'];
    for (
      var offset = 6, sequence = 1;
      offset < bytes.length;
      offset += 7, sequence++
    ) {
      final segment = (sequence & 0xf).toRadixString(16);
      lines.add('$segment: ${bytes.skip(offset).take(7).join(' ')}');
    }
    expect(lines.last, startsWith('0:'));
    expect(
      ObdDtcDecoder.decode(ObdDtcMode.stored, lines.join('\n')).single.code,
      'P0133',
    );
  });

  test(
    'keeps independent legacy frames and ignores duplicate or padded codes',
    () {
      final records = ObdDtcDecoder.decode(
        ObdDtcMode.stored,
        '43 01 33 00 00 41 23\n4301338234C345',
      );
      expect(records.map((r) => r.code), ['P0133', 'C0123', 'B0234', 'U0345']);
    },
  );

  test('uses the CAN protocol hint for a padded single-frame response', () {
    final records = ObdDtcDecoder.decode(
      ObdDtcMode.stored,
      '43 02 01 33 04 20 00',
      can: true,
    );
    expect(records.map((r) => r.code), ['P0133', 'P0420']);
  });

  test('NO DATA and positive zero-code replies are empty', () {
    for (final reply in ['NO DATA', '4300', '43000000000000']) {
      expect(ObdDtcDecoder.decode(ObdDtcMode.stored, reply), isEmpty);
    }
  });

  for (final malformed in [
    '',
    '?',
    'BUS ERROR',
    '43',
    '43 02 01 33',
    '43 00 12 34',
    '47010133',
    '43 01 01 3',
    'NO DATA\n43010133',
    '7E8 04 43 01 01 33',
    '00E\n0: 43 01 01 33',
    '008\n0: 43 03 01 33\n2: 04 20 01 00',
    '004\n0: 43 01 01 33 04 20',
    '1: 43 01 01 33',
    '004\n43 01 01 33',
  ]) {
    test(
      'rejects malformed DTC input ${malformed.replaceAll('\n', ' / ')}',
      () {
        expect(
          () => ObdDtcDecoder.decode(ObdDtcMode.stored, malformed),
          throwsFormatException,
        );
      },
    );
  }
}
