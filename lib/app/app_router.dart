import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/app_shell.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/features/connections/connections_page.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_projects_page.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_runtime_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_page.dart';
import 'package:obd_dashboard/features/profiles/vehicle_profiles_page.dart';
import 'package:obd_dashboard/features/recordings/recordings_page.dart';
import 'package:obd_dashboard/features/settings/settings_page.dart';

/// Creates an isolated application router where full-screen dashboard runtime
/// and visual editor routes live on the root navigator outside [AppShell].
GoRouter createAppRouter({
  String initialLocation = '/dashboard',
  AppPreferencesController? preferences,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: preferences,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardPresetsPage(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'presets',
                    builder: (context, state) => const DashboardPresetsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/connections',
                builder: (context, state) => const ConnectionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/diagnostics',
                builder: (context, state) => const DiagnosticsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/recordings',
                builder: (context, state) => const RecordingsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      // Full-screen routes mounted directly on the root navigator (no AppShell).
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/profiles',
        builder: (context, state) => const VehicleProfilesPage(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/dashboard/runtime',
        builder: (context, state) => const DashboardRuntimeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/dashboard/editor',
        redirect: (context, state) {
          if (preferences?.drivingModeLocked == true) {
            return '/dashboard/runtime';
          }
          return null;
        },
        builder: (context, state) => const DashboardEditorPage(),
      ),
    ],
  );
}
