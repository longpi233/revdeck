import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';

void main() {
  test(
    'serializes writes and captures each snapshot before enqueueing',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardLibraryController(repo);
      addTearDown(controller.dispose);
      await tick();
      final id = controller.activeProjectId;
      controller.renameProject(id, 'First');
      controller.renameProject(id, 'Second');
      await tick();
      expect(repo.writes, hasLength(1));
      expect(repo.writes.first.activePreset.name, 'First');
      expect(controller.isSaving, isTrue);
      repo.pending[0].complete();
      await tick();
      expect(repo.writes, hasLength(2));
      expect(repo.writes.last.activePreset.name, 'Second');
      repo.pending[1].complete();
      await tick();
      expect(controller.isSaving, isFalse);
    },
  );

  test(
    'failed automatic write is observable and does not poison retry',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardLibraryController(repo);
      addTearDown(controller.dispose);
      await tick();
      controller.renameProject(controller.activeProjectId, 'Keep this');
      await tick();
      repo.pending.single.completeError(StateError('disk full'));
      await tick();
      expect(controller.error, isA<StateError>());
      final retry = controller.retrySave();
      await tick();
      expect(repo.writes.last.activePreset.name, 'Keep this');
      repo.pending.last.complete();
      expect(await retry, isTrue);
      expect(controller.error, isNull);
    },
  );

  test(
    'edit during save stays dirty and restores only acknowledged snapshot',
    () async {
      final repo = ControlledRepository();
      final library = DashboardLibraryController(repo);
      addTearDown(library.dispose);
      await tick();

      final editor = DashboardEditorController(
        initialPreset: library.activePreset,
        onPersist: library.commitEditedPreset,
      );
      addTearDown(editor.dispose);

      editor.dispatch(const AddItemCommand(type: 'numeric_value'));
      final savedCount = editor.activePage.items.length;
      final save = editor.save();
      await tick();
      editor.dispatch(const AddItemCommand(type: 'sparkline'));
      repo.pending.single.complete();
      expect(await save, isTrue);
      expect(editor.hasUnsavedChanges, isTrue);
      expect(
        repo.writes.single.activePreset.activePage.items,
        hasLength(savedCount),
      );
      editor.restoreToSaved();
      expect(editor.activePage.items, hasLength(savedCount));
      expect(editor.hasUnsavedChanges, isFalse);
    },
  );

  test('save-and-exit cannot discard a concurrent edit', () async {
    final repo = ControlledRepository();
    final library = DashboardLibraryController(repo);
    addTearDown(library.dispose);
    await tick();

    final editor = DashboardEditorController(
      initialPreset: library.activePreset,
      onPersist: library.commitEditedPreset,
    );
    addTearDown(editor.dispose);

    final exit = editor.finish(saveChanges: true);
    await tick();
    editor.dispatch(const AddItemCommand(type: 'numeric_value'));
    repo.pending.single.complete();
    expect(await exit, isFalse);
    expect(editor.hasUnsavedChanges, isTrue);
    editor.undo();
    expect(editor.hasUnsavedChanges, isFalse);
    editor.redo();
    expect(editor.hasUnsavedChanges, isTrue);
  });

  test(
    'late load after dispose does not notify or resurrect controller',
    () async {
      final load = Completer<DashboardPresetLibrary>();
      final repo = ControlledRepository(load: load.future);
      final controller = DashboardLibraryController(repo);
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.dispose();
      load.complete(library());
      await tick();
      expect(notifications, 0);
      expect(controller.isLoaded, isFalse);
      expect(() => controller.createProject('No'), throwsStateError);
      expect(repo.writes, isEmpty);
    },
  );

  test(
    'failed load prevents fallback from overwriting unreadable user data',
    () async {
      final load = Completer<DashboardPresetLibrary>();
      final repo = ControlledRepository(load: load.future);
      final controller = DashboardLibraryController(repo);
      addTearDown(controller.dispose);
      load.completeError(const FormatException('corrupt input'));
      await tick();
      expect(controller.error, isA<FormatException>());
      expect(controller.isLoaded, isFalse);
      expect(() => controller.createProject('No'), throwsStateError);
      expect(repo.writes, isEmpty);
    },
  );

  test(
    'pending writes may complete safely after controller disposal',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardLibraryController(repo);
      await tick();
      controller.renameProject(controller.activeProjectId, 'Persist');
      await tick();
      controller.dispose();
      repo.pending.single.complete();
      await tick();
    },
  );
}

Future<void> tick() => Future<void>.delayed(Duration.zero);

DashboardPresetLibrary library() {
  final demo = DashboardPreset.demo();
  return DashboardPresetLibrary(presets: [demo], activePresetId: demo.id);
}

class ControlledRepository implements DashboardPresetRepository {
  ControlledRepository({this.load});
  final Future<DashboardPresetLibrary>? load;
  final writes = <DashboardPresetLibrary>[];
  final pending = <Completer<void>>[];

  @override
  Future<DashboardPresetLibrary> loadLibrary() async => load ?? library();

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) {
    writes.add(library);
    final completion = Completer<void>();
    pending.add(completion);
    return completion.future;
  }

  @override
  Future<void> clearSaved() async {}
}
