import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

class ConnectionController extends ChangeNotifier {
  ConnectionController(this._source);

  final TelemetrySource _source;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String? _lastError;

  ConnectionStatus get status => _status;
  String? get lastError => _lastError;
  bool get isReady => _status == ConnectionStatus.ready;

  Future<void> connectSimulator() async {
    if (isReady || _status == ConnectionStatus.connecting) return;
    _lastError = null;
    _status = ConnectionStatus.connecting;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 350));
    try {
      _status = ConnectionStatus.handshaking;
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await _source.start();
      _status = ConnectionStatus.ready;
    } catch (error) {
      _status = ConnectionStatus.failed;
      _lastError = error.toString();
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    await _source.stop();
    _status = ConnectionStatus.disconnected;
    notifyListeners();
  }
}
