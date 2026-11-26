import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/data/transport/wifi_tcp_transport.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';

enum _Adapter { simulator, loopback, bluetooth, wifi }

class ConnectionsPage extends ConsumerStatefulWidget {
  const ConnectionsPage({super.key});
  @override
  ConsumerState<ConnectionsPage> createState() => _ConnectionsPageState();
}

class _ConnectionsPageState extends ConsumerState<ConnectionsPage> {
  late _Adapter _adapter;
  final _host = TextEditingController(text: '192.168.0.10');
  final _port = TextEditingController(text: '35000');
  List<TransportDevice> _paired = [];
  TransportDevice? _device;
  bool _working = false;
  int _operation = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final device = ref.read(selectedObdDeviceProvider);
    _adapter = switch (device?.type) {
      TransportType.bluetoothSpp => _Adapter.bluetooth,
      TransportType.wifiTcp => _Adapter.wifi,
      TransportType.simulator => _Adapter.loopback,
      _ => _Adapter.simulator,
    };
    if (_adapter == _Adapter.bluetooth && device != null) {
      _paired = [device];
      _device = device;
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
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  bool _current(int operation) => mounted && operation == _operation;

  Future<bool> _bluetoothPermission() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(permissionServiceProvider)
        .requestForTransport(TransportType.bluetoothSpp);
    if (result.values.every((status) => status.isGranted)) return true;
    if (mounted) setState(() => _error = l10n.obdBluetoothPermission);
    return false;
  }

  Future<void> _discover() async {
    final operation = ++_operation;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (!await _bluetoothPermission() || !_current(operation)) return;
      final devices = await ref
          .read(obdTransportFactoriesProvider)[TransportType.bluetoothSpp]!()
          .discover();
      if (!_current(operation)) return;
      setState(() {
        _paired = devices;
        _device = devices.isEmpty ? null : devices.first;
      });
    } on Object {
      if (_current(operation)) {
        setState(
          () => _error = AppLocalizations.of(context).obdDiscoveryFailed,
        );
      }
    } finally {
      if (_current(operation)) setState(() => _working = false);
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
        case _Adapter.bluetooth:
          if (_device == null) {
            setState(() => _error = l10n.obdSelectPaired);
            return;
          }
          if (!await _bluetoothPermission() || !_current(operation)) return;
          device = _device;
        case _Adapter.wifi:
          device = WiFiTcpTransportProvider.manualDevice(
            _host.text,
            int.tryParse(_port.text) ?? 0,
          );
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
    ++_operation;
    setState(() {
      _working = false;
      _error = null;
    });
    await ref.read(connectionControllerProvider).disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(connectionControllerProvider);
    final source = ref.watch(telemetrySourceProvider);
    final simulator = source is SimulatorTelemetrySource ? source : null;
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
                const SizedBox(height: 16),
                DropdownButtonFormField<_Adapter>(
                  key: const ValueKey('adapter-selector'),
                  initialValue: _adapter,
                  isExpanded: true,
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
                  Text(l10n.readOnlySimulator),
                  if (simulator != null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SimulatorScenario>(
                      key: const ValueKey('simulator-scenario-selector'),
                      initialValue: simulator.scenario,
                      isExpanded: true,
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
                if (_adapter == _Adapter.bluetooth) ...[
                  Text(l10n.obdPairedHelp),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: locked ? null : _discover,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.obdRefreshPaired),
                  ),
                  if (_paired.isEmpty) Text(l10n.obdNoPaired),
                  if (_paired.isNotEmpty)
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        _paired.map((device) => device.id).join(','),
                      ),
                      initialValue: _device?.id,
                      isExpanded: true,
                      items: [
                        for (final device in _paired)
                          DropdownMenuItem(
                            value: device.id,
                            child: Text(
                              device.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: locked
                          ? null
                          : (id) => setState(
                              () => _device = _paired.firstWhere(
                                (d) => d.id == id,
                              ),
                            ),
                    ),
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
                ],
                if (_error != null || controller.lastError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error ?? l10n.obdSessionFailed,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  if (controller.lastError != null)
                    ExpansionTile(
                      title: Text(l10n.obdTechnicalDetails),
                      children: [SelectableText(controller.lastError!)],
                    ),
                  if (_adapter == _Adapter.bluetooth)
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
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.architecturePreview),
            subtitle: Text(l10n.obdPendingTransports),
          ),
        ),
      ],
    );
  }
}
