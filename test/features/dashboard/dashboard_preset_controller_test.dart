import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';

void main() {
  test(
    'manages projects and restores an isolated unsaved edit session',
    () async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );
      final library = DashboardLibraryController(repository);
      addTearDown(library.dispose);
      await _waitForLoad(library);

      final secondId = library.createProject('Second dashboard');
      expect(library.projects, hasLength(2));
      expect(library.activeProjectId, secondId);
      expect(library.activePage.items, isEmpty);

      final editor = DashboardEditorController(
        initialPreset: library.activePreset,
        onPersist: library.commitEditedPreset,
      );
      addTearDown(editor.dispose);

      editor.dispatch(const AddItemCommand(type: 'numeric_value'));
      expect(editor.hasUnsavedChanges, isTrue);
      expect(editor.activePage.items, hasLength(1));
      // Library remains isolated from unsaved editor drafts.
      expect(library.activePage.items, isEmpty);

      editor.restoreToSaved();
      expect(editor.activePage.items, isEmpty);
      expect(editor.hasUnsavedChanges, isFalse);

      editor.dispatch(const AddItemCommand(type: 'sparkline'));
      expect(await editor.save(), isTrue);
      expect(editor.hasUnsavedChanges, isFalse);
      expect(repository.library.activePreset.activePage.items, hasLength(1));

      expect(await editor.finish(saveChanges: true), isTrue);
      library.deleteProject(secondId);
      expect(library.projects, hasLength(1));
    },
  );
}

Future<void> _waitForLoad(DashboardLibraryController controller) async {
  for (var attempt = 0; attempt < 20 && controller.isLoading; attempt++) {
    await Future<void>.delayed(Duration.zero);
  }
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
