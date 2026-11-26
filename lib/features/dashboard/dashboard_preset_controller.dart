import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';

class DashboardPresetController extends ChangeNotifier {
  DashboardPresetController(this._repository) {
    final demo = DashboardPreset.demo();
    _projects = <DashboardPreset>[demo];
    _activeProjectId = demo.id;
    unawaited(load());
  }

  final DashboardPresetRepository _repository;
  final DashboardPresetValidator _validator = const DashboardPresetValidator();
  final List<DashboardPreset> _undoStack = <DashboardPreset>[];
  final List<DashboardPreset> _redoStack = <DashboardPreset>[];

  late List<DashboardPreset> _projects;
  late String _activeProjectId;
  DashboardPreset? _editingSnapshot;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  Object? _error;
  Future<void> _persistTail = Future<void>.value();
  bool _disposed = false;
  bool _loaded = false;
  int _pendingWrites = 0;

  List<DashboardPreset> get projects => List.unmodifiable(_projects);
  String get activeProjectId => _activeProjectId;
  DashboardPreset get preset => _projects.firstWhere(
    (candidate) => candidate.id == _activeProjectId,
    orElse: () => _projects.first,
  );
  DashboardPage get activePage => preset.activePage;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving || _pendingWrites > 0;
  bool get isLoaded => _loaded;
  bool get isEditing => _editingSnapshot != null;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  Object? get error => _error;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void _notifyListenersSafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    if (_isLoading || _disposed || isEditing || isSaving) return;
    _isLoading = true;
    _loaded = false;
    _error = null;
    _notifyListenersSafely();
    try {
      final library = await _repository.loadLibrary();
      if (_disposed) return;
      library.validate();
      _projects = library.presets.map(_normalizeLegacyFlags).toList();
      _activeProjectId =
          _projects.any((preset) => preset.id == library.activePresetId)
          ? library.activePresetId
          : _projects.first.id;
      _undoStack.clear();
      _redoStack.clear();
      _loaded = true;
    } on Object catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      _notifyListenersSafely();
    }
  }

  void _requireReady({bool managingProjects = false}) {
    if (_disposed || !_loaded) {
      throw StateError('Dashboard library is not ready; retry loading first.');
    }
    if (managingProjects && isEditing) {
      throw StateError('Finish the edit session before managing projects.');
    }
  }

  void selectProject(String projectId) {
    _requireReady(managingProjects: true);
    if (!_projects.any((project) => project.id == projectId) ||
        projectId == _activeProjectId) {
      return;
    }
    _activeProjectId = projectId;
    _editingSnapshot = null;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _notifyListenersSafely();
    _schedulePersist();
  }

  String createProject(String name) {
    _requireReady(managingProjects: true);
    final id = 'dashboard-${DateTime.now().microsecondsSinceEpoch}';
    final project = _blankPreset(id: id, name: name.trim());
    _projects = <DashboardPreset>[..._projects, project];
    _activeProjectId = id;
    _undoStack.clear();
    _redoStack.clear();
    _notifyListenersSafely();
    _schedulePersist();
    return id;
  }

  void renameProject(String projectId, String name) {
    _requireReady(managingProjects: true);
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _projects = _projects
        .map(
          (project) => project.id == projectId
              ? project.copyWith(name: trimmed, source: 'user')
              : project,
        )
        .toList(growable: false);
    _notifyListenersSafely();
    _schedulePersist();
  }

  void deleteProject(String projectId) {
    _requireReady(managingProjects: true);
    if (!_projects.any((project) => project.id == projectId)) return;
    final remaining = _projects
        .where((project) => project.id != projectId)
        .toList(growable: true);
    if (remaining.isEmpty) {
      final replacement = _blankPreset(
        id: 'dashboard-${DateTime.now().microsecondsSinceEpoch}',
        name: 'Dashboard 1',
      );
      remaining.add(replacement);
    }
    _projects = remaining;
    if (!_projects.any((project) => project.id == _activeProjectId)) {
      _activeProjectId = _projects.first.id;
    }
    _editingSnapshot = null;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _notifyListenersSafely();
    _schedulePersist();
  }

  String exportProjectJson(String projectId) {
    final project = _projects.firstWhere(
      (candidate) => candidate.id == projectId,
      orElse: () => preset,
    );
    return project.toJsonString();
  }

  String exportJson() => preset.toJsonString();

  String? importProjectJson(String source) {
    _requireReady(managingProjects: true);
    try {
      var imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        _notifyListenersSafely();
        return null;
      }
      if (_projects.any((project) => project.id == imported.id)) {
        imported = imported.copyWith(
          id: '${imported.id}-${DateTime.now().microsecondsSinceEpoch}',
        );
      }
      imported = _normalizeLegacyFlags(imported.copyWith(source: 'imported'));
      _undoStack.clear();
      _redoStack.clear();
      _hasUnsavedChanges = false;
      _projects = <DashboardPreset>[..._projects, imported];
      _activeProjectId = imported.id;
      _error = null;
      _notifyListenersSafely();
      _schedulePersist();
      return imported.id;
    } on Object catch (error) {
      _error = error;
      _notifyListenersSafely();
      return null;
    }
  }

  bool importJson(String source) {
    try {
      final imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        _notifyListenersSafely();
        return false;
      }
      _commit(imported.copyWith(id: preset.id, name: preset.name));
      _error = null;
      return true;
    } on Object catch (error) {
      _error = error;
      _notifyListenersSafely();
      return false;
    }
  }

  DashboardPresetValidationResult validateCurrent() {
    return _validator.validate(preset);
  }

  void beginEditing() {
    _requireReady();
    if (isEditing) return;
    _editingSnapshot = preset;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _notifyListenersSafely();
  }

  Future<bool> saveEditing() async {
    _requireReady();
    if (!isEditing || _isSaving) return false;
    final savedPreset = DashboardPreset.fromJsonString(preset.toJsonString());
    final validation = _validator.validate(savedPreset);
    if (!validation.isValid) {
      _error = FormatException(validation.errors.join('; '));
      _notifyListenersSafely();
      return false;
    }
    _isSaving = true;
    _notifyListenersSafely();
    try {
      await _persistLibrary();
      if (_disposed) return false;
      // Only acknowledge the snapshot actually sent to the repository.
      // Dragging or editing while the write is pending must remain dirty.
      _editingSnapshot = savedPreset;
      _refreshDirtyState();
      return true;
    } on Object catch (_) {
      return false; // _persistLibrary records the error for the UI.
    } finally {
      _isSaving = false;
      _notifyListenersSafely();
    }
  }

  void _refreshDirtyState() {
    Map<String, dynamic> content(DashboardPreset value) => value.toJson()
      ..remove('activePageId')
      ..remove('source');
    _hasUnsavedChanges =
        _editingSnapshot != null &&
        jsonEncode(content(preset)) != jsonEncode(content(_editingSnapshot!));
  }

  void restoreEditingSnapshot() {
    if (_disposed || _isSaving) return;
    final snapshot = _editingSnapshot;
    if (snapshot == null) return;
    _replaceActivePreset(snapshot);
    _undoStack.clear();
    _redoStack.clear();
    _hasUnsavedChanges = false;
    _notifyListenersSafely();
  }

  Future<bool> finishEditing({required bool saveChanges}) async {
    if (_disposed || _isSaving) return false;
    if (!isEditing) return true;
    if (saveChanges) {
      final saved = await saveEditing();
      if (!saved || _hasUnsavedChanges) return false;
    } else {
      restoreEditingSnapshot();
    }
    _editingSnapshot = null;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _notifyListenersSafely();
    return true;
  }

  void setActivePage(String pageId) {
    _requireReady();
    if (!preset.pages.any((page) => page.id == pageId) ||
        pageId == preset.activePageId) {
      return;
    }
    _replaceActivePreset(
      preset.copyWithPages(preset.pages, activePageId: pageId),
    );
    _notifyListenersSafely();
    if (!isEditing) _schedulePersist();
  }

  void renameActivePage(String name) => renamePage(activePage.id, name);

  void renamePage(String pageId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final pages = preset.pages
        .map((page) => page.id == pageId ? page.copyWith(name: trimmed) : page)
        .toList(growable: false);
    _commit(preset.copyWithPages(pages));
  }

  void reorderPages(int oldIndex, int newIndex) {
    _requireReady();
    if (oldIndex < 0 || oldIndex >= preset.pages.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 ||
        newIndex >= preset.pages.length ||
        newIndex == oldIndex) {
      return;
    }
    final reordered = <DashboardPage>[...preset.pages];
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    final normalized = reordered
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(order: entry.key))
        .toList(growable: false);
    _commit(preset.copyWithPages(normalized));
  }

  String addPage({String? name}) {
    final nextIndex = preset.pages.length;
    final page = DashboardPage(
      id: 'page-${DateTime.now().microsecondsSinceEpoch}',
      name: name?.trim().isNotEmpty == true
          ? name!.trim()
          : 'Page ${nextIndex + 1}',
      order: nextIndex,
    );
    _commit(
      preset.copyWithPages(<DashboardPage>[
        ...preset.pages,
        page,
      ], activePageId: page.id),
    );
    return page.id;
  }

  void removeActivePage() => removePage(activePage.id);

  void removePage(String pageId) {
    if (preset.pages.length <= 1) return;
    final index = preset.pages.indexWhere((page) => page.id == pageId);
    if (index < 0) return;
    final pages = <DashboardPage>[...preset.pages]..removeAt(index);
    final normalized = pages
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(order: entry.key))
        .toList(growable: false);
    final activeId = pageId == preset.activePageId
        ? normalized[index.clamp(0, normalized.length - 1)].id
        : preset.activePageId;
    _commit(preset.copyWithPages(normalized, activePageId: activeId));
  }

  String addItem({
    required String type,
    DashboardRect? rect,
    Map<String, String>? bindings,
    Map<String, dynamic>? settings,
  }) {
    final id =
        '${type.replaceAll('_', '-')}-${DateTime.now().microsecondsSinceEpoch}';
    final item = DashboardItem(
      id: id,
      type: type,
      rect: rect ?? DashboardWidgetCatalog.defaultRect(type),
      zIndex: activePage.items.length,
      bindings: bindings ?? DashboardWidgetCatalog.defaultBindings(type),
      settings: settings ?? DashboardWidgetCatalog.defaultSettings(type),
    );
    _updateActivePage(<DashboardItem>[...activePage.items, item]);
    return id;
  }

  void removeItem(String itemId) {
    _updateActivePage(
      activePage.items
          .where((item) => item.id != itemId)
          .toList(growable: false),
    );
  }

  void moveItem(String itemId, DashboardRect rect) {
    final item = _findItem(itemId);
    if (item == null || item.locked || item.rect == rect) return;
    _updateItem(item.copyWith(rect: rect));
  }

  void resizeItem(String itemId, DashboardRect rect) {
    final item = _findItem(itemId);
    if (item == null || item.locked || item.rect == rect) return;
    _updateItem(item.copyWith(rect: rect));
  }

  void replaceItem(DashboardItem updated) {
    if (_findItem(updated.id) == null) return;
    _updateItem(updated.copyWith(visible: true));
  }

  void updateItem(
    String itemId, {
    String? type,
    Map<String, String>? bindings,
    Map<String, dynamic>? settings,
    Map<String, dynamic>? style,
    bool? visible,
    bool? locked,
  }) {
    final item = _findItem(itemId);
    if (item == null) return;
    _updateItem(
      item.copyWith(
        type: type ?? item.type,
        bindings: bindings ?? item.bindings,
        settings: settings ?? item.settings,
        style: style ?? item.style,
        visible: true,
        locked: locked ?? item.locked,
      ),
    );
  }

  void reorderItem(String itemId, {required bool forward}) {
    final ordered = <DashboardItem>[...activePage.items]
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    final index = ordered.indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    final item = ordered.removeAt(index);
    if (forward) {
      ordered.add(item);
    } else {
      ordered.insert(0, item);
    }
    final normalized = ordered
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(zIndex: entry.key))
        .toList(growable: false);
    _updateActivePage(normalized);
  }

  String? duplicateItem(String itemId) {
    final item = _findItem(itemId);
    if (item == null) return null;
    final id = '${item.id}-copy-${DateTime.now().microsecondsSinceEpoch}';
    DashboardItem cloneChild(DashboardItem child) => child.copyWith(
      id: '$id/${child.id}',
      children: child.children.map(cloneChild).toList(growable: false),
    );
    final copy = item.copyWith(
      id: id,
      children: item.children.map(cloneChild).toList(growable: false),
      rect: item.rect.copyWith(x: item.rect.x + 2, y: item.rect.y + 2),
      zIndex: activePage.items.length,
      visible: true,
    );
    _updateActivePage(<DashboardItem>[...activePage.items, copy]);
    return id;
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(preset);
    _replaceActivePreset(_undoStack.removeLast());
    _refreshDirtyState();
    _notifyListenersSafely();
    if (!isEditing) _schedulePersist();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(preset);
    _replaceActivePreset(_redoStack.removeLast());
    _refreshDirtyState();
    _notifyListenersSafely();
    if (!isEditing) _schedulePersist();
  }

  Future<void> save() async {
    _requireReady();
    if (isEditing) {
      await saveEditing();
    } else {
      try {
        await _persistLibrary();
      } on Object catch (_) {
        // Error is exposed to the project management screen, not unhandled.
      }
    }
  }

  DashboardItem? _findItem(String itemId) {
    for (final item in activePage.items) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  void _updateItem(DashboardItem updated) {
    final items = activePage.items
        .map((item) => item.id == updated.id ? updated : item)
        .toList(growable: false);
    _updateActivePage(items);
  }

  void _updateActivePage(List<DashboardItem> items) {
    final page = activePage.copyWith(items: items);
    final pages = preset.pages
        .map((candidate) => candidate.id == page.id ? page : candidate)
        .toList(growable: false);
    _commit(preset.copyWithPages(pages));
  }

  void _commit(DashboardPreset next) {
    _requireReady();
    final validation = _validator.validate(next);
    if (!validation.isValid) {
      _error = FormatException(validation.errors.join('; '));
      _notifyListenersSafely();
      return;
    }
    if (next.toJsonString() == preset.toJsonString()) return;
    _undoStack.add(preset);
    if (_undoStack.length > 50) _undoStack.removeAt(0);
    _redoStack.clear();
    _replaceActivePreset(next.copyWith(source: 'user'));
    _refreshDirtyState();
    _notifyListenersSafely();
    if (!isEditing) _schedulePersist();
  }

  void _replaceActivePreset(DashboardPreset next) {
    _projects = _projects
        .map((project) => project.id == _activeProjectId ? next : project)
        .toList(growable: false);
  }

  void _schedulePersist() {
    unawaited(_persistLibrary().then<void>((_) {}, onError: (_, __) {}));
  }

  Future<void> _persistLibrary() async {
    _requireReady();
    // Deep copy before queuing: neither later edits nor callers' mutable maps
    // can alter the content of an already requested save.
    late final DashboardPresetLibrary snapshot;
    try {
      snapshot = DashboardPresetLibrary.fromJson(
        jsonDecode(
              jsonEncode(
                DashboardPresetLibrary(
                  presets: _projects,
                  activePresetId: _activeProjectId,
                ).toJson(),
              ),
            )
            as Map<String, dynamic>,
      );
    } on Object catch (error) {
      if (!_disposed) _error = error;
      _notifyListenersSafely();
      rethrow;
    }
    _pendingWrites++;
    _notifyListenersSafely();
    final operation = _persistTail.then<void>((_) async {
      try {
        await _repository.saveLibrary(snapshot);
        if (!_disposed) _error = null;
      } on Object catch (error) {
        if (!_disposed) _error = error;
        rethrow;
      } finally {
        _pendingWrites--;
        _notifyListenersSafely();
      }
    });
    _persistTail = operation.then<void>((_) {}, onError: (_, __) {});
    await operation;
  }

  DashboardPreset _normalizeLegacyFlags(DashboardPreset source) {
    final pages = source.pages
        .map(
          (page) => page.copyWith(
            items: page.items.map(_normalizeItem).toList(growable: false),
          ),
        )
        .toList(growable: false);
    return source.copyWithPages(pages);
  }

  DashboardItem _normalizeItem(DashboardItem item) {
    return item.copyWith(
      visible: true,
      children: item.children.map(_normalizeItem).toList(growable: false),
    );
  }

  DashboardPreset _blankPreset({required String id, required String name}) {
    final page = DashboardPage(id: 'main', name: 'Main', order: 0);
    return DashboardPreset(
      schemaVersion: 2,
      type: 'dashboard_preset',
      id: id,
      name: name.isEmpty ? 'Dashboard' : name,
      source: 'user',
      grid: const DashboardGridPolicy(),
      theme: const DashboardTheme(),
      deck: DashboardDeck(pages: <DashboardPage>[page], activePageId: page.id),
    );
  }
}
