import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_reducer.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';

enum DashboardStarterTemplate { blank, defaultDriving, sportCluster }

/// Manages the persisted collection of dashboard projects, active selection,
/// runtime active-page tracking, import/export, and serialized FIFO Drift
/// persistence.
///
/// Editing sessions are deliberately isolated inside [DashboardEditorController]
/// so draft mutations, undo stacks, and selection state never pollute or lock
/// the global project library.
class DashboardLibraryController extends ChangeNotifier {
  DashboardLibraryController(
    this._repository, {
    DashboardPresetValidator validator = const DashboardPresetValidator(),
    DashboardEditorReducer reducer = const DashboardEditorReducer(),
  }) : _validator = validator,
       _reducer = reducer {
    final demo = DashboardPreset.demo();
    _projects = <DashboardPreset>[demo];
    _activeProjectId = demo.id;
    unawaited(load());
  }

  final DashboardPresetRepository _repository;
  final DashboardPresetValidator _validator;
  final DashboardEditorReducer _reducer;

  late List<DashboardPreset> _projects;
  late String _activeProjectId;
  bool _isLoading = false;
  bool _loaded = false;
  Object? _error;
  Future<void> _persistTail = Future<void>.value();
  bool _disposed = false;
  int _pendingWrites = 0;

  List<DashboardPreset> get projects =>
      List<DashboardPreset>.unmodifiable(_projects);
  String get activeProjectId => _activeProjectId;
  DashboardPreset get activePreset => _projects.firstWhere(
    (candidate) => candidate.id == _activeProjectId,
    orElse: () => _projects.first,
  );
  DashboardPage get activePage => activePreset.activePage;
  bool get isLoading => _isLoading;
  bool get isLoaded => _loaded;
  bool get isSaving => _pendingWrites > 0;
  Object? get error => _error;

  DashboardPreset? findProject(String projectId) {
    for (final project in _projects) {
      if (project.id == projectId) return project;
    }
    return null;
  }

  void _notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    if (_isLoading || _disposed || isSaving) return;
    _isLoading = true;
    _loaded = false;
    _error = null;
    _notifySafely();
    try {
      final library = await _repository.loadLibrary();
      if (_disposed) return;
      library.validate();
      _projects = library.presets.map(_normalizeLegacyFlags).toList();
      _activeProjectId =
          _projects.any((preset) => preset.id == library.activePresetId)
          ? library.activePresetId
          : _projects.first.id;
      _loaded = true;
    } on Object catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      _notifySafely();
    }
  }

  void _requireReady() {
    if (_disposed || !_loaded) {
      throw StateError('Dashboard library is not ready; retry loading first.');
    }
  }

  void selectProject(String projectId) {
    _requireReady();
    if (!_projects.any((project) => project.id == projectId) ||
        projectId == _activeProjectId) {
      return;
    }
    _activeProjectId = projectId;
    _notifySafely();
    _schedulePersist();
  }

  String createProject(
    String name, {
    DashboardStarterTemplate template = DashboardStarterTemplate.blank,
  }) {
    _requireReady();
    final id = 'dashboard-${DateTime.now().microsecondsSinceEpoch}';
    final trimmed = name.trim().isEmpty ? 'Dashboard' : name.trim();
    final project = switch (template) {
      DashboardStarterTemplate.blank => DashboardPreset.blank(
        id: id,
        name: trimmed,
      ),
      DashboardStarterTemplate.defaultDriving =>
        DashboardPreset.demo().copyWith(id: id, name: trimmed, source: 'user'),
      DashboardStarterTemplate.sportCluster => DashboardPreset.sportCluster(
        id: id,
        name: trimmed,
      ),
    };
    _projects = <DashboardPreset>[..._projects, project];
    _activeProjectId = id;
    _notifySafely();
    _schedulePersist();
    return id;
  }

  String? duplicateProject(String projectId, {String? name}) {
    _requireReady();
    final source = findProject(projectId);
    if (source == null) return null;
    final id = 'dashboard-${DateTime.now().microsecondsSinceEpoch}';
    final copy = source.deepClone().copyWith(
      id: id,
      name: name?.trim().isNotEmpty == true
          ? name!.trim()
          : '${source.name} (Copy)',
      source: 'user',
    );
    _projects = <DashboardPreset>[..._projects, copy];
    _activeProjectId = id;
    _notifySafely();
    _schedulePersist();
    return id;
  }

  void renameProject(String projectId, String name) {
    _requireReady();
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _projects = _projects
        .map(
          (project) => project.id == projectId
              ? project.copyWith(name: trimmed, source: 'user')
              : project,
        )
        .toList(growable: false);
    _notifySafely();
    _schedulePersist();
  }

  void deleteProject(String projectId) {
    _requireReady();
    if (!_projects.any((project) => project.id == projectId)) return;
    final remaining = _projects
        .where((project) => project.id != projectId)
        .toList(growable: true);
    if (remaining.isEmpty) {
      remaining.add(
        DashboardPreset.blank(
          id: 'dashboard-${DateTime.now().microsecondsSinceEpoch}',
          name: 'Dashboard 1',
        ),
      );
    }
    _projects = remaining;
    if (!_projects.any((project) => project.id == _activeProjectId)) {
      _activeProjectId = _projects.first.id;
    }
    _notifySafely();
    _schedulePersist();
  }

  /// Runtime page switching (persisted asynchronously).
  void setActivePage(String pageId) {
    _requireReady();
    final current = activePreset;
    if (!current.pages.any((page) => page.id == pageId) ||
        pageId == current.activePageId) {
      return;
    }
    _replaceProject(current.copyWithPages(current.pages, activePageId: pageId));
    _notifySafely();
    _schedulePersist();
  }

  /// Applies a page-level [DashboardCommand] directly to a project from the
  /// project management sheet (outside an interactive canvas edit session).
  bool applyProjectCommand(String projectId, DashboardCommand command) {
    _requireReady();
    final target = findProject(projectId);
    if (target == null) return false;
    final result = _reducer.apply(target, command);
    if (!result.isValid) {
      _error = FormatException(result.validationErrors.join('; '));
      _notifySafely();
      return false;
    }
    if (!result.changed) return false;
    _replaceProject(result.preset);
    _error = null;
    _notifySafely();
    _schedulePersist();
    return true;
  }

  /// Commits a validated edited [DashboardPreset] snapshot from an isolated
  /// [DashboardEditorController] session into the library and persists it.
  Future<bool> commitEditedPreset(DashboardPreset edited) async {
    _requireReady();
    final snapshot = edited.deepClone();
    final validation = _validator.validate(snapshot);
    if (!validation.isValid) {
      _error = FormatException(validation.errors.join('; '));
      _notifySafely();
      return false;
    }
    final normalized = _normalizeLegacyFlags(snapshot.copyWith(source: 'user'));
    if (_projects.any((project) => project.id == normalized.id)) {
      _replaceProject(normalized);
    } else {
      _projects = <DashboardPreset>[..._projects, normalized];
      _activeProjectId = normalized.id;
    }
    _notifySafely();
    try {
      await _persistLibrary();
      return true;
    } on Object catch (_) {
      return false; // Error stored on controller for retry UX.
    }
  }

  String exportProjectJson(String projectId) {
    final project = findProject(projectId) ?? activePreset;
    return project.toJsonString();
  }

  String? importProjectJson(String source) {
    _requireReady();
    try {
      var imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        _notifySafely();
        return null;
      }
      if (_projects.any((project) => project.id == imported.id)) {
        imported = imported.copyWith(
          id: '${imported.id}-${DateTime.now().microsecondsSinceEpoch}',
        );
      }
      imported = _normalizeLegacyFlags(imported.copyWith(source: 'imported'));
      _projects = <DashboardPreset>[..._projects, imported];
      _activeProjectId = imported.id;
      _error = null;
      _notifySafely();
      _schedulePersist();
      return imported.id;
    } on Object catch (error) {
      _error = error;
      _notifySafely();
      return null;
    }
  }

  Future<bool> retrySave() async {
    _requireReady();
    try {
      await _persistLibrary();
      return true;
    } on Object catch (_) {
      return false;
    }
  }

  void _replaceProject(DashboardPreset next) {
    _projects = _projects
        .map((project) => project.id == next.id ? next : project)
        .toList(growable: false);
  }

  void _schedulePersist() {
    unawaited(_persistLibrary().then<void>((_) {}, onError: (_, __) {}));
  }

  Future<void> _persistLibrary() async {
    _requireReady();
    late final DashboardPresetLibrary snapshot;
    try {
      snapshot = DashboardPresetLibrary(
        presets: _projects,
        activePresetId: _activeProjectId,
      ).deepClone();
    } on Object catch (error) {
      if (!_disposed) _error = error;
      _notifySafely();
      rethrow;
    }
    _pendingWrites++;
    _notifySafely();
    final operation = _persistTail.then<void>((_) async {
      try {
        await _repository.saveLibrary(snapshot);
        if (!_disposed) _error = null;
      } on Object catch (error) {
        if (!_disposed) _error = error;
        rethrow;
      } finally {
        _pendingWrites--;
        _notifySafely();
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
}
