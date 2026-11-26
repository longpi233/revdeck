import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'delete and undo synchronize the visible page with activePageId',
    (tester) async {
      final editor = await mountEditor(tester);
      PageController pager() =>
          tester.widget<PageView>(find.byType(PageView)).controller!;
      expect(pager().page, 2);
      expect(find.text('3/3'), findsOneWidget);

      editor.dispatch(RemovePageCommand(editor.activePage.id));
      await tester.pumpAndSettle();
      expect(editor.activePage.id, 'two');
      expect(pager().page, 1);

      editor.undo();
      await tester.pumpAndSettle();
      expect(editor.activePage.id, 'three');
      expect(pager().page, 2);
      expect(find.text('3/3'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(editor.activePage.id, 'two');
      expect(pager().page, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'horizontal drag on a widget moves the widget instead of flipping pages',
    (tester) async {
      // Portrait surface: authored axes map 1:1 to screen axes.
      await tester.binding.setSurfaceSize(const Size(600, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = await mountEditor(tester);
      controller.dispatch(const AddItemCommand(type: 'numeric_value'));
      await tester.pumpAndSettle();
      final itemId = controller.activePage.items.single.id;
      final before = controller.activePage.items.single.rect;
      // The id key is shared by the Positioned wrapper and its RepaintBoundary.
      final center = tester.getCenter(
        find.byKey(ValueKey<String>(itemId)).first,
      );

      // First horizontal drag on a NOT-yet-selected widget: the arena must
      // favor the widget drag recognizer over the ancestor PageView.
      await tester.dragFrom(center, const Offset(200, 0));
      await tester.pumpAndSettle();

      expect(controller.activePage.id, 'three', reason: 'page must not flip');
      final after = controller.activePage.items.single.rect;
      expect(after.x, greaterThan(before.x), reason: 'widget must move');
      expect(tester.takeException(), isNull);

      // Deselect by tapping the background, then a background drag still
      // flips pages like before.
      await tester.tapAt(const Offset(30, 150));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(30, 150), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(controller.activePage.id, 'two');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('landscape drag maps screen axes onto the transposed layout', (
    tester,
  ) async {
    // Landscape surface: screen X maps to the authored Y axis.
    await tester.binding.setSurfaceSize(const Size(800, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await mountEditor(tester);
    controller.dispatch(const AddItemCommand(type: 'numeric_value'));
    await tester.pumpAndSettle();
    final itemId = controller.activePage.items.single.id;
    final before = controller.activePage.items.single.rect;
    final center = tester.getCenter(find.byKey(ValueKey<String>(itemId)).first);

    await tester.dragFrom(center, const Offset(200, 0));
    await tester.pumpAndSettle();

    expect(controller.activePage.id, 'three', reason: 'page must not flip');
    final after = controller.activePage.items.single.rect;
    expect(
      after.y,
      greaterThan(before.y),
      reason: 'screen X must drive authored Y in landscape',
    );
    expect(after.x, before.x, reason: 'authored X must stay unchanged');
    expect(tester.takeException(), isNull);
  });

  testWidgets('system back cannot silently abandon an unsaved edit session', (
    tester,
  ) async {
    final base = DashboardPreset.demo().copyWithPages([
      const DashboardPage(id: 'one', name: 'One', order: 0),
    ], activePageId: 'one');
    final repo = MemoryRepo(
      DashboardPresetLibrary(presets: [base], activePresetId: base.id),
    );
    final container = ProviderContainer(
      overrides: [dashboardPresetRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    late DashboardEditorController editor;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Projects')),
          routes: [
            GoRoute(
              path: 'editor',
              builder: (_, _) {
                final library = container.read(
                  dashboardLibraryControllerProvider,
                );
                editor = DashboardEditorController(
                  initialPreset: library.activePreset,
                  onPersist: library.commitEditedPreset,
                );
                return DashboardEditorPage(editorController: editor);
              },
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(() => editor.dispose());

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.go('/editor');
    await tester.pumpAndSettle();

    editor.dispatch(const AddItemCommand(type: 'numeric_value'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardEditorPage), findsOneWidget);
    expect(editor.hasUnsavedChanges, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Projects'), findsOneWidget);
    expect(
      container.read(dashboardLibraryControllerProvider).activePage.items,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('direct editor can return to project management after discard', (
    tester,
  ) async {
    final base = DashboardPreset.demo();
    final container = ProviderContainer(
      overrides: [
        dashboardPresetRepositoryProvider.overrideWithValue(
          MemoryRepo(
            DashboardPresetLibrary(presets: [base], activePresetId: base.id),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Projects')),
          routes: [
            GoRoute(
              path: 'editor',
              builder: (_, _) => const DashboardEditorPage(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    router.go('/editor');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Projects'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<DashboardEditorController> mountEditor(WidgetTester tester) async {
  final base = DashboardPreset.demo().copyWithPages([
    const DashboardPage(id: 'one', name: 'One', order: 0),
    const DashboardPage(id: 'two', name: 'Two', order: 1),
    const DashboardPage(id: 'three', name: 'Three', order: 2),
  ], activePageId: 'three');
  final repo = MemoryRepo(
    DashboardPresetLibrary(presets: [base], activePresetId: base.id),
  );
  final container = ProviderContainer(
    overrides: [dashboardPresetRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  final editor = DashboardEditorController(
    initialPreset: base,
    onPersist: (_) async => true,
  );
  addTearDown(editor.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DashboardEditorPage(editorController: editor),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return editor;
}

class MemoryRepo implements DashboardPresetRepository {
  MemoryRepo(this.library);
  DashboardPresetLibrary library;
  @override
  Future<DashboardPresetLibrary> loadLibrary() async => library;
  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async =>
      this.library = library;
  @override
  Future<void> clearSaved() async {}
}
