import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/platform/permissions/permission_service.dart';

void main() {
  test('paired SPP requests CONNECT without scanning or location', () async {
    final gateway = _FakePermissionGateway();
    final service = PermissionService(gateway: gateway);

    final statuses = await service.requestForTransport(
      TransportType.bluetoothSpp,
    );

    expect(
      statuses.keys,
      equals(<AppPermissionKind>[AppPermissionKind.bluetoothConnect]),
    );
    expect(
      gateway.requested,
      equals(<Permission>[Permission.bluetoothConnect]),
    );
  });

  for (final (api, permissions) in [
    (30, [Permission.locationWhenInUse]),
    (31, [Permission.bluetoothScan, Permission.bluetoothConnect]),
  ]) {
    test('BLE requests the required scan permissions on API $api', () async {
      final gateway = _FakePermissionGateway();
      final service = PermissionService(
        gateway: gateway,
        androidSdkInt: () async => api,
      );

      final statuses = await service.requestForTransport(TransportType.bleGatt);

      expect(gateway.requested, permissions);
      expect(statuses.values, everyElement(PermissionStatus.granted));
      expect(statuses, hasLength(permissions.length));
    });

    test('BLE requests only connection permissions on API $api', () async {
      final gateway = _FakePermissionGateway();
      final service = PermissionService(
        gateway: gateway,
        androidSdkInt: () async => api,
      );

      final statuses = await service.requestForTransport(
        TransportType.bleGatt,
        discovery: false,
      );

      expect(gateway.requested, [if (api >= 31) Permission.bluetoothConnect]);
      expect(statuses, {
        if (api >= 31)
          AppPermissionKind.bluetoothConnect: PermissionStatus.granted,
      });
    });
  }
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
