import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';

void main() {
  test('requests both Android Bluetooth runtime permissions', () async {
    final gateway = _FakePermissionGateway();
    final service = PermissionService(gateway: gateway);

    final statuses = await service.requestForTransport(
      TransportType.bluetoothSpp,
    );

    expect(
      statuses.keys,
      containsAll(<AppPermissionKind>[
        AppPermissionKind.bluetoothScan,
        AppPermissionKind.bluetoothConnect,
      ]),
    );
    expect(
      gateway.requested,
      containsAll(<Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ]),
    );
  });
}

class _FakePermissionGateway implements PermissionGateway {
  final List<Permission> requested = <Permission>[];

  @override
  Future<PermissionStatus> status(Permission permission) async =>
      PermissionStatus.granted;

  @override
  Future<PermissionStatus> request(Permission permission) async {
    requested.add(permission);
    return PermissionStatus.granted;
  }

  @override
  Future<bool> openSettings() async => true;
}
