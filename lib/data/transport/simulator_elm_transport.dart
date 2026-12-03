import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// A scripted ELM327 adapter living entirely in Dart. It answers standard AT
/// commands, Mode 01 PIDs, and DTC reads with deterministic values, closing the
/// full transport→engine→telemetry loop without hardware and doubles as the
/// transcript fixture for golden tests.
///
/// Per-command replies can be overridden via [replyOverrides] (uppercase
/// command → raw reply lines, without the closing prompt) to reproduce
/// failure paths such as `NO DATA` or `UNABLE TO CONNECT`.
class SimulatorElmConnection implements TransportConnection {
  SimulatorElmConnection({
    Random? random,
    Map<String, List<String>>? replyOverrides,
  }) : _random = random ?? Random(42),
       replyOverrides = replyOverrides ?? const <String, List<String>>{};

  static const Duration _replyDelay = Duration(milliseconds: 8);
  static const Duration _resetDelay = Duration(milliseconds: 40);

  final Random _random;

  /// Uppercase command → reply lines. An empty list makes the adapter never
  /// answer (timeout path).
  final Map<String, List<String>> replyOverrides;

  final StreamController<Uint8List> _controller = StreamController<Uint8List>();
  DateTime? _startedAt;
  bool _closed = false;
  bool _dtcsCleared = false;
  ObdProtocolSelection _protocol = ObdProtocolSelection.auto;
  final _timers = <Timer>{};

  @override
  Stream<Uint8List> get bytes => _controller.stream;

  @override
  Future<void> write(Uint8List data) async {
    if (_closed || _controller.isClosed) {
      throw StateError('Simulator transport closed');
    }
    final command = String.fromCharCodes(data).trim().toUpperCase();
    final startedAt = _startedAt ??= DateTime.now();
    final List<String> lines;
    final override = replyOverrides[command];
    if (override != null) {
      lines = override;
    } else {
      lines = _replyFor(command, startedAt);
    }
    if (lines.isEmpty) return; // simulate a silent adapter (timeout)
    final delay = command == 'ATZ' ? _resetDelay : _replyDelay;
    late final Timer timer;
    timer = Timer(delay, () {
      _timers.remove(timer);
      if (_closed || _controller.isClosed) return;
      final payload = '${lines.join('\r')}\r>';
      _controller.add(Uint8List.fromList(payload.codeUnits));
    });
    _timers.add(timer);
  }

  List<String> _replyFor(String command, DateTime startedAt) {
    if (command == 'ATD' || command == 'ATZ') {
      _protocol = ObdProtocolSelection.auto;
    }
    if (command == 'ATD') return const <String>['OK'];
    if (command == 'ATZ' || command == 'ATI') return const ['ELM327 v1.5'];
    if (command == 'ATDP') {
      return [_protocol.displayName ?? 'AUTO, ISO 15765-4 (CAN 11/500)'];
    }
    if (command == 'ATDPN') {
      return [
        _protocol == ObdProtocolSelection.auto ? 'A6' : '${_protocol.number}',
      ];
    }
    if (command.startsWith('ATSP')) {
      final selection = ObdProtocolSelection.values
          .where((protocol) => protocol.command == command)
          .firstOrNull;
      if (selection != null) _protocol = selection;
      return const ['OK'];
    }
    if (command.startsWith('AT')) {
      if (command == 'ATRV') {
        final seconds =
            DateTime.now().difference(startedAt).inMilliseconds / 1000.0;
        final volts = 13.8 + 0.3 * sin(seconds / 8);
        return <String>['${volts.toStringAsFixed(1)}V'];
      }
      return const <String>['OK'];
    }
    final seconds =
        DateTime.now().difference(startedAt).inMilliseconds / 1000.0;
    final noise = _random.nextDouble() - 0.5;
    final can = _protocol == ObdProtocolSelection.auto || _protocol.number >= 6;
    switch (command) {
      case '0100':
        return const ['41001E3F8001'];
      case '0120':
        return const ['412000020001'];
      case '0140':
        return const ['414040000010'];
      case '03':
        if (_dtcsCleared) return can ? const ['4300'] : const ['43 00 00'];
        return can
            ? const ['00A', '0: 43 04 01 33 04 20', '1: 41 23 C1 00']
            : const ['43 01 33 04 20 41 23', '43 C1 00'];
      case '07':
        if (_dtcsCleared) return can ? const ['4700'] : const ['47 00 00'];
        return can ? const ['47 01 03 01'] : const ['47 03 01'];
      case '0A':
        return can ? const ['4A00'] : const ['4A 00 00'];
      case '04':
        _dtcsCleared = true;
        return const ['44'];
      case '010B':
        return const ['410B2B'];
      case '010E':
        return const ['410E90'];
      case '0110':
        return const ['411004D2'];
      case '0111':
        return const ['411166'];
      case '012F':
        return const ['412F99'];
      case '0142':
        return const ['414235D4'];
      case '015C':
        return const ['415C8C'];
      case '0106':
        return const ['410684'];
      case '0107':
        return const ['41077C'];
      case '010C':
        final rpm =
            (900 + 1400 * (0.5 + 0.5 * sin(seconds / 2.8)) + noise * 80) * 4;
        final word = rpm.round().clamp(0, 0xFFFF);
        return <String>['410C${_hex(word >> 8)}${_hex(word & 0xFF)}'];
      case '010D':
        final speed = 42 + 18 * sin(seconds / 5.5) + noise * 2;
        return <String>['410D${_hex(speed.round().clamp(0, 255))}'];
      case '0105':
        final coolant = 88 + 3.5 * sin(seconds / 12) + 40;
        return <String>['4105${_hex(coolant.round().clamp(0, 255))}'];
      case '0104':
        final load = 24 + 18 * (0.5 + 0.5 * sin(seconds / 3.7)) + noise;
        return <String>[
          '4104${_hex((load * 255 / 100).round().clamp(0, 255))}',
        ];
      case '010F':
        final intake = 34 + 2 * sin(seconds / 10) + 40;
        return <String>['410F${_hex(intake.round().clamp(0, 255))}'];
      default:
        return const <String>['NO DATA'];
    }
  }

  String _hex(int value) =>
      value.toRadixString(16).padLeft(2, '0').toUpperCase();

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    unawaited(_controller.close());
  }
}

/// [TransportProvider] for the scripted adapter so discovery/connect flows
/// can be exercised end-to-end in tests and demos.
class SimulatorElmTransportProvider implements TransportProvider {
  const SimulatorElmTransportProvider();

  @override
  TransportType get type => TransportType.simulator;

  @override
  Stream<TransportEvent> get events => const Stream<TransportEvent>.empty();

  @override
  Future<List<TransportDevice>> discover() async => const <TransportDevice>[
    TransportDevice(
      id: 'sim-elm327',
      name: 'ELM327 transcript loopback',
      type: TransportType.simulator,
    ),
  ];

  @override
  Future<TransportConnection> connect(TransportDevice device) async {
    return SimulatorElmConnection();
  }
}
