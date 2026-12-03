import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/transport/wifi_tcp_transport.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  test('imported endpoints enforce host and decimal port validation', () async {
    final provider = WiFiTcpTransportProvider();
    for (final address in [
      '[localhost]:35000',
      'localhost:0x50',
      'localhost:+80',
    ]) {
      await expectLater(
        provider.connect(
          TransportDevice(
            id: 'imported',
            name: 'Imported Wi-Fi adapter',
            type: TransportType.wifiTcp,
            address: address,
          ),
        ),
        throwsFormatException,
      );
    }
  });

  test('manual endpoint validates before opening a socket', () {
    for (final host in [
      '',
      ' ',
      'tcp://192.168.0.1',
      'host/path',
      'bad:ipv6',
    ]) {
      expect(
        () => WiFiTcpTransportProvider.manualDevice(host, 35000),
        throwsFormatException,
      );
    }
    for (final port in [-1, 0, 65536]) {
      expect(
        () => WiFiTcpTransportProvider.manualDevice('localhost', port),
        throwsFormatException,
      );
    }
    expect(
      WiFiTcpTransportProvider.manualDevice(' ::1 ', 35000).address,
      '[::1]:35000',
    );
    expect(
      WiFiTcpTransportProvider.manualDevice('192.168.0.10', 35000).address,
      '192.168.0.10:35000',
    );
  });

  test(
    'TCP supports bytes, peer EOF, idempotent close and closed write rejection',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final peerFuture = server.first;
      final provider = WiFiTcpTransportProvider();
      final connection = await provider.connect(
        WiFiTcpTransportProvider.manualDevice('127.0.0.1', server.port),
      );
      final peer = await peerFuture;
      final received = connection.bytes.toList();
      final request = peer.first;
      await connection.write(Uint8List.fromList([65, 84, 13]));
      expect(await request, [65, 84, 13]);
      peer.add([79, 75, 13, 62]);
      await peer.flush();
      peer.destroy();
      expect((await received).expand((chunk) => chunk), [79, 75, 13, 62]);
      await connection.close();
      await connection.close();
      await expectLater(connection.write(Uint8List(1)), throwsStateError);
      await server.close();
    },
  );
}
