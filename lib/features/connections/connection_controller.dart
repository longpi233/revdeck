import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class ConnectionController extends ChangeNotifier {
  ConnectionController(
    this._source, {
    this.simulationDelay = const Duration(milliseconds: 350),
  });

  final TelemetrySource _source;
  final Duration simulationDelay;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String? _lastError;
  bool _disposed = false;
  int _generation = 0;
  Future<void> _sourceTail = Future<void>.value();

  ConnectionStatus get status => _status;
  String? get lastError => _lastError;
  bool get isReady => _status == ConnectionStatus.ready;
  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> _sourceOperation(Future<void> Function() operation) {
    final next = _sourceTail.then((_) => operation());
    _sourceTail = next.then<void>((_) {}, onError: (_, __) {});
    return next;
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
    notifyListeners();
    try {
      // Ordered after an already started open; a later connection cannot be
      // stopped accidentally by an older disconnect completion.
      await _sourceOperation(_source.stop);
    } on Object catch (error) {
      if (!_current(generation)) return;
      _status = ConnectionStatus.failed;
      _lastError = error.toString();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose(); // Source lifetime belongs to telemetrySourceProvider.
  }
}
