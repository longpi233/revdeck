import 'dart:async';
import 'dart:typed_data';

import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_response_frames.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_dtc_decoder.dart';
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
class Elm327ProtocolEngine
    implements ObdProtocolEngine, ObdProtocolTermination, ObdDtcClearEngine {
  Elm327ProtocolEngine(
    this._connection, {
    this.requestTimeout = const Duration(seconds: 3),
    this.resetTimeout = const Duration(seconds: 6),
    List<String>? initSequence,
    ElmAdapterProfile? profile,
    ObdProtocolSelection protocolSelection = ObdProtocolSelection.auto,
    bool? queryProtocol,
  }) : _profile = profile ?? ElmAdapterProfile.elm327Standard,
       _queryProtocol = queryProtocol ?? (profile != null),
       _protocolSelection = protocolSelection,
       _initSequence = List.unmodifiable(
         initSequence ??
             [
               ...kElm327DefaultInitSequence.take(6),
               if (profile != null) ...['ATAT1', 'ATAL'],
               protocolSelection.command,
             ],
       );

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
  final ElmAdapterProfile _profile;
  final bool _queryProtocol;
  final ObdProtocolSelection _protocolSelection;
  final Completer<Object> _terminated = Completer<Object>();
  ElmAdapterInfo? _adapterInfo;
  bool _refreshProtocolAfterProbe = false;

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
  static const _allowedCommands = {
    'ATD',
    'ATZ',
    'ATI',
    'ATE0',
    'ATL0',
    'ATS0',
    'ATH0',
    'ATAL',
    'ATAT1',
    'ATDP',
    'ATDPN',
    'ATRV',
    '03',
    '07',
    '0A',
  };
  static final _mode01 = RegExp(r'^01[0-9A-F]{2}$');
  static final _protocolCommand = RegExp(r'^ATSP[0-9]$');

  bool _isReadOnlyCommand(String command) =>
      !command.contains(RegExp(r'[\r\n]')) &&
      (_allowedCommands.contains(command) ||
          _mode01.hasMatch(command) ||
          _protocolCommand.hasMatch(command));

  bool get isInitialized => _initialized;
  ElmAdapterInfo? get adapterInfo => _adapterInfo;

  @override
  Future<Object> get terminated => _terminated.future;

  void _completeTerminated(Object reason) {
    if (!_terminated.isCompleted) {
      _terminated.complete(reason);
    }
  }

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
    final end = chunk.indexOf(_prompt.codeUnitAt(0));
    final length = end < 0 ? chunk.length : end;
    if (_pending.length + length > maxFrameBytes) {
      _terminate(StateError('ELM response exceeds frame budget'));
      return;
    }
    _pending += String.fromCharCodes(chunk, 0, length);
    if (end < 0) return;
    final reply = _pending;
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
    _completeTerminated(error);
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
    return _enqueue(command, timeout ?? requestTimeout);
  }

  Future<ElmExchange> _enqueue(
    String command,
    Duration timeout, {
    void Function()? beforeSend,
  }) {
    if (_closed) return Future.error(const ElmConnectionClosedException());
    if (_queued >= maxQueuedCommands) {
      return Future.error(StateError('ELM request queue is full'));
    }
    _queued++;
    final next = _tail.then((_) {
      if (_closed) throw const ElmConnectionClosedException();
      beforeSend?.call();
      return _exchange(command, timeout);
    });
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
    final hadSubscription = _subscription != null;
    _ensureListening();
    if (!hadSubscription) {
      // Drain pre-buffered startup banners/prompts before installing the first
      // command's reply completer so unsolicited bytes are discarded cleanly.
      await Future<void>.microtask(() {});
      if (_closed) throw const ElmConnectionClosedException();
    }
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
    final normalized = reply.replaceAll('\r', '\n');
    final lines = <String>[];
    for (final rawLine in normalized.split('\n')) {
      var line = rawLine.trim().toUpperCase();
      line = line.replaceFirst(RegExp(r'^SEARCHING(?:\.+[ \t]*|$)'), '');
      line = line.replaceFirst(RegExp(r'^BUS INIT:\s*\.*OK\s*'), '');
      if (line.isEmpty) continue;
      if (line.replaceAll(RegExp(r'[ \t]+'), '') == command) continue; // echo
      lines.add(line);
    }
    return lines;
  }

  ElmErrorKind _classify(List<String> lines) {
    for (final line in lines) {
      final error = _errorTokens[line];
      if (error != null) return error;
      if (line.startsWith('BUS INIT:')) return ElmErrorKind.busError;
      if (line == '?') return ElmErrorKind.unsupported;
    }
    return ElmErrorKind.none;
  }

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    String? banner;
    var profile = _profile;
    var spacesOff = false;
    for (final step in _initSequence) {
      var command = step.toUpperCase();
      var result = await exchange(
        command,
        timeout: command == 'ATZ' ? resetTimeout : requestTimeout,
      );
      if (command == 'ATZ' && _isOk(result)) {
        command = 'ATI';
        result = await exchange(command);
      }
      if (command == 'ATZ' || command == 'ATI') {
        final identity = result.lines.where(ElmAdapterProfile.recognizesBanner);
        if (result.errorKind != ElmErrorKind.none || identity.isEmpty) {
          await _failInit(result);
        }
        banner = identity.first;
        profile = _profile.resolve(banner);
        spacesOff = false;
      } else if (!_isOk(result)) {
        if (!profile.isOptional(command) ||
            result.errorKind != ElmErrorKind.unsupported) {
          await _failInit(result);
        }
      } else if (command == 'ATS0') {
        spacesOff = true;
      }
    }
    if (banner != null) {
      _adapterInfo = ElmAdapterInfo(
        adapterBanner: banner,
        profileId: profile.name,
        supportsSpacesOff: spacesOff,
        protocolNumber: _protocolSelection == ObdProtocolSelection.auto
            ? null
            : _protocolSelection.number,
      );
      if (_queryProtocol) {
        await _readProtocol();
        _refreshProtocolAfterProbe =
            _protocolSelection == ObdProtocolSelection.auto;
      }
    }
    if (_closed) throw const ElmConnectionClosedException();
    _initialized = true;
  }

  bool _isOk(ElmExchange result) =>
      result.errorKind == ElmErrorKind.none &&
      result.lines.length == 1 &&
      result.lines.single == 'OK';

  Future<Never> _failInit(ElmExchange result) async {
    await close();
    throw ElmInitException(result.command, result.errorKind, result.rawText);
  }

  Future<void> _readProtocol() async {
    final info = _adapterInfo!;
    final dp = await exchange('ATDP');
    if (dp.timedOut) await _failInit(dp);
    final dpn = await exchange('ATDPN');
    if (dpn.timedOut) await _failInit(dpn);
    final description =
        dp.errorKind == ElmErrorKind.none && dp.lines.length == 1
        ? dp.lines.single
        : null;
    final protocol = dpn.errorKind == ElmErrorKind.none && dpn.lines.length == 1
        ? RegExp(r'^A?([0-9A-C])$').firstMatch(dpn.lines.single)
        : null;
    final number = int.tryParse(protocol?[1] ?? '', radix: 16);
    _adapterInfo = ElmAdapterInfo(
      adapterBanner: info.adapterBanner,
      profileId: info.profileId,
      supportsSpacesOff: info.supportsSpacesOff,
      detectedProtocol:
          description == null || description == 'OK' || description == 'AUTO'
          ? info.detectedProtocol
          : description,
      protocolNumber: number == null || number == 0
          ? info.protocolNumber
          : number,
    );
  }

  @override
  Future<ObdResponse> execute(ObdRequest request) async {
    if (request.service.toUpperCase() == '04') {
      throw ArgumentError('Mode 04 is unavailable in generic requests');
    }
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
    final dtcMode = _dtcModes[command];
    List<Uint8List>? frames;
    final expectsPayload = _mode01.hasMatch(command) || dtcMode != null;
    if (expectsPayload) {
      frames = _extractPayloads(
        command,
        _positiveReplyLines(exchangeResult.lines, command),
        dtcMode,
      );
    }
    var quality = frames == null
        ? _qualityFor(exchangeResult, !expectsPayload)
        : ResponseQuality.good;
    if (dtcMode != null && !exchangeResult.timedOut && frames == null) {
      if (exchangeResult.errorKind == ElmErrorKind.noData) {
        quality = exchangeResult.rawText == 'NO DATA'
            ? ResponseQuality.good
            : ResponseQuality.malformed;
      } else if (quality == ResponseQuality.malformed &&
          _isUnsupportedDtcReply(dtcMode, exchangeResult.lines)) {
        quality = ResponseQuality.unsupported;
      }
    }
    if (command == '0100' &&
        _refreshProtocolAfterProbe &&
        quality == ResponseQuality.good &&
        frames!.any((frame) => frame.length == 4)) {
      _refreshProtocolAfterProbe = false;
      await _readProtocol();
    }
    return ObdResponse(
      requestId: request.requestId,
      payload: frames?.first ?? Uint8List(0),
      payloadFrames: frames,
      rawText: exchangeResult.rawText,
      latency: watch.elapsed,
      quality: quality,
    );
  }

  @override
  Future<ObdResponse> clearDiagnosticCodes({
    required void Function() beforeSend,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (!_initialized) throw StateError('ELM session is not initialized');

    final result = await _enqueue('04', timeout, beforeSend: beforeSend);
    var quality = _qualityFor(result, false);
    if (result.errorKind == ElmErrorKind.none && !result.timedOut) {
      try {
        final frames = parseElmResponseFrames(result.lines);
        if (frames.isNotEmpty &&
            frames.every(
              (frame) => frame.bytes.length == 1 && frame.bytes.single == 0x44,
            )) {
          quality = ResponseQuality.good;
        }
      } on FormatException {
        // An adapter acknowledgment alone does not confirm an ECU clear.
      }
    }
    return ObdResponse(
      requestId: 'dtc_clear',
      payload: quality == ResponseQuality.good
          ? Uint8List.fromList([0x44])
          : Uint8List(0),
      rawText: result.rawText,
      latency: result.latency,
      quality: quality,
    );
  }

  static final _dtcModes = {
    for (final mode in ObdDtcMode.values) mode.command: mode,
  };

  static List<String> _positiveReplyLines(List<String> lines, String command) {
    final service = command.substring(0, 2);
    final negative = RegExp('^7F[ \\t]*$service[ \\t]*[0-9A-F]{2}\$');
    // A negative reply from a second ECU must not hide a positive one.
    // Keep bus and framing errors so a partial transcript is still rejected.
    return [
      for (final line in lines)
        if (!negative.hasMatch(line)) line,
    ];
  }

  List<Uint8List>? _extractPayloads(
    String command,
    List<String> lines,
    ObdDtcMode? dtcMode,
  ) {
    try {
      final frames = parseElmResponseFrames(lines);
      if (frames.isEmpty) return null;
      if (dtcMode != null) {
        ObdDtcDecoder.decodeFrames(dtcMode, frames, can: _adapterInfo?.usesCan);
        return [for (final frame in frames) frame.bytes];
      }
      final pid = int.parse(command.substring(2), radix: 16);
      // A truncated positive speed reply from one ECU must not be dropped
      // before checking speed-frame length behind a second ECU's zero reading.
      if (pid == 0x0D &&
          frames.any(
            (frame) =>
                frame.bytes.isNotEmpty &&
                frame.bytes[0] == 0x41 &&
                frame.bytes.length < 2,
          )) {
        return null;
      }
      final matching = [
        for (final frame in frames)
          if (frame.bytes.length >= 2 &&
              frame.bytes[0] == 0x41 &&
              frame.bytes[1] == pid)
            frame.bytes,
      ];
      // A truncated speed reply must not disappear behind a second ECU's
      // stationary reply.
      if (pid == 0x0D && matching.any((bytes) => bytes.length != 3)) {
        return null;
      }
      final payloads = [
        for (final bytes in matching)
          if (bytes.length > 2) Uint8List.sublistView(bytes, 2),
      ];
      return payloads.isEmpty ? null : payloads;
    } on FormatException {
      return null;
    }
  }

  bool _isUnsupportedDtcReply(ObdDtcMode mode, List<String> lines) =>
      lines.isNotEmpty &&
      lines.every(
        (line) => RegExp(
          '^7F[ \\t]*${mode.command}[ \\t]*(?:11|12)\$',
        ).hasMatch(line),
      );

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
    _completeTerminated(const ElmConnectionClosedException());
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
