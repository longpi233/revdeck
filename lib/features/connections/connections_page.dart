import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/data/transport/wifi_tcp_transport.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/elm_adapter_details.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';

enum _Adapter { simulator, loopback, bluetooth, ble, usb, wifi }

const _wifiPresets = [
  ('192.168.0.10', 35000),
  ('192.168.0.10', 23),
  ('192.168.1.1', 35000),
];
const _usbBaudRates = [38400, 115200, 500000];

class ConnectionsPage extends ConsumerStatefulWidget {
  const ConnectionsPage({super.key});
  @override
  ConsumerState<ConnectionsPage> createState() => _ConnectionsPageState();
}

class _ConnectionsPageState extends ConsumerState<ConnectionsPage> {
  late _Adapter _adapter;
  final _host = TextEditingController(text: '192.168.0.10');
  final _port = TextEditingController(text: '35000');
  final _discovered = <TransportType, List<TransportDevice>>{};
  final _selected = <TransportType, TransportDevice>{};
  CancellableTransportDiscovery? _activeDiscovery;
  bool _working = false;
  int _operation = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final device = ref.read(selectedObdDeviceProvider);
    _adapter = switch (device?.type) {
      TransportType.bluetoothSpp => _Adapter.bluetooth,
      TransportType.bleGatt => _Adapter.ble,
      TransportType.usbSerial => _Adapter.usb,
      TransportType.wifiTcp => _Adapter.wifi,
      TransportType.simulator => _Adapter.loopback,
      null => _Adapter.simulator,
    };
    if (device != null &&
        (_usesBluetooth(device.type) ||
            device.type == TransportType.usbSerial)) {
      _discovered[device.type] = [device];
      _selected[device.type] = device;
    }
    if (_adapter == _Adapter.wifi && device?.address != null) {
      final uri = Uri.parse('tcp://${device!.address}');
      _host.text = uri.host;
      _port.text = '${uri.port}';
    }
  }

  @override
  void dispose() {
    _operation++;
    unawaited(_cancelDiscovery());
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  bool _current(int operation) => mounted && operation == _operation;

  bool _usesBluetooth(TransportType type) =>
      type == TransportType.bluetoothSpp || type == TransportType.bleGatt;

  Future<void> _cancelDiscovery() async {
    final discovery = _activeDiscovery;
    _activeDiscovery = null;
    try {
      await discovery?.cancelPendingDiscovery();
    } on Object {
      // The scan also stops at its native deadline or on engine detach.
    }
  }

  Future<bool> _bluetoothPermission(
    TransportType type,
    int operation, {
    required bool discovery,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(permissionServiceProvider)
        .requestForTransport(type, discovery: discovery);
    if (result.values.every((status) => status.isGranted)) return true;
    if (_current(operation)) {
      setState(() {
        _error = type == TransportType.bleGatt
            ? l10n.obdBlePermission
            : l10n.obdBluetoothPermission;
      });
    }
    return false;
  }

  Future<void> _discover(TransportType type) async {
    final operation = ++_operation;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (_usesBluetooth(type) &&
          !await _bluetoothPermission(type, operation, discovery: true)) {
        return;
      }
      if (!_current(operation)) return;
      final provider = ref.read(obdTransportFactoriesProvider)[type]!();
      if (provider is CancellableTransportDiscovery) {
        _activeDiscovery = provider;
      }
      final devices = await provider.discover();
      if (!_current(operation)) return;
      setState(() {
        final selectedId = _selected[type]?.id;
        _discovered[type] = devices;
        if (devices.isEmpty) {
          _selected.remove(type);
        } else {
          _selected[type] =
              devices.where((device) => device.id == selectedId).firstOrNull ??
              devices.first;
        }
      });
    } on Object {
      if (_current(operation)) {
        setState(() {
          _error = switch (type) {
            TransportType.bluetoothSpp => l10n.obdDiscoveryFailed,
            TransportType.bleGatt => l10n.obdBleDiscoveryFailed,
            _ => l10n.obdUsbDiscoveryFailed,
          };
        });
      }
    } finally {
      if (_current(operation)) {
        _activeDiscovery = null;
        setState(() => _working = false);
      }
    }
  }

  Future<void> _connect() async {
    final operation = ++_operation;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      TransportDevice? device;
      switch (_adapter) {
        case _Adapter.simulator:
          break;
        case _Adapter.loopback:
          device = const TransportDevice(
            id: 'loopback',
            name: 'ELM327 loopback',
            type: TransportType.simulator,
          );
        case _Adapter.bluetooth || _Adapter.ble:
          final type = _adapter == _Adapter.ble
              ? TransportType.bleGatt
              : TransportType.bluetoothSpp;
          device = _selected[type];
          if (device == null) {
            setState(() {
              _error = type == TransportType.bleGatt
                  ? l10n.obdSelectBle
                  : l10n.obdSelectPaired;
            });
            return;
          }
          if (!await _bluetoothPermission(type, operation, discovery: false) ||
              !_current(operation)) {
            return;
          }
        case _Adapter.usb:
          device = _selected[TransportType.usbSerial];
          final address = device?.address;
          if (address == null) {
            setState(() => _error = l10n.obdSelectUsb);
            return;
          }
          final granted = await ref
              .read(androidTransportBridgeProvider)
              .requestUsbPermission(address);
          if (!_current(operation)) return;
          if (!granted) {
            setState(() => _error = l10n.obdUsbPermission);
            return;
          }
        case _Adapter.wifi:
          final port = _port.text.trim();
          device = WiFiTcpTransportProvider.manualDevice(
            _host.text,
            RegExp(r'^[0-9]+$').hasMatch(port) ? int.tryParse(port) ?? 0 : 0,
          );
      }
      final recording = ref.read(recordingControllerProvider);
      if (recording.isRecording) {
        final stopped = await recording.stopRecording();
        if (!_current(operation)) return;
        if (!stopped && recording.isRecording) {
          setState(() => _error = l10n.recordingOperationFailed);
          return;
        }
      }
      final previous = ref.read(connectionControllerProvider);
      await previous.disconnect();
      if (!_current(operation)) return;
      ref.read(telemetrySourceOverrideProvider.notifier).state = null;
      ref.read(selectedObdDeviceProvider.notifier).state = device;
      final controller = ref.read(connectionControllerProvider);
      await controller.connect();
    } on FormatException {
      if (_current(operation)) setState(() => _error = l10n.obdInvalidEndpoint);
    } on Object {
      if (_current(operation)) setState(() => _error = l10n.obdSessionFailed);
    } finally {
      if (_current(operation)) setState(() => _working = false);
    }
  }

  Future<void> _disconnect() async {
    final operation = ++_operation;
    final l10n = AppLocalizations.of(context);
    unawaited(_cancelDiscovery());
    final recording = ref.read(recordingControllerProvider);
    if (recording.isRecording) {
      setState(() {
        _working = true;
        _error = null;
      });
      try {
        final stopped = await recording.stopRecording();
        if (!_current(operation)) return;
        if (!stopped && recording.isRecording) {
          setState(() => _error = l10n.recordingOperationFailed);
          return;
        }
      } finally {
        if (_current(operation)) setState(() => _working = false);
      }
    } else {
      setState(() {
        _working = false;
        _error = null;
      });
    }
    await ref.read(connectionControllerProvider).disconnect();
  }

  Widget _devicesSection(
    AppLocalizations l10n,
    TransportType type,
    bool locked,
  ) {
    final bluetooth = type == TransportType.bluetoothSpp;
    final ble = type == TransportType.bleGatt;
    final devices = _discovered[type] ?? const <TransportDevice>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bluetooth) Text(l10n.obdPairedHelp),
        OutlinedButton.icon(
          onPressed: locked ? null : () => _discover(type),
          icon: const Icon(Icons.refresh),
          label: Text(switch (type) {
            TransportType.bluetoothSpp => l10n.obdRefreshPaired,
            TransportType.bleGatt => l10n.obdScanBle,
            _ => l10n.obdRefreshUsb,
          }),
        ),
        if (devices.isEmpty)
          Text(switch (type) {
            TransportType.bluetoothSpp => l10n.obdNoPaired,
            TransportType.bleGatt => l10n.obdNoBle,
            _ => l10n.obdNoUsb,
          })
        else
          DropdownButtonFormField<String>(
            key: ValueKey((type, devices.map((device) => device.id).join(','))),
            initialValue: _selected[type]?.id,
            isExpanded: true,
            isDense: false,
            itemHeight: null,
            items: [
              for (final device in devices)
                DropdownMenuItem(
                  value: device.id,
                  child: bluetooth
                      ? Text(
                          device.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : _deviceLabel(
                          device,
                          ble ? device.gattProfile : device.chipFamily,
                        ),
                ),
            ],
            onChanged: locked
                ? null
                : (id) => setState(
                    () => _selected[type] = devices.firstWhere(
                      (device) => device.id == id,
                    ),
                  ),
          ),
      ],
    );
  }

  Widget _deviceLabel(TransportDevice device, String? profile) {
    final details = [profile, device.address].whereType<String>().join(' · ');
    return Tooltip(
      message: '${device.name} · $details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(device.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            details,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _usbBaudSelector(AppLocalizations l10n, bool locked) {
    final rate = ref.watch(selectedUsbBaudRateProvider);
    return DropdownButtonFormField<int>(
      key: const ValueKey('usb-baud-rate'),
      initialValue: rate,
      isExpanded: true,
      isDense: false,
      itemHeight: null,
      decoration: InputDecoration(labelText: l10n.obdUsbBaudRate),
      items: [
        for (final value in {..._usbBaudRates, rate})
          DropdownMenuItem(value: value, child: Text('$value')),
      ],
      onChanged: locked
          ? null
          : (value) {
              if (value != null) {
                ref.read(selectedUsbBaudRateProvider.notifier).state = value;
              }
            },
    );
  }

  List<Widget> _adapterSettings(AppLocalizations l10n, bool locked) {
    final profile = ref.watch(selectedAdapterProfileProvider);
    final protocol = ref.watch(selectedObdProtocolProvider);
    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<ElmAdapterProfile>(
        key: const ValueKey('adapter-profile'),
        initialValue: profile,
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        decoration: InputDecoration(labelText: l10n.obdAdapterProfile),
        items: [
          for (final value in ElmAdapterProfile.values)
            DropdownMenuItem(
              value: value,
              child: Text(
                switch (value) {
                  ElmAdapterProfile.auto => l10n.obdProfileAuto,
                  ElmAdapterProfile.elm327Standard => l10n.obdProfileStandard,
                  ElmAdapterProfile.elm327CloneSafe => l10n.obdProfileCloneSafe,
                  ElmAdapterProfile.obdGateVgate => l10n.obdProfileObdGate,
                  ElmAdapterProfile.stnObdLink => l10n.obdProfileStn,
                },
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: locked
            ? null
            : (value) {
                if (value != null) {
                  ref.read(selectedAdapterProfileProvider.notifier).state =
                      value;
                }
              },
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<ObdProtocolSelection>(
        key: const ValueKey('obd-protocol'),
        initialValue: protocol,
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        decoration: InputDecoration(labelText: l10n.obdProtocol),
        items: [
          for (final value in ObdProtocolSelection.values)
            DropdownMenuItem(
              value: value,
              child: Text(
                value.displayName == null
                    ? l10n.obdProtocolAuto
                    : '${value.command} · ${value.displayName}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: locked
            ? null
            : (value) {
                if (value != null) {
                  ref.read(selectedObdProtocolProvider.notifier).state = value;
                }
              },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(connectionControllerProvider);
    final source = ref.watch(telemetrySourceProvider);
    final simulator = source is SimulatorTelemetrySource ? source : null;
    final adapterInfo = controller.isReady && source is ObdTelemetrySource
        ? source.adapterInfo
        : null;
    final busy =
        _working ||
        controller.status == ConnectionStatus.connecting ||
        controller.status == ConnectionStatus.handshaking;
    final locked = busy || controller.isReady;
    final status = switch (controller.status) {
      ConnectionStatus.ready => l10n.connectionReady,
      ConnectionStatus.connecting => l10n.connecting,
      ConnectionStatus.handshaking => l10n.handshaking,
      ConnectionStatus.failed => l10n.connectionFailed,
      _ => l10n.disconnected,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.obdConnectionTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(status, key: const ValueKey('connection-status')),
                if (adapterInfo != null) ElmAdapterDetails(info: adapterInfo),
                const SizedBox(height: 16),
                DropdownButtonFormField<_Adapter>(
                  key: const ValueKey('adapter-selector'),
                  initialValue: _adapter,
                  isExpanded: true,
                  isDense: false,
                  itemHeight: null,
                  items: [
                    DropdownMenuItem(
                      value: _Adapter.simulator,
                      child: Text(l10n.simulatorAdapter),
                    ),
                    DropdownMenuItem(
                      value: _Adapter.loopback,
                      child: Text(l10n.elmLoopbackAdapter),
                    ),
                    DropdownMenuItem(
                      value: _Adapter.bluetooth,
                      child: Text(l10n.obdBluetoothSpp),
                    ),
                    DropdownMenuItem(
                      value: _Adapter.ble,
                      child: Text(l10n.obdBluetoothLe),
                    ),
                    DropdownMenuItem(
                      value: _Adapter.usb,
                      child: Text(l10n.obdUsbSerial),
                    ),
                    DropdownMenuItem(
                      value: _Adapter.wifi,
                      child: Text(l10n.obdWifiTcp),
                    ),
                  ],
                  onChanged: locked
                      ? null
                      : (value) => setState(() {
                          _adapter = value!;
                          _error = null;
                        }),
                ),
                const SizedBox(height: 12),
                if (_adapter == _Adapter.simulator) ...[
                  Text(l10n.simulatorMode),
                  if (simulator != null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SimulatorScenario>(
                      key: const ValueKey('simulator-scenario-selector'),
                      initialValue: simulator.scenario,
                      isExpanded: true,
                      isDense: false,
                      itemHeight: null,
                      decoration: InputDecoration(
                        labelText: l10n.simulatorScenario,
                      ),
                      items: <DropdownMenuItem<SimulatorScenario>>[
                        DropdownMenuItem(
                          value: SimulatorScenario.cruising,
                          child: Text(l10n.scenarioCruising),
                        ),
                        DropdownMenuItem(
                          value: SimulatorScenario.spirited,
                          child: Text(l10n.scenarioSpirited),
                        ),
                        DropdownMenuItem(
                          value: SimulatorScenario.overheating,
                          child: Text(l10n.scenarioOverheating),
                        ),
                        DropdownMenuItem(
                          value: SimulatorScenario.degraded,
                          child: Text(l10n.scenarioDegraded),
                        ),
                        DropdownMenuItem(
                          value: SimulatorScenario.parked,
                          child: Text(l10n.scenarioParked),
                        ),
                      ],
                      onChanged: (scenario) {
                        if (scenario == null) return;
                        setState(() => simulator.scenario = scenario);
                      },
                    ),
                  ],
                ],
                if (_adapter == _Adapter.loopback)
                  Text(l10n.elmLoopbackAdapterDescription),
                if (_adapter == _Adapter.bluetooth)
                  _devicesSection(l10n, TransportType.bluetoothSpp, locked),
                if (_adapter == _Adapter.ble)
                  _devicesSection(l10n, TransportType.bleGatt, locked),
                if (_adapter == _Adapter.usb) ...[
                  _devicesSection(l10n, TransportType.usbSerial, locked),
                  const SizedBox(height: 8),
                  _usbBaudSelector(l10n, locked),
                ],
                if (_adapter == _Adapter.wifi) ...[
                  Text(l10n.obdWifiHelp),
                  TextField(
                    controller: _host,
                    enabled: !locked,
                    autocorrect: false,
                    decoration: InputDecoration(labelText: l10n.obdHost),
                  ),
                  TextField(
                    controller: _port,
                    enabled: !locked,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.obdPort),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (host, port) in _wifiPresets)
                        ActionChip(
                          label: Text('$host:$port'),
                          onPressed: locked
                              ? null
                              : () {
                                  _host.text = host;
                                  _port.text = '$port';
                                  if (_error != null) {
                                    setState(() => _error = null);
                                  }
                                },
                        ),
                    ],
                  ),
                ],
                if (_adapter != _Adapter.simulator)
                  ..._adapterSettings(l10n, locked),
                if (_error != null || controller.lastError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error ??
                        (controller.lastErrorCode == 'UNSUPPORTED_GATT_PROFILE'
                            ? l10n.obdUnsupportedGattProfile
                            : l10n.obdSessionFailed),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  if (controller.lastError != null)
                    ExpansionTile(
                      title: Text(l10n.obdTechnicalDetails),
                      children: [SelectableText(controller.lastError!)],
                    ),
                  if (_adapter == _Adapter.bluetooth ||
                      _adapter == _Adapter.ble)
                    TextButton(
                      onPressed: () =>
                          ref.read(permissionServiceProvider).openSettings(),
                      child: Text(l10n.obdOpenSettings),
                    ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: locked ? _disconnect : _connect,
                  icon: Icon(locked ? Icons.link_off : Icons.link),
                  label: Text(
                    busy
                        ? l10n.cancel
                        : controller.isReady
                        ? l10n.disconnect
                        : l10n.connect,
                  ),
                ),
                const SizedBox(height: 12),
                Text(l10n.obdReadOnlyNotice),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
