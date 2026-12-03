import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  for (final (banner, profile) in const [
    ('ELM327 v1.5', ElmAdapterProfile.elm327CloneSafe),
    ('ELM327 v2.1', ElmAdapterProfile.elm327CloneSafe),
    ('OBDII v1.5', ElmAdapterProfile.elm327CloneSafe),
    ('OBD2 v2.1', ElmAdapterProfile.elm327CloneSafe),
    ('Vgate iCar2', ElmAdapterProfile.obdGateVgate),
    ('iCar Pro', ElmAdapterProfile.obdGateVgate),
    ('OBDGate 2.1', ElmAdapterProfile.obdGateVgate),
    ('STN1110 v4.3.0', ElmAdapterProfile.stnObdLink),
    ('STN2120 v5.0', ElmAdapterProfile.stnObdLink),
    ('OBDLink LX', ElmAdapterProfile.stnObdLink),
  ]) {
    test('auto handshake recognizes $banner', () async {
      final engine = Elm327ProtocolEngine(
        _Adapter({'ATZ': banner}),
        profile: ElmAdapterProfile.auto,
      );
      addTearDown(engine.close);
      await engine.initialize();
      expect(engine.adapterInfo?.profileId, profile.name);
      expect(engine.adapterInfo?.adapterBanner, banner.toUpperCase());
    });
  }

  test('ATI identifies an adapter that returns OK from ATZ', () async {
    final adapter = _Adapter({'ATZ': 'OK', 'ATI': 'OBDII'});
    final engine = Elm327ProtocolEngine(
      adapter,
      profile: ElmAdapterProfile.auto,
    );
    addTearDown(engine.close);
    await engine.initialize();
    expect(adapter.writes, containsAllInOrder(['ATZ', 'ATI', 'ATE0']));
    expect(engine.adapterInfo?.adapterBanner, 'OBDII');
  });

  for (final reply in [
    '?',
    '',
    'NO DATA',
    'BUS ERROR',
    'UNKNOWN ADAPTER',
    null,
  ]) {
    test('reset rejects invalid identity $reply', () async {
      final engine = Elm327ProtocolEngine(
        _Adapter({'ATZ': reply}),
        profile: ElmAdapterProfile.auto,
        resetTimeout: const Duration(milliseconds: 30),
      );
      addTearDown(engine.close);
      await expectLater(engine.initialize(), throwsA(isA<ElmInitException>()));
      expect(engine.adapterInfo, isNull);
      expect(engine.isInitialized, isFalse);
    });
  }

  test(
    'clone-safe optional commands allow spaced replies and select ATSP7',
    () async {
      final adapter = _Adapter({
        'ATD': '?',
        'ATS0': '?',
        'ATAL': '?',
        'ATAT1': '?',
        'ATDP': 'ISO 15765-4 (CAN 29/500)',
        'ATDPN': '7',
        '010C': '01 0C\r41 0C 0F A0',
      });
      final engine = Elm327ProtocolEngine(
        adapter,
        profile: ElmAdapterProfile.elm327CloneSafe,
        protocolSelection: ObdProtocolSelection.iso15765Can29Bit500k,
      );
      addTearDown(engine.close);
      await engine.initialize();
      expect(
        ObdProtocolSelection.values.map((p) => p.command),
        List.generate(10, (index) => 'ATSP$index'),
      );
      expect(
        adapter.writes,
        containsAllInOrder(['ATD', 'ATS0', 'ATSP7', 'ATDP', 'ATDPN']),
      );
      expect(engine.adapterInfo?.supportsSpacesOff, isFalse);
      expect(engine.adapterInfo?.detectedProtocol, 'ISO 15765-4 (CAN 29/500)');
      expect(engine.adapterInfo?.protocolNumber, 7);
      final result = await engine.execute(
        const ObdRequest(requestId: 'rpm', service: '01', pid: '0C'),
      );
      expect(result.quality, ResponseQuality.good);
      expect(result.payload, [0x0F, 0xA0]);
    },
  );

  for (final command in ['ATE0', 'ATL0', 'ATH0', 'ATSP0']) {
    test('auto still requires a valid $command acknowledgement', () async {
      final engine = Elm327ProtocolEngine(
        _Adapter({command: 'OK\r?'}),
        profile: ElmAdapterProfile.auto,
      );
      addTearDown(engine.close);
      await expectLater(engine.initialize(), throwsA(isA<ElmInitException>()));
    });
  }

  test('auto refreshes protocol metadata after ECU discovery', () async {
    final adapter = _Adapter({});
    final engine = Elm327ProtocolEngine(
      adapter,
      profile: ElmAdapterProfile.auto,
    );
    addTearDown(engine.close);
    await engine.initialize();
    expect(engine.adapterInfo?.detectedProtocol, isNull);
    expect(engine.adapterInfo?.supportsSpacesOff, isTrue);
    await engine.execute(
      const ObdRequest(requestId: 'probe', service: '01', pid: '00'),
    );
    expect(engine.adapterInfo?.detectedProtocol, 'AUTO, ISO 9141-2');
    expect(engine.adapterInfo?.protocolNumber, 3);
    expect(engine.adapterInfo?.usesCan, isFalse);
  });

  test(
    'allowlist blocks mutating, header, monitor and injected commands',
    () async {
      final adapter = _Adapter({});
      final engine = Elm327ProtocolEngine(adapter);
      addTearDown(engine.close);
      await engine.initialize();
      adapter.writes.clear();
      for (final command in [
        '04',
        'ATSH',
        'ATSH7E0',
        'ATMA',
        'ATCF',
        'ATCM',
        '010C\n',
        '03\r04',
        'ATRV\nATMA',
        'ATSPX',
        'atspa',
        'ATSPB',
        'ATSPC',
        '02FF',
        '7E0 02 01 0C',
      ]) {
        await expectLater(engine.exchange(command), throwsArgumentError);
      }
      await expectLater(
        engine.execute(
          const ObdRequest(
            requestId: 'raw',
            service: '03',
            rawBytes: [0x30, 0x34],
          ),
        ),
        throwsArgumentError,
      );
      expect(adapter.writes, isEmpty);
      for (final command in ['ATSP9', '03', '07', '0a']) {
        await engine.exchange(command);
      }
      expect(adapter.writes, ['ATSP9', '03', '07', '0A']);
    },
  );
}

class _Adapter implements TransportConnection {
  _Adapter(this.replies);

  final Map<String, String?> replies;
  final writes = <String>[];
  final _input = StreamController<Uint8List>.broadcast();

  @override
  Stream<Uint8List> get bytes => _input.stream;

  @override
  Future<void> write(Uint8List bytes) async {
    final command = String.fromCharCodes(bytes).trim();
    writes.add(command);
    final identified = writes.contains('0100');
    final reply = replies.containsKey(command)
        ? replies[command]
        : switch (command) {
            'ATZ' => 'ELM327 v1.5',
            'ATDP' => identified ? 'AUTO, ISO 9141-2' : 'AUTO',
            'ATDPN' => identified ? 'A3' : 'A0',
            '0100' => '410010000000',
            '03' || '07' || '0A' => 'NO DATA',
            _ => 'OK',
          };
    if (reply != null) _input.add(Uint8List.fromList('$reply\r>'.codeUnits));
  }

  @override
  Future<void> close() => _input.close();
}
