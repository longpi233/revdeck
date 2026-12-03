import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/item_inspector_panel.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'selecting a widget reveals quick actions, resize handles, and docked side inspector on landscape viewport',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final demo = DashboardPreset.demo();
      final repo = _MemoryRepo(
        DashboardPresetLibrary(presets: [demo], activePresetId: demo.id),
      );
      final editor = DashboardEditorController(
        initialPreset: demo,
        onPersist: (_) async => true,
      );
      addTearDown(editor.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardPresetRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DashboardEditorPage(editorController: editor),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Side inspector is docked on wide landscape viewports.
      expect(find.byType(ItemInspectorPanel), findsOneWidget);
      expect(find.text('Select a widget'), findsOneWidget);

      // Select the speed widget.
      editor.selectItem('speed');
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('editor-selection-action-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('handle-speed-bottomRight')),
        findsOneWidget,
      );

      // Duplicate via quick action bar and undo.
      final initialCount = editor.activePage.items.length;
      await tester.tap(find.byTooltip('Duplicate widget'));
      await tester.pumpAndSettle();
      expect(editor.activePage.items, hasLength(initialCount + 1));

      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(editor.activePage.items, hasLength(initialCount));

      // Switch preview telemetry scenario without marking layout dirty.
      expect(editor.hasUnsavedChanges, isFalse);
      editor.setPreviewScenario(EditorPreviewScenario.critical);
      await tester.pumpAndSettle();
      expect(find.text('186'), findsOneWidget);
      expect(editor.hasUnsavedChanges, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'driving mode lock prevents opening the dashboard editor until unlocked',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repo = _MemoryRepo(
        DashboardPresetLibrary(presets: [demo], activePresetId: demo.id),
      );
      final container = ProviderContainer(
        overrides: [dashboardPresetRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container
          .read(appPreferencesControllerProvider)
          .setDrivingModeLocked(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Edit dashboard').first);
      await tester.pumpAndSettle();

      // Editor must NOT open while driving mode lock is active.
      expect(find.byType(DashboardEditorPage), findsNothing);
      expect(
        find.textContaining('Editing is locked in driving mode'),
        findsOneWidget,
      );

      // Unlock driving mode and verify editor opens cleanly.
      container
          .read(appPreferencesControllerProvider)
          .setDrivingModeLocked(false);
      await tester.tap(find.text('Edit dashboard').first);
      await tester.pumpAndSettle();
      expect(find.byType(DashboardEditorPage), findsOneWidget);
    },
  );

  testWidgets(
    'empty-space long press opens widget palette and restore asks for confirmation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final demo = DashboardPreset.demo();
      final repo = _MemoryRepo(
        DashboardPresetLibrary(presets: [demo], activePresetId: demo.id),
      );
      final editor = DashboardEditorController(
        initialPreset: demo,
        onPersist: (_) async => true,
      );
      addTearDown(editor.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardPresetRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DashboardEditorPage(editorController: editor),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Narrow bottom dock displays a scroll cue chevron when overflowing.
      expect(find.byIcon(Icons.chevron_right), findsWidgets);

      // Long-press empty area near bottom-center above the dock.
      await tester.longPressAt(const Offset(180, 480));
      await tester.pumpAndSettle();
      expect(find.text('Gauges & bars'), findsOneWidget);
      expect(find.text('Progress bar'), findsOneWidget);

      await tester.tap(find.text('Digital value'));
      await tester.pumpAndSettle();
      expect(editor.hasUnsavedChanges, isTrue);
      final countAfterAdd = editor.activePage.items.length;

      // Tap Restore (scroll the dock first on narrow screens) -> shows confirmation dialog.
      await tester.ensureVisible(find.byTooltip('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Restore saved dashboard?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(editor.activePage.items, hasLength(countAfterAdd));

      await tester.ensureVisible(find.byTooltip('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      await tester.pumpAndSettle();
      expect(editor.hasUnsavedChanges, isFalse);
      expect(editor.activePage.items, hasLength(countAfterAdd - 1));
    },
  );
}

class _MemoryRepo implements DashboardPresetRepository {
  _MemoryRepo(this.library);
  DashboardPresetLibrary library;
  @override
  Future<DashboardPresetLibrary> loadLibrary() async => library;
  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async =>
      this.library = library;
  @override
  Future<void> clearSaved() async {}
}
