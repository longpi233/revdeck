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
  int _pendingEditorWrites = 0;
  List<void Function()>? _changesDuringEditorWrite;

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
    _changeLibrary(() => _activeProjectId = projectId);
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
    _addAndSelect(project);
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
    _addAndSelect(copy);
    _notifySafely();
    _schedulePersist();
    return id;
  }

  void renameProject(String projectId, String name) {
    _requireReady();
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _changeLibrary(() {
      final project = findProject(projectId);
      if (project != null) {
        _replaceProject(project.copyWith(name: trimmed, source: 'user'));
      }
    });
    _notifySafely();
    _schedulePersist();
  }

  void deleteProject(String projectId) {
    _requireReady();
    if (!_projects.any((project) => project.id == projectId)) return;
    DashboardPreset? fallback;
    _changeLibrary(() {
      final remaining = _projects
          .where((project) => project.id != projectId)
          .toList();
      if (remaining.isEmpty) {
        remaining.add(
          fallback ??= DashboardPreset.blank(
            id: 'dashboard-${DateTime.now().microsecondsSinceEpoch}',
            name: 'Dashboard 1',
          ),
        );
      }
      _projects = remaining;
      if (findProject(_activeProjectId) == null) {
        _activeProjectId = _projects.first.id;
      }
    });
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
    _changeLibrary(() {
      final project = findProject(current.id);
      if (project != null && project.pages.any((page) => page.id == pageId)) {
        _replaceProject(
          project.copyWithPages(project.pages, activePageId: pageId),
        );
      }
    });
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
    final replayCommand = switch (command) {
      AddPageCommand() => AddPageCommand(
        pageId: result.preset.activePageId,
        name: result.preset.activePage.name,
      ),
      DuplicatePageCommand() => DuplicatePageCommand(
        pageId: command.pageId,
        newPageId: result.preset.activePageId,
        newName: result.preset.activePage.name,
      ),
      _ => command,
    };
    _changeLibrary(() {
      final project = findProject(projectId);
      if (project == null) return;
      final rebased = identical(project, target)
          ? result
          : _reducer.apply(project, replayCommand);
      if (rebased.isValid && rebased.changed) _replaceProject(rebased.preset);
    });
    _error = null;
    _notifySafely();
    _schedulePersist();
    return true;
  }

  /// Commits a validated edited [DashboardPreset] snapshot from an isolated
  /// [DashboardEditorController] session into the library and persists it.
  ///
  /// The in-memory library is updated only after persistence succeeds so a
  /// failed save can never leak an unaccepted draft into subsequent auto-saves.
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
    final original = findProject(normalized.id);
    _pendingWrites++;
    _pendingEditorWrites++;
    final operation = _persistTail.then<void>((_) async {
      final laterChanges = <void Function()>[];
      try {
        final current = findProject(normalized.id);
        if (original != null && current == null) {
          throw StateError('The edited dashboard was deleted');
        }
        // Keep a newer project title or runtime selection made while waiting
        // behind an older save.
        var saved = normalized;
        if (current != null && original != null) {
          if (original.name != current.name) {
            saved = saved.copyWith(name: current.name);
          }
          if (original.activePageId != current.activePageId &&
              saved.pages.any((page) => page.id == current.activePageId)) {
            saved = saved.copyWithPages(
              saved.pages,
              activePageId: current.activePageId,
            );
          }
        }
        final nextProjects = current != null
            ? _projects
                  .map((project) => project.id == saved.id ? saved : project)
                  .toList(growable: false)
            : <DashboardPreset>[..._projects, saved];
        final nextActiveId = current != null ? _activeProjectId : saved.id;
        final librarySnapshot = DashboardPresetLibrary(
          presets: nextProjects,
          activePresetId: nextActiveId,
        ).deepClone();
        _changesDuringEditorWrite = laterChanges;
        await _repository.saveLibrary(librarySnapshot);
        if (_disposed && laterChanges.isEmpty) return;
        _projects = nextProjects;
        _activeProjectId = nextActiveId;
        for (final change in laterChanges) {
          change();
        }
        if (!_disposed) _error = null;
      } on Object catch (error) {
        if (!_disposed) _error = error;
        rethrow;
      } finally {
        _changesDuringEditorWrite = null;
        _pendingEditorWrites--;
        _pendingWrites--;
        _notifySafely();
      }
    });
    _persistTail = operation.then<void>((_) {}, onError: (_, __) {});
    _notifySafely();
    try {
      await operation;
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
      _addAndSelect(imported);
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

  void _changeLibrary(void Function() change) {
    change();
    _changesDuringEditorWrite?.add(change);
  }

  void _addAndSelect(DashboardPreset project) {
    _changeLibrary(() {
      _projects = [..._projects, project];
      _activeProjectId = project.id;
    });
  }

  void _schedulePersist() {
    unawaited(_persistLibrary().then<void>((_) {}, onError: (_, __) {}));
  }

  Future<void> _persistLibrary() async {
    _requireReady();
    // An autosave queued behind an editor write needs the accepted draft and
    // any library mutations that occurred while that write was in flight.
    DashboardPresetLibrary capture() => DashboardPresetLibrary(
      presets: _projects,
      activePresetId: _activeProjectId,
    ).deepClone();
    final snapshot = _pendingEditorWrites == 0 ? capture() : null;
    _pendingWrites++;
    final operation = _persistTail.then<void>((_) async {
      try {
        await _repository.saveLibrary(snapshot ?? capture());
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
    _notifySafely();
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
