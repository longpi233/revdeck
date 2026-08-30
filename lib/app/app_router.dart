import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/app_shell.dart';
import 'package:obd_dashboard/features/connections/connections_page.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_presets_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_page.dart';
import 'package:obd_dashboard/features/recordings/recordings_page.dart';
import 'package:obd_dashboard/features/settings/settings_page.dart';

final appRouter = GoRouter(
  initialLocation: '/dashboard',
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => AppShell(
        navigationShell: navigationShell,
        isDashboardRuntime:
            state.uri.path.startsWith('/dashboard/runtime') ||
            state.uri.path.startsWith('/dashboard/editor'),
      ),
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const DashboardPage(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'runtime',
                  builder: (context, state) => const DashboardRuntimeScreen(),
                ),
                GoRoute(
                  path: 'editor',
                  builder: (context, state) => const DashboardEditorPage(),
                ),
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
  ],
);
