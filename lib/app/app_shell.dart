import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Management shell hosting the non-fullscreen app tabs (projects, connections,
/// diagnostics, recordings, settings). Full-screen dashboard runtime and editor
/// routes render directly on the root navigator outside this shell.
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final connection = ref.watch(connectionControllerProvider);
    final selectedDevice = ref.watch(selectedObdDeviceProvider);
    final recording = ref.watch(recordingControllerProvider);
    final isSimulator =
        selectedDevice == null ||
        selectedDevice.type == TransportType.simulator;
    final colorScheme = Theme.of(context).colorScheme;
    final (statusIcon, statusColor, statusLabel) = isSimulator
        ? connection.status == ConnectionStatus.failed
              ? (
                  Icons.error_outline,
                  colorScheme.error,
                  l10n.connectionFailed,
                )
              : (Icons.developer_mode, colorScheme.primary, 'SIM')
        : switch (connection.status) {
            ConnectionStatus.ready => (
              Icons.link,
              colorScheme.primary,
              l10n.connectionReady,
            ),
            ConnectionStatus.connecting ||
            ConnectionStatus.discovering ||
            ConnectionStatus.reconnecting => (
              Icons.sync,
              colorScheme.primary,
              l10n.connecting,
            ),
            ConnectionStatus.handshaking => (
              Icons.sync,
              colorScheme.primary,
              l10n.handshaking,
            ),
            ConnectionStatus.failed => (
              Icons.error_outline,
              colorScheme.error,
              l10n.connectionFailed,
            ),
            ConnectionStatus.degraded => (
              Icons.warning_amber_rounded,
              colorScheme.error,
              l10n.dataStale,
            ),
            ConnectionStatus.disconnected => (
              Icons.link_off,
              colorScheme.onSurfaceVariant,
              l10n.disconnected,
            ),
          };
    final size = MediaQuery.sizeOf(context);
    final isLandscape = size.width > size.height && size.width >= 600;
    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.speed_outlined),
        selectedIcon: const Icon(Icons.speed),
        label: l10n.dashboard,
      ),
      NavigationDestination(
        icon: const Icon(Icons.bluetooth_disabled_outlined),
        selectedIcon: const Icon(Icons.bluetooth_connected),
        label: l10n.connections,
      ),
      NavigationDestination(
        icon: const Icon(Icons.car_repair_outlined),
        selectedIcon: const Icon(Icons.car_repair),
        label: l10n.diagnostics,
      ),
      NavigationDestination(
        icon: const Icon(Icons.route_outlined),
        selectedIcon: const Icon(Icons.route),
        label: l10n.recordings,
      ),
      NavigationDestination(
        icon: const Icon(Icons.settings_outlined),
        selectedIcon: const Icon(Icons.settings),
        label: l10n.settings,
      ),
    ];

    void selectBranch(int index) => navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isLandscape && size.height < 500 ? 44 : null,
        title: Text(l10n.appTitle),
        actions: <Widget>[
          if (recording.isRecording)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: Icon(
                  Icons.fiber_manual_record,
                  size: 14,
                  color: Theme.of(context).colorScheme.error,
                ),
                label: Text('${recording.liveSampleCount}'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Chip(
                avatar: Icon(statusIcon, size: 16, color: statusColor),
                label: Text(statusLabel),
              ),
            ),
          ),
        ],
      ),
      body: isLandscape
          ? Row(
              children: <Widget>[
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: navigationShell.currentIndex,
                          labelType: size.height < 420
                              ? NavigationRailLabelType.selected
                              : NavigationRailLabelType.all,
                          onDestinationSelected: selectBranch,
                          destinations: destinations
                              .map(
                                (dest) => NavigationRailDestination(
                                  icon: dest.icon,
                                  selectedIcon: dest.selectedIcon,
                                  label: Text(dest.label),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: navigationShell),
              ],
            )
          : navigationShell,
      bottomNavigationBar: isLandscape
          ? null
          : NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              destinations: destinations,
              onDestinationSelected: selectBranch,
            ),
    );
  }
}
