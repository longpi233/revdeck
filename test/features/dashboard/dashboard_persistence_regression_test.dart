import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_preset_controller.dart';

void main() {
  test(
    'serializes writes and captures each snapshot before enqueueing',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardPresetController(repo);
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
      final controller = DashboardPresetController(repo);
      addTearDown(controller.dispose);
      await tick();
      controller.renameProject(controller.activeProjectId, 'Keep this');
      await tick();
      repo.pending.single.completeError(StateError('disk full'));
      await tick();
      expect(controller.error, isA<StateError>());
      final retry = controller.save();
      await tick();
      expect(repo.writes.last.activePreset.name, 'Keep this');
      repo.pending.last.complete();
      await retry;
      expect(controller.error, isNull);
    },
  );

  test(
    'edit during save stays dirty and restores only acknowledged snapshot',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardPresetController(repo);
      addTearDown(controller.dispose);
      await tick();
      controller.beginEditing();
      controller.addItem(type: 'numeric_value');
      final savedCount = controller.activePage.items.length;
      final save = controller.saveEditing();
      await tick();
      controller.addItem(type: 'sparkline');
      repo.pending.single.complete();
      expect(await save, isTrue);
      expect(controller.hasUnsavedChanges, isTrue);
      expect(
        repo.writes.single.activePreset.activePage.items,
        hasLength(savedCount),
      );
      controller.restoreEditingSnapshot();
      expect(controller.activePage.items, hasLength(savedCount));
      expect(controller.hasUnsavedChanges, isFalse);
    },
  );

  test('save-and-exit cannot discard a concurrent edit', () async {
    final repo = ControlledRepository();
    final controller = DashboardPresetController(repo);
    addTearDown(controller.dispose);
    await tick();
    controller.beginEditing();
    final exit = controller.finishEditing(saveChanges: true);
    await tick();
    controller.addItem(type: 'numeric_value');
    repo.pending.single.complete();
    expect(await exit, isFalse);
    expect(controller.isEditing, isTrue);
    expect(controller.hasUnsavedChanges, isTrue);
    controller.undo();
    expect(controller.hasUnsavedChanges, isFalse);
    controller.redo();
    expect(controller.hasUnsavedChanges, isTrue);
  });

  test(
    'late load after dispose does not notify or resurrect controller',
    () async {
      final load = Completer<DashboardPresetLibrary>();
      final repo = ControlledRepository(load: load.future);
      final controller = DashboardPresetController(repo);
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
      final controller = DashboardPresetController(repo);
      addTearDown(controller.dispose);
      load.completeError(const FormatException('corrupt input'));
      await tick();
      expect(controller.error, isA<FormatException>());
      expect(controller.isLoaded, isFalse);
      expect(() => controller.createProject('No'), throwsStateError);
      expect(() => controller.beginEditing(), throwsStateError);
      expect(repo.writes, isEmpty);
    },
  );

  test(
    'pending writes may complete safely after controller disposal',
    () async {
      final repo = ControlledRepository();
      final controller = DashboardPresetController(repo);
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
