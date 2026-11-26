import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class ConnectionsPage extends ConsumerStatefulWidget {
  const ConnectionsPage({super.key});

  @override
  ConsumerState<ConnectionsPage> createState() => _ConnectionsPageState();
}

class _ConnectionsPageState extends ConsumerState<ConnectionsPage> {
  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(connectionControllerProvider);
    final source = ref.watch(telemetrySourceProvider);
    final simulator = source is SimulatorTelemetrySource ? source : null;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isBusy =
        controller.status == ConnectionStatus.connecting ||
        controller.status == ConnectionStatus.handshaking;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.developer_board,
                      color: theme.colorScheme.primary,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.simulatorAdapter,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    _StatusChip(status: controller.status),
                  ],
                ),
                const SizedBox(height: 16),
                Text(l10n.readOnlySimulator),
                if (simulator != null) ...<Widget>[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<SimulatorScenario>(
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
                if (controller.lastError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    controller.lastError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : controller.isReady
                        ? controller.disconnect
                        : controller.connectSimulator,
                    icon: Icon(
                      controller.isReady ? Icons.link_off : Icons.link,
                    ),
                    label: Text(
                      controller.isReady ? l10n.disconnect : l10n.connect,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.architecturePreview),
            subtitle: Text(l10n.architecturePreviewBody),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.bluetooth),
                title: const Text('Bluetooth Classic SPP'),
                subtitle: Text(l10n.connectionNotImplemented),
              ),
              ListTile(
                leading: const Icon(Icons.wifi),
                title: const Text('Wi-Fi TCP'),
                subtitle: Text(l10n.connectionNotImplemented),
              ),
              ListTile(
                leading: const Icon(Icons.usb),
                title: const Text('USB serial'),
                subtitle: Text(l10n.connectionNotImplemented),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      ConnectionStatus.ready => (l10n.connectionReady, colorScheme.primary),
      ConnectionStatus.connecting => (l10n.connecting, colorScheme.tertiary),
      ConnectionStatus.handshaking => (l10n.handshaking, colorScheme.tertiary),
      ConnectionStatus.failed => (l10n.connectionFailed, colorScheme.error),
      _ => (l10n.disconnected, colorScheme.outline),
    };
    return Chip(
      avatar: Icon(Icons.circle, size: 12, color: color),
      label: Text(label),
    );
  }
}
