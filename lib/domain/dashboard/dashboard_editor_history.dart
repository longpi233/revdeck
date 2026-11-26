import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';

/// Pure immutable undo/redo history and dirty-state tracker for an isolated
/// dashboard editing session.
@immutable
class DashboardEditorHistory {
  const DashboardEditorHistory({
    required this.baseline,
    required this.current,
    this.undoStack = const <DashboardPreset>[],
    this.redoStack = const <DashboardPreset>[],
    this.maxHistory = 80,
  });

  factory DashboardEditorHistory.initial(
    DashboardPreset preset, {
    int maxHistory = 80,
  }) {
    final cloned = preset.deepClone();
    return DashboardEditorHistory(
      baseline: cloned,
      current: cloned,
      maxHistory: maxHistory,
    );
  }

  final DashboardPreset baseline;
  final DashboardPreset current;
  final List<DashboardPreset> undoStack;
  final List<DashboardPreset> redoStack;
  final int maxHistory;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  /// True when persistent content differs from the last saved [baseline].
  /// Page switching (`activePageId`) alone does not mark the preset dirty.
  bool get hasUnsavedChanges => !current.contentEquals(baseline);

  /// Records a new undoable [next] state on top of the undo stack and clears
  /// redo history.
  DashboardEditorHistory record(DashboardPreset next) {
    final nextUndo = <DashboardPreset>[...undoStack, current];
    if (nextUndo.length > maxHistory) {
      nextUndo.removeAt(0);
    }
    return DashboardEditorHistory(
      baseline: baseline,
      current: next,
      undoStack: List<DashboardPreset>.unmodifiable(nextUndo),
      redoStack: const <DashboardPreset>[],
      maxHistory: maxHistory,
    );
  }

  /// Replaces [current] without pushing to the undo stack (e.g., switching
  /// active page inside the editor).
  DashboardEditorHistory replaceTransient(DashboardPreset next) {
    return DashboardEditorHistory(
      baseline: baseline,
      current: next,
      undoStack: undoStack,
      redoStack: redoStack,
      maxHistory: maxHistory,
    );
  }

  DashboardEditorHistory undo() {
    if (!canUndo) return this;
    final nextUndo = undoStack.sublist(0, undoStack.length - 1);
    final previous = undoStack.last;
    final nextRedo = <DashboardPreset>[...redoStack, current];
    return DashboardEditorHistory(
      baseline: baseline,
      current: previous,
      undoStack: List<DashboardPreset>.unmodifiable(nextUndo),
      redoStack: List<DashboardPreset>.unmodifiable(nextRedo),
      maxHistory: maxHistory,
    );
  }

  DashboardEditorHistory redo() {
    if (!canRedo) return this;
    final nextRedo = redoStack.sublist(0, redoStack.length - 1);
    final next = redoStack.last;
    final nextUndo = <DashboardPreset>[...undoStack, current];
    return DashboardEditorHistory(
      baseline: baseline,
      current: next,
      undoStack: List<DashboardPreset>.unmodifiable(nextUndo),
      redoStack: List<DashboardPreset>.unmodifiable(nextRedo),
      maxHistory: maxHistory,
    );
  }

  /// Restores the draft back to the last saved [baseline] snapshot and clears
  /// undo/redo stacks.
  DashboardEditorHistory restoreToBaseline() {
    final restored = baseline.deepClone();
    return DashboardEditorHistory(
      baseline: restored,
      current: restored,
      maxHistory: maxHistory,
    );
  }

  /// Acknowledges that [savedSnapshot] was persisted cleanly. Any concurrent
  /// edits made to [current] while the save was in flight automatically keep
  /// [hasUnsavedChanges] true!
  DashboardEditorHistory acknowledgeSaved(DashboardPreset savedSnapshot) {
    return DashboardEditorHistory(
      baseline: savedSnapshot.deepClone(),
      current: current,
      undoStack: undoStack,
      redoStack: redoStack,
      maxHistory: maxHistory,
    );
  }
}
