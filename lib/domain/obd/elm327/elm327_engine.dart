import 'dart:async';
import 'dart:typed_data';

import 'package:obd_dashboard/domain/obd/obd_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Standard ELM327 bring-up transcript. The order follows common adapter
/// behaviour: restore defaults, warm reset, then silence the echo/line
/// decorations before enabling automatic protocol detection.
const List<String> kElm327DefaultInitSequence = <String>[
  'ATD', // restore defaults (echo re-enabled by definition)
  'ATZ', // reset; adapters answer with their identity string
  'ATE0', // echo off
  'ATL0', // linefeeds off
  'ATS0', // spaces off
  'ATH0', // headers off
  'ATSP0', // automatic protocol detection
];

/// Why an exchange failed, derived from ELM error tokens.
enum ElmErrorKind {
  none,
  noData,
  unsupported,
  busError,
  unableToConnect,
  busy,
  interrupted,
}

class ElmInitException implements Exception {
  const ElmInitException(this.command, this.kind, this.raw);

  final String command;
  final ElmErrorKind kind;
  final String raw;

  @override
  String toString() => 'ElmInitException($command, $kind, "$raw")';
}

/// Result of one raw command/response exchange over the byte pipe.
class ElmExchange {
  const ElmExchange({
    required this.command,
    required this.lines,
    required this.errorKind,
    required this.latency,
    required this.timedOut,
  });

  final String command;
  final List<String> lines;
  final ElmErrorKind errorKind;
  final Duration latency;
  final bool timedOut;

  String get rawText => lines.join('\n');
}

/// Owns the byte framing for an ELM327 adapter: writes CR-terminated
/// commands, collects the reply up to the `>` prompt, strips echo and
/// informational lines, and classifies ELM error tokens.
///
/// The engine is transport agnostic: it only sees a [TransportConnection],
/// so Bluetooth SPP, Wi-Fi TCP, USB serial and loopback adapters are all
/// interchangeable behind the same protocol layer.
class Elm327ProtocolEngine implements ObdProtocolEngine {
  Elm327ProtocolEngine(
    this._connection, {
    this.requestTimeout = const Duration(seconds: 3),
    this.resetTimeout = const Duration(seconds: 6),
    List<String>? initSequence,
  }) : _initSequence = initSequence ?? kElm327DefaultInitSequence;

  static const String _prompt = '>';
  static const Map<String, ElmErrorKind> _errorTokens = <String, ElmErrorKind>{
    'NO DATA': ElmErrorKind.noData,
    'UNABLE TO CONNECT': ElmErrorKind.unableToConnect,
    'CAN ERROR': ElmErrorKind.busError,
    'BUS ERROR': ElmErrorKind.busError,
    'BUS INIT': ElmErrorKind.busError,
    'FB ERROR': ElmErrorKind.busError,
    'DATA ERROR': ElmErrorKind.busError,
    'BUFFER FULL': ElmErrorKind.busy,
    'STOPPED': ElmErrorKind.interrupted,
  };

  final TransportConnection _connection;
  final Duration requestTimeout;
  final Duration resetTimeout;
  final List<String> _initSequence;

  String _pending = '';
  Completer<String>? _replyCompleter;
  StreamSubscription<Uint8List>? _subscription;
  bool _initialized = false;
  bool _closed = false;
  Future<void> _tail = Future<void>.value();
  Future<void>? _initializing;
  Future<void>? _closing;
  int _queued = 0;
  static const int maxFrameBytes = 16384;
  static const int maxQueuedCommands = 32;

  // Public exchanges cannot inject arbitrary bus writes or command separators.
  bool _isReadOnlyCommand(String command) =>
      kElm327DefaultInitSequence.contains(command) ||
      command == 'ATRV' ||
      RegExp(r'^01[0-9A-F]{2}$').hasMatch(command);

  bool get isInitialized => _initialized;

  void _ensureListening() {
    if (_subscription != null || _closed) return;
    _subscription = _connection.bytes.listen(
      _onBytes,
      onError: (Object error) => _terminate(error),
      onDone: () => _terminate(const ElmConnectionClosedException()),
    );
  }

  void _onBytes(Uint8List chunk) {
    if (_closed || _replyCompleter == null) return; // discard unsolicited input
    _pending += String.fromCharCodes(chunk);
    if (_pending.length > maxFrameBytes) {
      _terminate(StateError('ELM response exceeds frame budget'));
      return;
    }
    final end = _pending.indexOf(_prompt);
    if (end < 0) return;
    final reply = _pending.substring(0, end);
    _pending = '';
    final completer = _replyCompleter;
    _replyCompleter = null;
    completer?.complete(reply);
  }

  void _failPending(Object error) {
    final completer = _replyCompleter;
    _replyCompleter = null;
    _pending = '';
    completer?.completeError(error);
  }

  void _terminate(Object error) {
    _failPending(error);
    unawaited(close().catchError((Object _) {}));
  }

  Future<ElmExchange> exchange(String command, {Duration? timeout}) {
    command = command.toUpperCase();
    if (!_isReadOnlyCommand(command)) {
      return Future.error(
        ArgumentError('Command is outside the read-only allowlist'),
      );
    }
    if (_closed) return Future.error(const ElmConnectionClosedException());
    if (_queued >= maxQueuedCommands) {
      return Future.error(StateError('ELM request queue is full'));
    }
    _queued++;
    final next = _tail.then(
      (_) => _exchange(command, timeout ?? requestTimeout),
    );
    _tail = next.then<void>(
      (_) {
        _queued--;
      },
      onError: (Object _, StackTrace __) {
        _queued--;
      },
    );
    return next;
  }

  Future<ElmExchange> _exchange(String command, Duration timeout) async {
    if (_closed) throw const ElmConnectionClosedException();
    _ensureListening();
    final reply = Completer<String>();
    _replyCompleter = reply;
    _pending = '';
    final watch = Stopwatch()..start();
    try {
      // Install both error handlers immediately. Timeout covers write AND read;
      // a stalled native write must not keep the queue alive forever.
      final results = await Future.wait<Object?>([
        reply.future,
        Future<void>.sync(
          () => _connection.write(Uint8List.fromList('$command\r'.codeUnits)),
        ),
      ], eagerError: true).timeout(timeout);
      final lines = _cleanReply(results.first as String, command);
      return ElmExchange(
        command: command,
        lines: lines,
        errorKind: _classify(lines),
        latency: watch.elapsed,
        timedOut: false,
      );
    } on TimeoutException {
      // There are no request IDs on this wire. Clearing a buffer cannot stop a
      // late reply from satisfying the NEXT request. Fail closed, reconnect.
      await close();
      return ElmExchange(
        command: command,
        lines: const [],
        errorKind: ElmErrorKind.noData,
        latency: watch.elapsed,
        timedOut: true,
      );
    } on Object {
      await close();
      rethrow;
    } finally {
      watch.stop();
      if (identical(_replyCompleter, reply)) _replyCompleter = null;
    }
  }

  List<String> _cleanReply(String reply, String command) {
    final normalized = reply.replaceAll('\r', '\n').replaceAll('\x00', '');
    final lines = <String>[];
    for (final rawLine in normalized.split('\n')) {
      var line = rawLine.trim().toUpperCase();
      line = line.replaceFirst(RegExp(r'^SEARCHING\.*\s*'), '');
      line = line.replaceFirst(RegExp(r'^BUS INIT:\s*\.*OK\s*'), '');
      if (line.isEmpty) continue;
      if (line.toUpperCase() == command.toUpperCase()) continue; // echo
      if (line == _prompt) continue;
      if (line.isEmpty) continue;
      lines.add(line);
    }
    return lines;
  }

  ElmErrorKind _classify(List<String> lines) {
    for (final line in lines) {
      final upper = line.toUpperCase();
      for (final token in _errorTokens.entries) {
        if (upper.contains(token.key)) return token.value;
      }
      if (upper == '?') return ElmErrorKind.unsupported;
    }
    return ElmErrorKind.none;
  }

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    for (final command in _initSequence) {
      final result = await exchange(
        command,
        timeout: command == 'ATZ' ? resetTimeout : requestTimeout,
      );
      final valid =
          result.errorKind == ElmErrorKind.none &&
          !result.timedOut &&
          (command == 'ATZ'
              ? result.lines.any((line) => line.startsWith('ELM327'))
              : result.lines.contains('OK'));
      if (!valid) {
        await close();
        throw ElmInitException(command, result.errorKind, result.rawText);
      }
    }
    if (_closed) throw const ElmConnectionClosedException();
    _initialized = true;
  }

  @override
  Future<ObdResponse> execute(ObdRequest request) async {
    final command =
        (request.rawBytes != null
                ? String.fromCharCodes(request.rawBytes!)
                : '${request.service}${request.pid ?? ''}')
            .toUpperCase();
    final watch = Stopwatch()..start();
    // A closed connection propagates out: the transport is dead, and the
    // telemetry loop must surface that instead of a per-request quality.
    final exchangeResult = await exchange(command, timeout: request.timeout);
    watch.stop();
    final extracted = _extractPidPayload(command, exchangeResult.lines);
    // Only hex PID commands are expected to carry a payload; AT commands are
    // judged by their error tokens alone.
    final expectsPidPayload = RegExp(r'^[0-9A-F]{4}$').hasMatch(command);
    return ObdResponse(
      requestId: request.requestId,
      payload: extracted ?? Uint8List(0),
      rawText: exchangeResult.rawText,
      latency: watch.elapsed,
      quality: _qualityFor(
        exchangeResult,
        !expectsPidPayload || extracted != null,
      ),
    );
  }

  Uint8List? _extractPidPayload(String command, List<String> lines) {
    if (!RegExp(r'^01[0-9A-F]{2}$').hasMatch(command)) return null;
    final prefix = '41${command.substring(2)}';
    for (final line in lines) {
      // ATH0 is mandatory. Never strip arbitrary non-hex text and search for
      // the PID inside another ECU's payload or an error message.
      final hex = line.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      if (!RegExp(r'^[0-9A-F]+$').hasMatch(hex) ||
          !hex.startsWith(prefix) ||
          hex.length.isOdd) {
        continue;
      }
      final dataHex = hex.substring(prefix.length);
      if (dataHex.isEmpty) continue;
      return Uint8List.fromList([
        for (var i = 0; i < dataHex.length; i += 2)
          int.parse(dataHex.substring(i, i + 2), radix: 16),
      ]);
    }
    return null;
  }

  ResponseQuality _qualityFor(ElmExchange result, bool hasPayload) {
    if (result.timedOut) return ResponseQuality.timeout;
    switch (result.errorKind) {
      case ElmErrorKind.none:
        return hasPayload ? ResponseQuality.good : ResponseQuality.malformed;
      case ElmErrorKind.noData:
        return ResponseQuality.timeout;
      case ElmErrorKind.unsupported:
        return ResponseQuality.unsupported;
      case ElmErrorKind.busError:
      case ElmErrorKind.busy:
      case ElmErrorKind.interrupted:
        return ResponseQuality.malformed;
      case ElmErrorKind.unableToConnect:
        return ResponseQuality.negative;
    }
  }

  @override
  Future<void> close() {
    if (_closing != null) return _closing!;
    _closed = true;
    _initialized = false;
    _failPending(const ElmConnectionClosedException());
    return _closing = _release();
  }

  Future<void> _release() async {
    try {
      await _subscription?.cancel();
    } finally {
      _subscription = null;
      await _connection.close();
    }
  }
}

class ElmConnectionClosedException implements Exception {
  const ElmConnectionClosedException();

  @override
  String toString() => 'ELM connection closed';
}
