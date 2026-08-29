import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    required this.navigationShell,
    this.isDashboardRuntime = false,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final bool isDashboardRuntime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final connection = ref.watch(connectionControllerProvider);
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

    return Scaffold(
      appBar: isDashboardRuntime
          ? null
          : AppBar(
              title: Text(l10n.appTitle),
              actions: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Chip(
                      avatar: Icon(
                        connection.isReady ? Icons.link : Icons.developer_mode,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: Text(
                        connection.isReady ? l10n.connectionReady : 'SIM',
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: navigationShell,
      bottomNavigationBar: isDashboardRuntime
          ? null
          : NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              destinations: destinations,
              onDestinationSelected: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
            ),
    );
  }
}
