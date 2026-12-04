import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_history.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_reducer.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/domain/dashboard/grid_layout_math.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

enum EditorInspectorTab { data, display, alerts, layout }

enum CanvasInteractionKind { none, dragging, resizing }

/// Ephemeral pointer-drag/resize state on the editor canvas.
/// Updating this never pushes undo entries until pointer-up commits one atomic
/// [MoveItemCommand] or [ResizeItemCommand].
@immutable
class EditorCanvasInteraction {
  const EditorCanvasInteraction.idle()
    : kind = CanvasInteractionKind.none,
      itemId = null,
      draftRect = null,
      resizeHandle = null,
      guides = const <GridSnapGuide>[],
      overlappingIds = const <String>{};

  const EditorCanvasInteraction({
    required this.kind,
    required this.itemId,
    required this.draftRect,
    this.resizeHandle,
    this.guides = const <GridSnapGuide>[],
    this.overlappingIds = const <String>{},
  });

  final CanvasInteractionKind kind;
  final String? itemId;
  final DashboardRect? draftRect;
  final GridResizeHandle? resizeHandle;
  final List<GridSnapGuide> guides;
  final Set<String> overlappingIds;

  bool get isActive => kind != CanvasInteractionKind.none && itemId != null;
}

typedef PersistPresetCallback = Future<bool> Function(DashboardPreset snapshot);

/// Isolated, session-scoped controller for the visual WYSIWYG dashboard editor.
///
/// Operates exclusively on a deep-cloned working draft via deterministic
/// [DashboardCommand]s + [DashboardEditorReducer] + [DashboardEditorHistory].
/// The live project library is ONLY updated when the user explicitly saves.
class DashboardEditorController extends ChangeNotifier {
  DashboardEditorController({
    required DashboardPreset initialPreset,
    required PersistPresetCallback onPersist,
    DashboardEditorReducer reducer = const DashboardEditorReducer(),
    DashboardPresetValidator validator = const DashboardPresetValidator(),
  }) : _history = DashboardEditorHistory.initial(initialPreset),
       _onPersist = onPersist,
       _reducer = reducer,
       _validator = validator;

  final PersistPresetCallback _onPersist;
  final DashboardEditorReducer _reducer;
  final DashboardPresetValidator _validator;

  DashboardEditorHistory _history;
  DashboardEditorHistory? _inspectorTransactionHistory;
  String? _inspectorTransactionSelectedId;
  int _inspectorTransactionSeq = 0;
  int? _activeTransactionToken;
  DashboardPreset? _dirtyCheckedCurrent;
  DashboardPreset? _dirtyCheckedBaseline;
  bool _cachedUnsavedChanges = false;
  String? _selectedItemId;
  EditorCanvasInteraction _interaction = const EditorCanvasInteraction.idle();
  GridRuntimeMetrics? _lastMetrics;

  bool _showGrid = true;
  bool _snapToGrid = true;
  bool _showGuides = true;
  double _zoom = 1.0;
  EditorPreviewScenario _previewScenario = EditorPreviewScenario.live;
  EditorInspectorTab _inspectorTab = EditorInspectorTab.data;
  bool _inspectorPinnedOpen = true;
  bool _isSaving = false;
  List<String> _validationErrors = const <String>[];
  Object? _saveError;
  bool _disposed = false;

  DashboardPreset get preset => _history.current;
  DashboardPreset get baselinePreset => _history.baseline;
  DashboardPage get activePage => preset.activePage;
  List<DashboardPage> get pages => preset.pages;
  int get activePageIndex =>
      pages.indexWhere((page) => page.id == preset.activePageId);

  bool get canUndo => _history.canUndo;
  bool get canRedo => _history.canRedo;
  bool get hasUnsavedChanges {
    final current = _history.current;
    final baseline = _history.baseline;
    if (!identical(_dirtyCheckedCurrent, current) ||
        !identical(_dirtyCheckedBaseline, baseline)) {
      _dirtyCheckedCurrent = current;
      _dirtyCheckedBaseline = baseline;
      _cachedUnsavedChanges = _history.hasUnsavedChanges;
    }
    return _cachedUnsavedChanges;
  }
  bool get isSaving => _isSaving;
  List<String> get validationErrors => _validationErrors;
  Object? get saveError => _saveError;

  String? get selectedItemId => _selectedItemId;
  DashboardItem? get selectedItem {
    final id = _selectedItemId;
    if (id == null) return null;
    for (final item in activePage.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  EditorCanvasInteraction get interaction => _interaction;
  GridRuntimeMetrics? get lastMetrics => _lastMetrics;

  bool get showGrid => _showGrid;
  bool get snapToGrid => _snapToGrid;
  bool get showGuides => _showGuides;
  double get zoom => _zoom;
  EditorPreviewScenario get previewScenario => _previewScenario;
  EditorPreviewTelemetry? get previewTelemetry =>
      EditorPreviewTelemetry.forScenario(_previewScenario);
  EditorInspectorTab get inspectorTab => _inspectorTab;
  bool get inspectorPinnedOpen => _inspectorPinnedOpen;
  bool get hasActiveInspectorTransaction =>
      _inspectorTransactionHistory != null;

  /// Begins a modal property-inspector editing session so live preview and
  /// layout changes can be committed atomically or rolled back together on
  /// cancel. Returns a session token, or `null` if unavailable.
  int? beginInspectorTransaction() {
    if (_disposed || _isSaving || _inspectorTransactionHistory != null) {
      return null;
    }
    _inspectorTransactionHistory = _history;
    _inspectorTransactionSelectedId = _selectedItemId;
    return _activeTransactionToken = ++_inspectorTransactionSeq;
  }

  /// Commits an active inspector session as a single atomic undo step.
  void commitInspectorTransaction({int? token}) {
    if (token != null && token != _activeTransactionToken) return;
    final baselineHistory = _inspectorTransactionHistory;
    if (baselineHistory == null) return;
    _inspectorTransactionHistory = null;
    _inspectorTransactionSelectedId = null;
    _activeTransactionToken = null;
    if (_disposed) return;
    final editedPreset = _history.current;
    final savedBaseline = _history.baseline;
    var next = editedPreset.contentEquals(baselineHistory.current)
        ? baselineHistory
        : baselineHistory.record(editedPreset);
    if (!identical(savedBaseline, baselineHistory.baseline)) {
      next = next.acknowledgeSaved(savedBaseline);
    }
    if (!identical(next, _history)) {
      _history = next;
      notifyListeners();
    }
  }

  /// Reverts all edits (Data, Display, Alerts, and Layout) performed during
  /// the active inspector session back to the pre-session state.
  void rollbackInspectorTransaction({int? token}) {
    if (token != null && token != _activeTransactionToken) return;
    final baselineHistory = _inspectorTransactionHistory;
    if (baselineHistory == null) return;
    final restoredSelected = _inspectorTransactionSelectedId;
    _inspectorTransactionHistory = null;
    _inspectorTransactionSelectedId = null;
    _activeTransactionToken = null;
    if (_disposed) return;
    final savedBaseline = _history.baseline;
    _history = identical(savedBaseline, baselineHistory.baseline)
        ? baselineHistory
        : baselineHistory.acknowledgeSaved(savedBaseline);
    _selectedItemId = restoredSelected;
    _interaction = const EditorCanvasInteraction.idle();
    _validationErrors = const <String>[];
    notifyListeners();
  }

  /// Returns the effective grid rect for [item], reflecting any active drag or
  /// resize preview before commit.
  DashboardRect effectiveRectFor(DashboardItem item) {
    if (_interaction.isActive &&
        _interaction.itemId == item.id &&
        _interaction.draftRect != null) {
      return _interaction.draftRect!;
    }
    return item.rect;
  }

  /// Returns IDs of sibling items currently overlapping the selected or
  /// actively dragged widget.
  Set<String> get activeOverlaps {
    if (_interaction.isActive) return _interaction.overlappingIds;
    final selected = selectedItem;
    if (selected == null) return const <String>{};
    return GridLayoutMath.findOverlappingIds(
      targetRect: selected.rect,
      targetItemId: selected.id,
      items: activePage.items,
    );
  }

  void updateViewportMetrics(GridRuntimeMetrics metrics) {
    _lastMetrics = metrics;
  }

  void selectItem(String? itemId) {
    if (_disposed || _selectedItemId == itemId) return;
    _selectedItemId = itemId;
    notifyListeners();
  }

  void setShowGrid(bool value) {
    if (_disposed || _showGrid == value) return;
    _showGrid = value;
    notifyListeners();
  }

  void setSnapToGrid(bool value) {
    if (_disposed || _snapToGrid == value) return;
    _snapToGrid = value;
    notifyListeners();
  }

  void setShowGuides(bool value) {
    if (_disposed || _showGuides == value) return;
    _showGuides = value;
    notifyListeners();
  }

  void setZoom(double value) {
    final clamped = value.clamp(0.5, 3.0).toDouble();
    if (_disposed || (_zoom - clamped).abs() < 0.001) return;
    _zoom = clamped;
    notifyListeners();
  }

  void zoomIn() => setZoom((_zoom + 0.25).clamp(0.5, 3.0));
  void zoomOut() => setZoom((_zoom - 0.25).clamp(0.5, 3.0));
  void resetZoom() => setZoom(1.0);

  void setPreviewScenario(EditorPreviewScenario scenario) {
    if (_disposed || _previewScenario == scenario) return;
    _previewScenario = scenario;
    notifyListeners();
  }

  void setInspectorTab(EditorInspectorTab tab) {
    if (_disposed || _inspectorTab == tab) return;
    _inspectorTab = tab;
    notifyListeners();
  }

  void setInspectorPinnedOpen(bool open) {
    if (_disposed || _inspectorPinnedOpen == open) return;
    _inspectorPinnedOpen = open;
    notifyListeners();
  }

  /// Dispatches a deterministic [DashboardCommand] through the pure reducer.
  /// Set [recordUndo] to `false` for transient live-preview updates inside an
  /// inspector transaction.
  DashboardReduceResult dispatch(
    DashboardCommand command, {
    bool recordUndo = true,
  }) {
    if (_disposed) {
      return DashboardReduceResult(preset: preset, changed: false);
    }
    final result = _reducer.apply(preset, command);
    if (!result.isValid) {
      _validationErrors = result.validationErrors;
      notifyListeners();
      return result;
    }
    _validationErrors = const <String>[];
    if (!result.changed) return result;

    _history = (command.isUndoable && recordUndo)
        ? _history.record(result.preset)
        : _history.replaceTransient(result.preset);
    if (result.clearSelection) {
      _selectedItemId = null;
    } else if (result.selectedItemId != null) {
      _selectedItemId = result.selectedItemId;
    } else {
      _pruneSelectionIfMissing();
    }
    _interaction = const EditorCanvasInteraction.idle();
    notifyListeners();
    return result;
  }

  void undo() {
    if (_disposed || !canUndo) return;
    _history = _history.undo();
    _interaction = const EditorCanvasInteraction.idle();
    _pruneSelectionIfMissing();
    notifyListeners();
  }

  void redo() {
    if (_disposed || !canRedo) return;
    _history = _history.redo();
    _interaction = const EditorCanvasInteraction.idle();
    _pruneSelectionIfMissing();
    notifyListeners();
  }

  void restoreToSaved() {
    if (_disposed || _isSaving) return;
    _history = _history.restoreToBaseline();
    _interaction = const EditorCanvasInteraction.idle();
    _selectedItemId = null;
    _validationErrors = const <String>[];
    _saveError = null;
    notifyListeners();
  }

  // --- Interactive drag/resize lifecycle (commits single atomic command) ---

  void beginDrag(String itemId) {
    final item = _findItem(itemId);
    if (_disposed || item == null || item.locked) return;
    _selectedItemId = itemId;
    _interaction = EditorCanvasInteraction(
      kind: CanvasInteractionKind.dragging,
      itemId: itemId,
      draftRect: item.rect,
      overlappingIds: GridLayoutMath.findOverlappingIds(
        targetRect: item.rect,
        targetItemId: itemId,
        items: activePage.items,
      ),
    );
    notifyListeners();
  }

  void updateDrag({
    required String itemId,
    required DashboardRect rawRect,
    required GridRuntimeMetrics metrics,
  }) {
    if (_disposed ||
        _interaction.kind != CanvasInteractionKind.dragging ||
        _interaction.itemId != itemId) {
      return;
    }
    final resolver = GridPolicyResolver(preset.grid);
    final snapped = GridLayoutMath.computeMoveSnap(
      movingRect: rawRect,
      movingItemId: itemId,
      siblings: activePage.items,
      resolver: resolver,
      metrics: metrics,
      enableSnap: _snapToGrid,
      keepFullyVisible: true,
    );
    final overlaps = GridLayoutMath.findOverlappingIds(
      targetRect: snapped.rect,
      targetItemId: itemId,
      items: activePage.items,
    );
    final nextGuides = _showGuides ? snapped.guides : const <GridSnapGuide>[];
    if (_interaction.draftRect == snapped.rect &&
        listEquals(_interaction.guides, nextGuides)) {
      return;
    }
    _interaction = EditorCanvasInteraction(
      kind: CanvasInteractionKind.dragging,
      itemId: itemId,
      draftRect: snapped.rect,
      guides: nextGuides,
      overlappingIds: overlaps,
    );
    notifyListeners();
  }

  void commitDrag() {
    if (_disposed || _interaction.kind != CanvasInteractionKind.dragging) {
      return;
    }
    final itemId = _interaction.itemId;
    final rect = _interaction.draftRect;
    _interaction = const EditorCanvasInteraction.idle();
    if (itemId != null && rect != null) {
      final result = dispatch(MoveItemCommand(itemId: itemId, rect: rect));
      if (!result.changed && result.isValid) {
        notifyListeners();
      }
    } else {
      notifyListeners();
    }
  }

  void beginResize(String itemId, GridResizeHandle handle) {
    final item = _findItem(itemId);
    if (_disposed || item == null || item.locked) return;
    _selectedItemId = itemId;
    _interaction = EditorCanvasInteraction(
      kind: CanvasInteractionKind.resizing,
      itemId: itemId,
      draftRect: item.rect,
      resizeHandle: handle,
      overlappingIds: GridLayoutMath.findOverlappingIds(
        targetRect: item.rect,
        targetItemId: itemId,
        items: activePage.items,
      ),
    );
    notifyListeners();
  }

  void updateResize({
    required String itemId,
    required DashboardRect resizedRect,
  }) {
    if (_disposed ||
        _interaction.kind != CanvasInteractionKind.resizing ||
        _interaction.itemId != itemId) {
      return;
    }
    if (_interaction.draftRect == resizedRect) return;
    final overlaps = GridLayoutMath.findOverlappingIds(
      targetRect: resizedRect,
      targetItemId: itemId,
      items: activePage.items,
    );
    _interaction = EditorCanvasInteraction(
      kind: CanvasInteractionKind.resizing,
      itemId: itemId,
      draftRect: resizedRect,
      resizeHandle: _interaction.resizeHandle,
      overlappingIds: overlaps,
    );
    notifyListeners();
  }

  void commitResize() {
    if (_disposed || _interaction.kind != CanvasInteractionKind.resizing) {
      return;
    }
    final itemId = _interaction.itemId;
    final rect = _interaction.draftRect;
    _interaction = const EditorCanvasInteraction.idle();
    if (itemId != null && rect != null) {
      final result = dispatch(ResizeItemCommand(itemId: itemId, rect: rect));
      if (!result.changed && result.isValid) {
        notifyListeners();
      }
    } else {
      notifyListeners();
    }
  }

  void cancelInteraction() {
    if (_disposed || !_interaction.isActive) return;
    _interaction = const EditorCanvasInteraction.idle();
    notifyListeners();
  }

  // --- Concurrency-safe save & exit ---

  /// Persists a deep-cloned snapshot of the current draft.
  ///
  /// Only the exact snapshot sent to persistence is acknowledged as the new
  /// baseline; any edits made while the async write is in flight automatically
  /// keep [hasUnsavedChanges] true.
  Future<bool> save() async {
    if (_disposed || _isSaving) return false;
    final snapshot = preset.deepClone();
    final validation = _validator.validate(snapshot);
    if (!validation.isValid) {
      _validationErrors = validation.errors;
      notifyListeners();
      return false;
    }
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    try {
      final persisted = await _onPersist(snapshot);
      if (_disposed) return false;
      if (persisted) {
        _history = _history.acknowledgeSaved(snapshot);
      } else {
        _saveError = StateError('Dashboard preset save failed.');
      }
      return persisted;
    } on Object catch (error) {
      if (!_disposed) _saveError = error;
      return false;
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Attempts to conclude editing. When [saveChanges] is true, returns `false`
  /// if saving fails OR if concurrent edits arrived while saving was pending.
  Future<bool> finish({required bool saveChanges}) async {
    if (_disposed || _isSaving) return false;
    if (!saveChanges) return true;
    final saved = await save();
    return saved && !hasUnsavedChanges;
  }

  DashboardItem? _findItem(String itemId) {
    for (final item in activePage.items) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  void _pruneSelectionIfMissing() {
    if (_selectedItemId != null && _findItem(_selectedItemId!) == null) {
      _selectedItemId = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
