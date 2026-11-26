import 'package:permission_handler/permission_handler.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

enum AppPermissionKind {
  bluetoothScan,
  bluetoothConnect,
  location,
  notifications,
}

/// Centralizes runtime permission policy so feature pages never call a plugin
/// directly. The policy deliberately requests only what the selected
/// transport needs and leaves USB device authorization to Android's USB API.
class PermissionService {
  PermissionService({PermissionGateway? gateway})
    : _gateway = gateway ?? const PermissionHandlerGateway();

  final PermissionGateway _gateway;

  Future<PermissionStatus> status(AppPermissionKind kind) =>
      _gateway.status(_permissionFor(kind));

  Future<PermissionStatus> request(AppPermissionKind kind) =>
      _gateway.request(_permissionFor(kind));

  Future<Map<AppPermissionKind, PermissionStatus>> requestForTransport(
    TransportType transport,
  ) async {
    final kinds = switch (transport) {
      // Paired-device enumeration uses CONNECT, not discovery/SCAN/location.
      TransportType.bluetoothSpp => <AppPermissionKind>[
        AppPermissionKind.bluetoothConnect,
      ],
      TransportType.bleGatt => <AppPermissionKind>[
        AppPermissionKind.bluetoothScan,
        AppPermissionKind.bluetoothConnect,
      ],
      TransportType.wifiTcp || TransportType.simulator => <AppPermissionKind>[],
      TransportType.usbSerial => <AppPermissionKind>[],
    };

    final result = <AppPermissionKind, PermissionStatus>{};
    for (final kind in kinds) {
      result[kind] = await request(kind);
    }
    return result;
  }

  Future<bool> openSettings() => _gateway.openSettings();

  Permission _permissionFor(AppPermissionKind kind) => switch (kind) {
    AppPermissionKind.bluetoothScan => Permission.bluetoothScan,
    AppPermissionKind.bluetoothConnect => Permission.bluetoothConnect,
    AppPermissionKind.location => Permission.locationWhenInUse,
    AppPermissionKind.notifications => Permission.notification,
  };
}

abstract interface class PermissionGateway {
  Future<PermissionStatus> status(Permission permission);
  Future<PermissionStatus> request(Permission permission);
  Future<bool> openSettings();
}

class PermissionHandlerGateway implements PermissionGateway {
  const PermissionHandlerGateway();

  @override
  Future<PermissionStatus> status(Permission permission) => permission.status;

  @override
  Future<PermissionStatus> request(Permission permission) =>
      permission.request();

  @override
  Future<bool> openSettings() => openAppSettings();
}
