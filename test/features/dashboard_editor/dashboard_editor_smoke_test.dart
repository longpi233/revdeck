import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app_router.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_runtime_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/canvas/editor_canvas_stage.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('renders the full-screen WYSIWYG dashboard editor', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardPresetRepositoryProvider.overrideWithValue(
            LocalDashboardPresetRepository(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DashboardEditorPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(DashboardEditorPage), findsOneWidget);
    expect(find.byType(EditorCanvasStage), findsOneWidget);
    expect(find.text('Add widget'), findsOneWidget);
    expect(find.byTooltip('Restore'), findsOneWidget);
  });

  testWidgets(
    'direct navigation to /dashboard/editor redirects to runtime when driving lock is enabled',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = AppPreferencesController();
      preferences.setDrivingModeLocked(true);
      final router = createAppRouter(
        initialLocation: '/dashboard/editor',
        preferences: preferences,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesControllerProvider.overrideWith((_) => preferences),
            dashboardPresetRepositoryProvider.overrideWithValue(
              _MemoryDashboardRepository(),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DashboardEditorPage), findsNothing);
      expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'enabling driving lock while editing redirects out of /dashboard/editor',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = AppPreferencesController();
      final router = createAppRouter(
        initialLocation: '/dashboard/editor',
        preferences: preferences,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesControllerProvider.overrideWith((_) => preferences),
            dashboardPresetRepositoryProvider.overrideWithValue(
              _MemoryDashboardRepository(),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DashboardEditorPage), findsOneWidget);

      preferences.setDrivingModeLocked(true);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.byType(DashboardEditorPage), findsNothing);
      expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
    },
  );
}

class _MemoryDashboardRepository implements DashboardPresetRepository {
  DashboardPresetLibrary _library = DashboardPresetLibrary(
    presets: <DashboardPreset>[DashboardPreset.demo()],
    activePresetId: DashboardPreset.demo().id,
  );

  @override
  Future<void> clearSaved() async {}

  @override
  Future<DashboardPresetLibrary> loadLibrary() async => _library;

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    _library = library;
  }
}
