import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm327_engine.dart';
import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Scripted byte pipe: records writes and replays canned replies, one reply
/// per write, terminated with the ELM `>` prompt.
class _ScriptedConnection implements TransportConnection {
  _ScriptedConnection({this.autoReplies = const <String, List<String>>{}});

  final Map<String, List<String>> autoReplies;
  final writes = <String>[];
  final wireWrites = <String>[];
  final _controller = StreamController<Uint8List>();

  @override
  Stream<Uint8List> get bytes => _controller.stream;

  void reply(List<String> lines) {
    _controller.add(Uint8List.fromList('${lines.join('\r')}\r\r>'.codeUnits));
  }

  void chunk(String text) =>
      _controller.add(Uint8List.fromList(text.codeUnits));

  @override
  Future<void> write(Uint8List data) async {
    final raw = String.fromCharCodes(data);
    wireWrites.add(raw);
    final command = raw.trim().toUpperCase();
    writes.add(command);
    final canned = autoReplies[command];
    if (canned != null) reply(canned);
  }

  @override
  Future<void> close() async {
    await _controller.close();
  }
}

void main() {
  test(
    'counts only bytes before the first prompt against the frame limit',
    () async {
      final connection = _ScriptedConnection();
      final engine = Elm327ProtocolEngine(connection);
      addTearDown(engine.close);
      final first = engine.exchange('ATRV');
      await Future<void>.delayed(Duration.zero);
      connection.chunk(
        '13.2V${' ' * (Elm327ProtocolEngine.maxFrameBytes - 5)}>junk',
      );
      expect((await first).rawText, '13.2V');

      final second = engine.exchange('ATRV');
      await Future<void>.delayed(Duration.zero);
      connection.chunk('12.4V>');
      expect((await second).rawText, '12.4V');
    },
  );

  const defaultInit = <String, List<String>>{
    'ATD': <String>['OK'],
    'ATZ': <String>['ELM327 v1.5'],
    'ATE0': <String>['OK'],
    'ATL0': <String>['OK'],
    'ATS0': <String>['OK'],
    'ATH0': <String>['OK'],
    'ATSP0': <String>['OK'],
  };

  test(
    'initialization walks the standard transcript and strips echo',
    () async {
      final connection = _ScriptedConnection(
        autoReplies: <String, List<String>>{
          // Echo is on until ATE0; the engine must drop the echoed command.
          ...defaultInit,
          'ATD': <String>['ATD', 'OK'],
        },
      );
      final engine = Elm327ProtocolEngine(connection);
      await engine.initialize();
      expect(engine.isInitialized, isTrue);
      expect(
        connection.writes,
        containsAllInOrder(<String>['ATD', 'ATZ', 'ATE0', 'ATSP0']),
      );
      await engine.close();
    },
  );

  test('UNABLE TO CONNECT during init fails with a typed exception', () async {
    final connection = _ScriptedConnection(
      autoReplies: <String, List<String>>{
        ...defaultInit,
        'ATSP0': <String>['UNABLE TO CONNECT'],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    await expectLater(engine.initialize(), throwsA(isA<ElmInitException>()));
    expect(engine.isInitialized, isFalse);
    await engine.close();
  });

  test(
    'mode 01 response with spaces and echo decodes to payload bytes',
    () async {
      final connection = _ScriptedConnection(
        autoReplies: <String, List<String>>{
          ...defaultInit,
          '010C': <String>['010C', '41 0C 1A B0'],
        },
      );
      final engine = Elm327ProtocolEngine(connection);
      await engine.initialize();
      final response = await engine.execute(
        const ObdRequest(requestId: 'engine_rpm', service: '01', pid: '0C'),
      );
      expect(response.quality, ResponseQuality.good);
      // Payload bytes after `41 0C`: 1A B0 = 0x1AB0 = 6832 → /4 = 1708 rpm.
      expect(response.payload, <int>[0x1A, 0xB0]);
      await engine.close();
    },
  );

  test('NO DATA maps to timeout quality and empty payload', () async {
    final connection = _ScriptedConnection(
      autoReplies: <String, List<String>>{
        ...defaultInit,
        '010C': <String>['NO DATA'],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    await engine.initialize();
    final response = await engine.execute(
      const ObdRequest(requestId: 'engine_rpm', service: '01', pid: '0C'),
    );
    expect(response.quality, ResponseQuality.timeout);
    expect(response.payload, isEmpty);
    await engine.close();
  });

  test('unknown command reports unsupported quality', () async {
    final connection = _ScriptedConnection(
      autoReplies: <String, List<String>>{
        ...defaultInit,
        '0199': <String>['?'],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    await engine.initialize();
    final response = await engine.execute(
      const ObdRequest(requestId: 'x', service: '01', pid: '99'),
    );
    expect(response.quality, ResponseQuality.unsupported);
    await engine.close();
  });

  test('silent adapter surfaces as a timeout exchange', () async {
    // No canned reply for 010C at all: the scripted connection stays silent.
    final connection = _ScriptedConnection(autoReplies: defaultInit);
    final engine = Elm327ProtocolEngine(connection);
    await engine.initialize();
    final response = await engine.execute(
      const ObdRequest(
        requestId: 'engine_rpm',
        service: '01',
        pid: '0C',
        timeout: Duration(milliseconds: 150),
      ),
    );
    expect(response.quality, ResponseQuality.timeout);
    expect(response.payload, isEmpty);
    await engine.close();
  });

  test('multi-ECU replies pick the first positive line', () async {
    final connection = _ScriptedConnection(
      autoReplies: <String, List<String>>{
        ...defaultInit,
        '010D': <String>['41 0D 00', '41 0D 2A'],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    await engine.initialize();
    final response = await engine.execute(
      const ObdRequest(requestId: 'vehicle_speed', service: '01', pid: '0D'),
    );
    expect(response.quality, ResponseQuality.good);
    expect(response.payload, <int>[0x00]);
    await engine.close();
  });

  test('close fails a pending exchange with a connection error', () async {
    final connection = _ScriptedConnection(autoReplies: defaultInit);
    final engine = Elm327ProtocolEngine(connection);
    await engine.initialize();
    // Attach the expectation before closing: a future completed with an
    // error must never sit listener-less across an await gap.
    final pending = expectLater(
      engine.execute(
        const ObdRequest(requestId: 'vehicle_speed', service: '01', pid: '0D'),
      ),
      throwsA(isA<ElmConnectionClosedException>()),
    );
    await engine.close();
    await pending;
  });
  test(
    'simultaneous requests are serialized, never overwrite the reply slot',
    () async {
      final connection = _ScriptedConnection();
      final engine = Elm327ProtocolEngine(connection, initSequence: []);
      addTearDown(engine.close);
      final first = engine.exchange('010C');
      final second = engine.exchange('010D');
      await Future<void>.delayed(Duration.zero);
      expect(connection.writes, ['010C']);
      connection.reply(['410C0FA0']);
      expect((await first).rawText, '410C0FA0');
      await Future<void>.delayed(Duration.zero);
      expect(connection.writes, ['010C', '010D']);
      connection.reply(['410D2A']);
      expect((await second).rawText, '410D2A');
    },
  );

  test(
    'wire timeout closes session and fails queued requests without writing',
    () async {
      final connection = _ScriptedConnection();
      final engine = Elm327ProtocolEngine(connection);
      final first = engine.exchange(
        '010C',
        timeout: const Duration(milliseconds: 10),
      );
      final second = expectLater(
        engine.exchange('010D'),
        throwsA(isA<ElmConnectionClosedException>()),
      );
      expect((await first).timedOut, isTrue);
      await second;
      expect(connection.writes, ['010C']);
      await expectLater(
        engine.exchange('010C'),
        throwsA(isA<ElmConnectionClosedException>()),
      );
    },
  );

  test(
    'timeout also bounds a blocked write; close during write has no unhandled error',
    () async {
      final connection = _BlockedWriteConnection();
      final engine = Elm327ProtocolEngine(connection);
      final result = await engine.exchange(
        '010C',
        timeout: const Duration(milliseconds: 10),
      );
      expect(result.timedOut, isTrue);
      expect(connection.closed, isTrue);
      connection.writeGate.completeError(
        StateError('late native write failure'),
      );
      await Future<void>.delayed(Duration.zero);
    },
  );

  for (final reply in [
    <String>['?'],
    <String>[''],
    <String>['STOPPED'],
    <String>['BUS INIT: ...ERROR'],
  ]) {
    test('initialization rejects invalid response $reply', () async {
      final engine = Elm327ProtocolEngine(
        _ScriptedConnection(autoReplies: {'ATD': reply}),
      );
      await expectLater(engine.initialize(), throwsA(isA<ElmInitException>()));
      expect(engine.isInitialized, isFalse);
    });
  }

  test('silent initialization never becomes ready', () async {
    final engine = Elm327ProtocolEngine(
      _ScriptedConnection(),
      requestTimeout: const Duration(milliseconds: 10),
    );
    await expectLater(engine.initialize(), throwsA(isA<ElmInitException>()));
    expect(engine.isInitialized, isFalse);
  });

  test(
    'inline progress is removed but BUS INIT errors are preserved',
    () async {
      final connection = _ScriptedConnection(
        autoReplies: {
          '010C': ['SEARCHING...410C0FA0'],
          '010D': ['BUS INIT: ...ERROR'],
        },
      );
      final engine = Elm327ProtocolEngine(connection);
      expect(
        (await engine.execute(
          const ObdRequest(requestId: 'rpm', service: '01', pid: '0C'),
        )).payload,
        [15, 160],
      );
      expect((await engine.exchange('010D')).errorKind, ElmErrorKind.busError);
      await engine.close();
    },
  );

  for (final malformed in [
    'ERROR 410C0FA0',
    '410D00410C0FA0',
    '7E8 04 41 0C 0F A0',
    '410C0FA',
  ]) {
    test(
      'strict ATH0 frame cannot decode arbitrary embedded hex: $malformed',
      () async {
        final engine = Elm327ProtocolEngine(
          _ScriptedConnection(
            autoReplies: {
              '010C': [malformed],
            },
          ),
        );
        final response = await engine.execute(
          const ObdRequest(requestId: 'rpm', service: '01', pid: '0C'),
        );
        expect(response.quality, ResponseQuality.malformed);
        await engine.close();
      },
    );
  }

  test('oversized frames fail closed with bounded buffering', () async {
    final connection = _ScriptedConnection(
      autoReplies: {
        '010C': ['A' * 17000],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    await expectLater(engine.exchange('010C'), throwsStateError);
    await expectLater(
      engine.exchange('010D'),
      throwsA(isA<ElmConnectionClosedException>()),
    );
  });

  test(
    'command injection and mutating services cannot reach the wire',
    () async {
      final connection = _ScriptedConnection();
      final engine = Elm327ProtocolEngine(connection);
      for (final command in [
        '04',
        'ATSH7E0',
        '010C\r04',
        'ATMA',
        'ATCF7E8',
        'ATCM7FF',
        '010C\n04',
        '2F123400',
        '',
      ]) {
        await expectLater(engine.exchange(command), throwsArgumentError);
      }
      expect(connection.writes, isEmpty);
      // Start the stream before closing this particular test fixture.
      final subscription = connection.bytes.listen((_) {});
      await engine.close();
      await subscription.cancel();
    },
  );

  test('Mode 04 is rejected by all generic engine entry points', () async {
    final connection = _ScriptedConnection(
      autoReplies: {
        ...defaultInit,
        '04': ['04', '44'],
      },
    );
    final engine = Elm327ProtocolEngine(connection);
    addTearDown(engine.close);
    await engine.initialize();
    for (final request in [
      const ObdRequest(requestId: 'background', service: '04'),
      const ObdRequest(requestId: 'user', service: '04', userInitiated: true),
      const ObdRequest(
        requestId: 'pid',
        service: '04',
        pid: '',
        userInitiated: true,
      ),
      const ObdRequest(
        requestId: 'raw',
        service: '04',
        rawBytes: [],
        userInitiated: true,
      ),
      ObdRequest(
        requestId: 'raw04',
        service: 'AT',
        rawBytes: '04'.codeUnits,
        userInitiated: true,
      ),
      ObdRequest(
        requestId: 'headers',
        service: 'AT',
        rawBytes: 'ATSH7E0'.codeUnits,
        userInitiated: true,
      ),
      ObdRequest(
        requestId: 'injection',
        service: 'AT',
        rawBytes: '03\r\n04'.codeUnits,
        userInitiated: true,
      ),
    ]) {
      await expectLater(engine.execute(request), throwsArgumentError);
    }
    await expectLater(engine.exchange('04'), throwsArgumentError);
    expect(connection.writes, isNot(contains('04')));

    final response = await engine.clearDiagnosticCodes(beforeSend: () {});
    expect(response.quality, ResponseQuality.good);
    expect(response.payload, [0x44]);
    expect(connection.wireWrites.last, '04\r');
  });

  test(
    'Mode 04 requires an ECU acknowledgment and rejects other replies',
    () async {
      for (final (reply, expected) in <(List<String>, ResponseQuality)>[
        (['OK'], ResponseQuality.malformed),
        (['NO DATA'], ResponseQuality.timeout),
        (['CAN ERROR', '44'], ResponseQuality.malformed),
        (['7F0411'], ResponseQuality.malformed),
        (['4401'], ResponseQuality.malformed),
        ([], ResponseQuality.timeout),
      ]) {
        final engine = Elm327ProtocolEngine(
          _ScriptedConnection(
            autoReplies: {...defaultInit, if (reply.isNotEmpty) '04': reply},
          ),
        );
        addTearDown(engine.close);
        await engine.initialize();
        final response = await engine.clearDiagnosticCodes(
          beforeSend: () {},
          timeout: const Duration(milliseconds: 30),
        );
        expect(response.quality, expected, reason: '$reply');
      }
    },
  );

  test('a queued Mode 04 rechecks its guard at dispatch', () async {
    final connection = _ScriptedConnection(autoReplies: defaultInit);
    final engine = Elm327ProtocolEngine(connection);
    addTearDown(engine.close);
    await engine.initialize();

    final poll = engine.exchange('010D');
    await Future<void>.delayed(Duration.zero);
    var locked = false;
    final clearing = engine.clearDiagnosticCodes(
      beforeSend: () {
        if (locked) throw StateError('Driving mode changed while queued');
      },
    );
    final rejected = expectLater(clearing, throwsStateError);
    locked = true;
    expect(connection.writes.last, '010D');
    connection.reply(['410D00']);
    await poll;
    await rejected;
    expect(connection.writes, isNot(contains('04')));
    expect(engine.isInitialized, isTrue);
  });

  test(
    'truncated positive Mode 01 speed frame rejects second ECU zero speed',
    () async {
      final connection = _ScriptedConnection(
        autoReplies: {
          ...defaultInit,
          '010D': ['41', '41 0D 00'],
        },
      );
      final engine = Elm327ProtocolEngine(connection);
      addTearDown(engine.close);
      await engine.initialize();
      final response = await engine.execute(
        const ObdRequest(requestId: 'vehicle_speed', service: '01', pid: '0D'),
      );
      expect(response.quality, ResponseQuality.malformed);
    },
  );

  test(
    'multi-ECU unsupported DTC replies classify as unsupported rather than malformed',
    () async {
      final connection = _ScriptedConnection(
        autoReplies: {
          ...defaultInit,
          '07': ['7F 07 11', '7F 07 12'],
        },
      );
      final engine = Elm327ProtocolEngine(connection);
      addTearDown(engine.close);
      await engine.initialize();
      final response = await engine.execute(
        const ObdRequest(
          requestId: 'dtc_pending',
          service: '07',
          userInitiated: true,
        ),
      );
      expect(response.quality, ResponseQuality.unsupported);
    },
  );

  test(
    'pre-buffered startup banner bytes are drained before first ATD reply',
    () async {
      final connection = _ScriptedConnection(autoReplies: defaultInit);
      connection.chunk('ELM327 v1.5\r\r>');
      final engine = Elm327ProtocolEngine(connection);
      addTearDown(engine.close);
      await engine.initialize();
      expect(engine.isInitialized, isTrue);
      expect(engine.adapterInfo?.adapterBanner, 'ELM327 V1.5');
    },
  );
}

class _BlockedWriteConnection implements TransportConnection {
  final input = StreamController<Uint8List>();
  final writeGate = Completer<void>();
  bool closed = false;
  @override
  Stream<Uint8List> get bytes => input.stream;
  @override
  Future<void> write(Uint8List bytes) => writeGate.future;
  @override
  Future<void> close() async {
    closed = true;
    await input.close();
  }
}
