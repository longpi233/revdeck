import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class ConnectionController extends ChangeNotifier {
  ConnectionController(
    this._source, {
    this.simulationDelay = const Duration(milliseconds: 350),
  }) {
    final source = _source;
    if (source is TelemetryLifecycleSource) {
      _events = source.events.listen((event) {
        if (_disposed || _status == ConnectionStatus.disconnected) return;
        _status = event.status;
        _lastError = event.status == ConnectionStatus.failed
            ? event.message
            : null;
        _lastErrorCode = null;
        notifyListeners();
      });
    }
  }

  StreamSubscription<TransportEvent>? _events;
  final TelemetrySource _source;
  final Duration simulationDelay;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String? _lastError;
  String? _lastErrorCode;
  bool _disposed = false;
  int _generation = 0;
  Future<void> _sourceTail = Future<void>.value();

  ConnectionStatus get status => _status;
  String? get lastError => _lastError;
  String? get lastErrorCode => _lastErrorCode;
  bool get isReady => _status == ConnectionStatus.ready;
  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> _sourceOperation(Future<void> Function() operation) {
    final next = _sourceTail.then((_) => operation());
    _sourceTail = next.then<void>((_) {}, onError: (_, __) {});
    return next;
  }

  /// Starts the currently injected telemetry source without artificial
  /// delays. Transport discovery/connect and the ELM handshake are expected
  /// to happen inside [TelemetrySource.start]; the state machine walks
  /// connecting → handshaking → ready around it.
  Future<void> connect() async {
    if (_disposed ||
        isReady ||
        _status == ConnectionStatus.connecting ||
        _status == ConnectionStatus.handshaking) {
      return;
    }
    final generation = ++_generation;
    _lastError = null;
    _lastErrorCode = null;
    _status = ConnectionStatus.connecting;
    notifyListeners();
    try {
      await _sourceOperation(() async {
        if (!_current(generation)) return;
        _status = ConnectionStatus.handshaking;
        notifyListeners();
        if (_current(generation)) await _source.start();
      });
      if (!_current(generation)) return;
      if (_source is! TelemetryLifecycleSource) {
        _status = ConnectionStatus.ready;
      }
    } on Object catch (error) {
      if (!_current(generation)) return;
      _status = ConnectionStatus.failed;
      _lastError = error.toString();
      _lastErrorCode = error is PlatformException ? error.code : null;
    }
    if (_current(generation)) notifyListeners();
  }

  Future<void> connectSimulator() async {
    if (_disposed ||
        isReady ||
        _status == ConnectionStatus.connecting ||
        _status == ConnectionStatus.handshaking) {
      return;
    }
    final generation = ++_generation;
    _lastError = null;
    _lastErrorCode = null;
    _status = ConnectionStatus.connecting;
    notifyListeners();
    try {
      await Future<void>.delayed(simulationDelay);
      if (!_current(generation)) return;
      _status = ConnectionStatus.handshaking;
      notifyListeners();
      await Future<void>.delayed(simulationDelay);
      if (!_current(generation)) return;
      await _sourceOperation(() async {
        if (_current(generation)) await _source.start();
      });
      if (!_current(generation)) return;
      _status = ConnectionStatus.ready;
    } on Object catch (error) {
      if (!_current(generation)) return;
      _status = ConnectionStatus.failed;
      _lastError = error.toString();
    }
    if (_current(generation)) notifyListeners();
  }

  Future<void> disconnect() async {
    if (_disposed) return;
    final generation = ++_generation;
    _status = ConnectionStatus.disconnected;
    _lastError = null;
    _lastErrorCode = null;
    notifyListeners();
    try {
      // Ordered after an already started open; a later connection cannot be
      // stopped accidentally by an older disconnect completion.
      if (_source is TelemetryLifecycleSource) {
        // Hardware stop must abort an in-flight handshake, not queue behind it.
        await _source.stop();
      } else {
        await _sourceOperation(_source.stop);
      }
    } on Object catch (error) {
      if (!_current(generation)) return;
      _status = ConnectionStatus.failed;
      _lastError = error.toString();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    _disposed = true;
    _generation++;
    super.dispose(); // Source lifetime belongs to telemetrySourceProvider.
  }
}
