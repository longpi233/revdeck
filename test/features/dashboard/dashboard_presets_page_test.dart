import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_projects_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'renaming a dashboard project does not use a disposed text controller',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DashboardPresetsPage), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename dashboard').last);
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Renamed dashboard');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Renamed dashboard'), findsOneWidget);
      expect(repository.library.presets.single.name, 'Renamed dashboard');
    },
  );

  testWidgets(
    'creating a dashboard project does not use a disposed text controller',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('New dashboard'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New project');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('New project'), findsOneWidget);
      expect(
        repository.library.presets.any((p) => p.name == 'New project'),
        isTrue,
      );
    },
  );

  testWidgets(
    'driving lock blocks project mutations and manage pages edits while allowing page switching',
    (tester) async {
      final baseDemo = DashboardPreset.demo();
      final demo = baseDemo.copyWithPages(<DashboardPage>[
        baseDemo.pages.first,
        const DashboardPage(id: 'page-2', name: 'Page 2', order: 1),
      ]);
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );
      final prefs = AppPreferencesController()..setDrivingModeLocked(true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
            appPreferencesControllerProvider.overrideWith((_) => prefs),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Project card menu actions are blocked when driving lock is active.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate dashboard').last);
      await tester.pumpAndSettle();
      expect(repository.library.presets, hasLength(1));
      expect(
        find.textContaining('Editing is locked in driving mode'),
        findsAtLeastNWidgets(1),
      );

      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename dashboard').last);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      // Manage pages shows lock banner, disables mutations, but allows active page switching.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage pages').last);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Editing is locked in driving mode'),
        findsAtLeastNWidgets(1),
      );

      final addButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.add_box_outlined),
      );
      expect(addButton.onPressed, isNull);
      for (final button in tester.widgetList<IconButton>(
        find.widgetWithIcon(IconButton, Icons.copy_outlined),
      )) {
        expect(button.onPressed, isNull);
      }
      for (final button in tester.widgetList<IconButton>(
        find.widgetWithIcon(IconButton, Icons.edit_outlined),
      )) {
        expect(button.onPressed, isNull);
      }
      for (final button in tester.widgetList<IconButton>(
        find.widgetWithIcon(IconButton, Icons.delete_outline),
      )) {
        expect(button.onPressed, isNull);
      }
      for (final dragListener in tester.widgetList<ReorderableDragStartListener>(
        find.byType(ReorderableDragStartListener),
      )) {
        expect(dragListener.enabled, isFalse);
      }

      await tester.tap(find.text('Page 2'));
      await tester.pumpAndSettle();
      expect(repository.library.presets.single.activePageId, 'page-2');
    },
  );

  testWidgets(
    'new project dialog fits compact landscape viewport with keyboard inset without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(844, 390),
              viewInsets: EdgeInsets.only(bottom: 250),
            ),
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const DashboardPresetsPage(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('New dashboard'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _MemoryDashboardRepository implements DashboardPresetRepository {
  _MemoryDashboardRepository(this.library);

  DashboardPresetLibrary library;

  @override
  Future<void> clearSaved() async {}

  @override
  Future<DashboardPresetLibrary> loadLibrary() async => library;

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    this.library = library;
  }
}
