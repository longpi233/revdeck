import 'dart:async';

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

  List<DashboardPreset> get projects => List.unmodifiable(_projects);
  String get activeProjectId => _activeProjectId;
  DashboardPreset get preset => _projects.firstWhere(
    (candidate) => candidate.id == _activeProjectId,
    orElse: () => _projects.first,
  );
  DashboardPage get activePage => preset.activePage;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isEditing => _editingSnapshot != null;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  Object? get error => _error;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final library = await _repository.loadLibrary();
      _projects = library.presets.map(_normalizeLegacyFlags).toList();
      _activeProjectId =
          _projects.any((preset) => preset.id == library.activePresetId)
          ? library.activePresetId
          : _projects.first.id;
    } on Object catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectProject(String projectId) {
    if (!_projects.any((project) => project.id == projectId) ||
        projectId == _activeProjectId) {
      return;
    }
    _activeProjectId = projectId;
    _editingSnapshot = null;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
    unawaited(_persistLibrary());
  }

  String createProject(String name) {
    final id = 'dashboard-${DateTime.now().microsecondsSinceEpoch}';
    final project = _blankPreset(id: id, name: name.trim());
    _projects = <DashboardPreset>[..._projects, project];
    _activeProjectId = id;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
    unawaited(_persistLibrary());
    return id;
  }

  void renameProject(String projectId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _projects = _projects
        .map(
          (project) => project.id == projectId
              ? project.copyWith(name: trimmed, source: 'user')
              : project,
        )
        .toList(growable: false);
    notifyListeners();
    unawaited(_persistLibrary());
  }

  void deleteProject(String projectId) {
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
    notifyListeners();
    unawaited(_persistLibrary());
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
    try {
      var imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        notifyListeners();
        return null;
      }
      if (_projects.any((project) => project.id == imported.id)) {
        imported = imported.copyWith(
          id: '${imported.id}-${DateTime.now().microsecondsSinceEpoch}',
        );
      }
      imported = imported.copyWith(source: 'imported');
      _projects = <DashboardPreset>[..._projects, imported];
      _activeProjectId = imported.id;
      _error = null;
      notifyListeners();
      unawaited(_persistLibrary());
      return imported.id;
    } on Object catch (error) {
      _error = error;
      notifyListeners();
      return null;
    }
  }

  bool importJson(String source) {
    try {
      final imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        notifyListeners();
        return false;
      }
      _commit(imported.copyWith(id: preset.id, name: preset.name));
      _error = null;
      return true;
    } on Object catch (error) {
      _error = error;
      notifyListeners();
      return false;
    }
  }

  DashboardPresetValidationResult validateCurrent() {
    return _validator.validate(preset);
  }

  void beginEditing() {
    if (isEditing) return;
    _editingSnapshot = preset;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
  }

  Future<bool> saveEditing() async {
    final validation = _validator.validate(preset);
    if (!validation.isValid) {
      _error = FormatException(validation.errors.join('; '));
      notifyListeners();
      return false;
    }
    _isSaving = true;
    notifyListeners();
    try {
      await _persistLibrary();
      _editingSnapshot = preset;
      _hasUnsavedChanges = false;
      _error = null;
      return true;
    } on Object catch (error) {
      _error = error;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void restoreEditingSnapshot() {
    final snapshot = _editingSnapshot;
    if (snapshot == null) return;
    _replaceActivePreset(snapshot);
    _undoStack.clear();
    _redoStack.clear();
    _hasUnsavedChanges = false;
    notifyListeners();
  }

  Future<bool> finishEditing({required bool saveChanges}) async {
    if (!isEditing) return true;
    if (saveChanges) {
      final saved = await saveEditing();
      if (!saved) return false;
    } else {
      restoreEditingSnapshot();
    }
    _editingSnapshot = null;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
    return true;
  }

  void setActivePage(String pageId) {
    if (!preset.pages.any((page) => page.id == pageId) ||
        pageId == preset.activePageId) {
      return;
    }
    _replaceActivePreset(
      preset.copyWithPages(preset.pages, activePageId: pageId),
    );
    notifyListeners();
    if (!isEditing) unawaited(_persistLibrary());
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
    final copy = item.copyWith(
      id: id,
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
    _hasUnsavedChanges = isEditing;
    notifyListeners();
    if (!isEditing) unawaited(_persistLibrary());
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(preset);
    _replaceActivePreset(_redoStack.removeLast());
    _hasUnsavedChanges = isEditing;
    notifyListeners();
    if (!isEditing) unawaited(_persistLibrary());
  }

  Future<void> save() async {
    if (isEditing) {
      await saveEditing();
      return;
    }
    _isSaving = true;
    notifyListeners();
    try {
      await _persistLibrary();
      _error = null;
    } on Object catch (error) {
      _error = error;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> reset() async {
    _commit(DashboardPreset.demo().copyWith(id: preset.id, name: preset.name));
    await save();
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
    if (next.toJsonString() == preset.toJsonString()) return;
    _undoStack.add(preset);
    if (_undoStack.length > 50) _undoStack.removeAt(0);
    _redoStack.clear();
    _replaceActivePreset(next.copyWith(source: 'user'));
    _hasUnsavedChanges = isEditing;
    notifyListeners();
    if (!isEditing) unawaited(_persistLibrary());
  }

  void _replaceActivePreset(DashboardPreset next) {
    _projects = _projects
        .map((project) => project.id == _activeProjectId ? next : project)
        .toList(growable: false);
  }

  Future<void> _persistLibrary() async {
    await _repository.saveLibrary(
      DashboardPresetLibrary(
        presets: _projects,
        activePresetId: _activeProjectId,
      ),
    );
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
