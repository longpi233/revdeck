import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_preset_controller.dart';

void main() {
  test('manages projects and restores an unsaved edit session', () async {
    final demo = DashboardPreset.demo();
    final repository = _MemoryDashboardRepository(
      DashboardPresetLibrary(
        presets: <DashboardPreset>[demo],
        activePresetId: demo.id,
      ),
    );
    final controller = DashboardPresetController(repository);
    await _waitForLoad(controller);

    final secondId = controller.createProject('Second dashboard');
    expect(controller.projects, hasLength(2));
    expect(controller.activeProjectId, secondId);
    expect(controller.activePage.items, isEmpty);

    controller.beginEditing();
    controller.addItem(type: 'numeric_value');
    expect(controller.hasUnsavedChanges, isTrue);
    expect(controller.activePage.items, hasLength(1));

    controller.restoreEditingSnapshot();
    expect(controller.activePage.items, isEmpty);
    expect(controller.hasUnsavedChanges, isFalse);

    controller.addItem(type: 'sparkline');
    expect(await controller.saveEditing(), isTrue);
    expect(controller.hasUnsavedChanges, isFalse);
    expect(repository.library.activePreset.activePage.items, hasLength(1));

    await controller.finishEditing(saveChanges: true);
    expect(controller.isEditing, isFalse);
    controller.deleteProject(secondId);
    expect(controller.projects, hasLength(1));
  });
}

Future<void> _waitForLoad(DashboardPresetController controller) async {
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
