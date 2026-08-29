import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';

class DashboardPresetController extends ChangeNotifier {
  DashboardPresetController(this._repository)
    : _preset = DashboardPreset.demo() {
    unawaited(load());
  }

  final DashboardPresetRepository _repository;
  DashboardPreset _preset;
  final List<DashboardPreset> _undoStack = <DashboardPreset>[];
  final List<DashboardPreset> _redoStack = <DashboardPreset>[];
  final DashboardPresetValidator _validator = const DashboardPresetValidator();
  bool _isLoading = false;
  bool _isSaving = false;
  Object? _error;

  DashboardPreset get preset => _preset;
  DashboardPage get activePage => _preset.activePage;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  Object? get error => _error;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _preset = await _repository.loadDefault();
    } on Object catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setActivePage(String pageId) {
    if (!_preset.pages.any((page) => page.id == pageId) ||
        pageId == _preset.activePageId) {
      return;
    }
    _commit(_preset.copyWithPages(_preset.pages, activePageId: pageId));
  }

  void renameActivePage(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final page = activePage.copyWith(name: trimmed);
    final pages = _preset.pages
        .map((candidate) => candidate.id == page.id ? page : candidate)
        .toList(growable: false);
    _commit(_preset.copyWithPages(pages));
  }

  String exportJson() => _preset.toJsonString();

  bool importJson(String source) {
    try {
      final imported = DashboardPreset.fromJsonString(source);
      final validation = _validator.validate(imported);
      if (!validation.isValid) {
        _error = FormatException(validation.errors.join('; '));
        notifyListeners();
        return false;
      }
      _commit(imported);
      _error = null;
      return true;
    } on Object catch (error) {
      _error = error;
      notifyListeners();
      return false;
    }
  }

  DashboardPresetValidationResult validateCurrent() {
    return _validator.validate(_preset);
  }

  void addPage() {
    final nextIndex = _preset.pages.length;
    final page = DashboardPage(
      id: 'page-${DateTime.now().microsecondsSinceEpoch}',
      name: 'Page ${nextIndex + 1}',
      order: nextIndex,
    );
    _commit(
      _preset.copyWithPages(<DashboardPage>[
        ..._preset.pages,
        page,
      ], activePageId: page.id),
    );
  }

  void removeActivePage() {
    if (_preset.pages.length <= 1) return;
    final index = _preset.pages.indexOf(activePage);
    final pages = <DashboardPage>[..._preset.pages]..removeAt(index);
    final next = pages[index.clamp(0, pages.length - 1)];
    _commit(_preset.copyWithPages(pages, activePageId: next.id));
  }

  void addItem({
    required String type,
    DashboardRect? rect,
    Map<String, String>? bindings,
    Map<String, dynamic>? settings,
  }) {
    final item = DashboardItem(
      id: '${type.replaceAll('_', '-')}-${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      rect: rect ?? const DashboardRect(x: 2, y: 2, w: 18, h: 10),
      zIndex: activePage.items.length,
      bindings: bindings ?? const <String, String>{'value': 'engine_rpm'},
      settings: settings ?? const <String, dynamic>{'min': 0, 'max': 100},
    );
    _updateActivePage(<DashboardItem>[...activePage.items, item]);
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
        visible: visible ?? item.visible,
        locked: locked ?? item.locked,
      ),
    );
  }

  void reorderItem(String itemId, {required bool forward}) {
    final ordered = <DashboardItem>[...activePage.items]
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    final index = ordered.indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    final target = forward ? index + 1 : index - 1;
    if (target < 0 || target >= ordered.length) return;
    final item = ordered.removeAt(index);
    ordered.insert(target, item);
    final normalized = ordered
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(zIndex: entry.key))
        .toList(growable: false);
    _updateActivePage(normalized);
  }

  void duplicateItem(String itemId) {
    final item = _findItem(itemId);
    if (item == null) return;
    final copy = item.copyWith(
      id: '${item.id}-copy-${DateTime.now().microsecondsSinceEpoch}',
      rect: item.rect.copyWith(x: item.rect.x + 2, y: item.rect.y + 2),
      zIndex: activePage.items.length,
    );
    _updateActivePage(<DashboardItem>[...activePage.items, copy]);
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_preset);
    _preset = _undoStack.removeLast();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_preset);
    _preset = _redoStack.removeLast();
    notifyListeners();
  }

  Future<void> save() async {
    final validation = _validator.validate(_preset);
    if (!validation.isValid) {
      _error = FormatException(validation.errors.join('; '));
      notifyListeners();
      return;
    }
    _isSaving = true;
    notifyListeners();
    try {
      await _repository.save(_preset);
      _error = null;
    } on Object catch (error) {
      _error = error;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> reset() async {
    _undoStack.add(_preset);
    _redoStack.clear();
    _preset = DashboardPreset.demo();
    notifyListeners();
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
    final pages = _preset.pages
        .map((candidate) => candidate.id == page.id ? page : candidate)
        .toList(growable: false);
    _commit(_preset.copyWithPages(pages));
  }

  void _commit(DashboardPreset next) {
    if (next.toJsonString() == _preset.toJsonString()) return;
    _undoStack.add(_preset);
    if (_undoStack.length > 50) _undoStack.removeAt(0);
    _redoStack.clear();
    _preset = next;
    notifyListeners();
    unawaited(_repository.save(_preset));
  }
}
