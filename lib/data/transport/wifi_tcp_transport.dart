import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Wi-Fi ELM327 adapters (the common "WiFi OBD-II" boxes) expose a raw TCP
/// socket that speaks the same line protocol as Bluetooth SPP, so this
/// provider is pure Dart and shares the [TransportConnection] seam.
class WiFiTcpTransportProvider implements CancellableTransportProvider {
  WiFiTcpTransportProvider({this.connectTimeout = const Duration(seconds: 6)});

  final Duration connectTimeout;
  ConnectionTask<Socket>? _opening;
  int _generation = 0;
  @override
  Future<void> cancelPendingConnect() async {
    ++_generation;
    _opening?.cancel();
    _opening = null;
  }

  @override
  TransportType get type => TransportType.wifiTcp;

  @override
  Stream<TransportEvent> get events => const Stream<TransportEvent>.empty();

  @override
  Future<List<TransportDevice>> discover() async {
    // Wi-Fi adapters cannot be discovered passively; the user enters
    // host:port on the connections page.
    return const <TransportDevice>[];
  }

  /// Builds a device handle from user input, e.g. `192.168.0.10:35000`.
  static TransportDevice manualDevice(String host, int port) {
    host = host.trim();
    final bracketed = host.startsWith('[') && host.endsWith(']');
    if (bracketed) {
      host = host.substring(1, host.length - 1);
    }
    final ip = InternetAddress.tryParse(host);
    final validHost = bracketed
        ? ip?.type == InternetAddressType.IPv6
        : ip != null || _isHostname(host);
    if (!validHost || port < 1 || port > 65535) {
      throw const FormatException('Invalid Wi-Fi host or port');
    }
    final endpoint = host.contains(':') ? '[$host]:$port' : '$host:$port';
    return TransportDevice(
      id: 'wifi-$host-$port',
      name: endpoint,
      type: TransportType.wifiTcp,
      address: endpoint,
    );
  }

  static final _hostnameLabel = RegExp(
    r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
  );
  static final _numericHost = RegExp(r'^[0-9.]+$');

  static bool _isHostname(String host) {
    final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
    return name.length <= 253 &&
        !_numericHost.hasMatch(name) &&
        name.split('.').every(_hostnameLabel.hasMatch);
  }

  @override
  Future<TransportConnection> connect(TransportDevice device) async {
    if (device.type != type) {
      throw const FormatException('Wrong transport type');
    }
    final address = device.address ?? '';
    final separator = address.lastIndexOf(':');
    if (separator <= 0 || separator == address.length - 1) {
      throw const FormatException('Wi-Fi adapter address must be host:port');
    }
    final rawHost = address.substring(0, separator);
    final rawPort = address.substring(separator + 1);
    final port = RegExp(r'^[0-9]+$').hasMatch(rawPort)
        ? int.tryParse(rawPort)
        : null;
    if (port == null || port <= 0 || port > 65535) {
      throw const FormatException('Wi-Fi adapter port is invalid');
    }
    final validated = manualDevice(rawHost, port);
    final host = Uri.parse('tcp://${validated.address}').host;
    final generation = ++_generation;
    ConnectionTask<Socket>? task;
    // Includes DNS/startConnect; its eventual task must still be cancelled if
    // resolution finishes after the caller's deadline or cancellation.
    final pending = Socket.startConnect(host, port).then((value) {
      task = value;
      if (generation != _generation) {
        value.cancel();
      } else {
        _opening = value;
      }
      return value.socket.then((socket) {
        // Future.timeout cannot cancel the original Future; destroy any socket
        // that succeeds after cancellation/deadline, even if nobody awaits it.
        if (generation != _generation) {
          socket.destroy();
          throw StateError('TCP connection cancelled');
        }
        return socket;
      });
    });
    try {
      final socket = await pending.timeout(connectTimeout);
      if (generation != _generation) {
        socket.destroy();
        throw StateError('TCP connection cancelled');
      }
      return SocketTransportConnection(socket);
    } on Object {
      if (generation == _generation) ++_generation;
      task?.cancel();
      rethrow;
    } finally {
      if (identical(_opening, task)) _opening = null;
    }
  }
}

class SocketTransportConnection implements TransportConnection {
  SocketTransportConnection(this._socket);

  final Socket _socket;
  bool _closed = false;

  @override
  Stream<Uint8List> get bytes =>
      _socket.map<Uint8List>((List<int> chunk) => Uint8List.fromList(chunk));

  @override
  Future<void> write(Uint8List data) async {
    if (_closed) throw StateError('Socket transport is closed');
    _socket.add(data);
    await _socket.flush();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _socket.destroy();
  }
}
