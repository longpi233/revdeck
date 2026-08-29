import 'package:flutter/material.dart';
import 'package:obd_dashboard/app/localization/locale_resolution.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:obd_dashboard/features/connections/connections_page.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_page.dart';
import 'package:obd_dashboard/features/recordings/recordings_page.dart';
import 'package:obd_dashboard/features/settings/settings_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class ObdDashboardApp extends StatelessWidget {
  const ObdDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = AppDependencies.of(context);

    return AnimatedBuilder(
      animation: dependencies.localeController,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        locale: dependencies.localeController.effectiveLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        localeResolutionCallback: (locale, supportedLocales) =>
            resolveSupportedLocale(locale, supportedLocales),
        home: const AppShell(),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
    final pages = <Widget>[
      const DashboardPage(),
      const ConnectionsPage(),
      const DiagnosticsPage(),
      const RecordingsPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Chip(
                avatar: Icon(
                  Icons.developer_mode,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: const Text('SIM'),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: destinations,
        onDestinationSelected: (index) => setState(() => _index = index),
      ),
    );
  }
}
