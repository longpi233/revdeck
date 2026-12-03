import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/domain/dashboard/grid_layout_math.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

@immutable
class DashboardReduceResult {
  const DashboardReduceResult({
    required this.preset,
    required this.changed,
    this.selectedItemId,
    this.clearSelection = false,
    this.validationErrors = const <String>[],
  });

  final DashboardPreset preset;
  final bool changed;
  final String? selectedItemId;
  final bool clearSelection;
  final List<String> validationErrors;

  bool get isValid => validationErrors.isEmpty;
}

/// Pure, deterministic command reducer for dashboard layout mutations.
class DashboardEditorReducer {
  const DashboardEditorReducer({
    this.validator = const DashboardPresetValidator(),
    String Function(String prefix)? idGenerator,
  }) : _idGenerator = idGenerator;

  final DashboardPresetValidator validator;
  final String Function(String prefix)? _idGenerator;

  String _nextId(String prefix) {
    final generator = _idGenerator;
    if (generator != null) return generator(prefix);
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}';
  }

  DashboardReduceResult apply(
    DashboardPreset current,
    DashboardCommand command,
  ) {
    return switch (command) {
      AddItemCommand() => _addItem(current, command),
      RemoveItemCommand() => _removeItem(current, command),
      MoveItemCommand() => _moveOrResizeItem(
        current,
        itemId: command.itemId,
        rect: command.rect,
      ),
      ResizeItemCommand() => _moveOrResizeItem(
        current,
        itemId: command.itemId,
        rect: command.rect,
      ),
      NudgeItemCommand() => _nudgeItem(current, command),
      CenterItemCommand() => _centerItem(current, command),
      DuplicateItemCommand() => _duplicateItem(current, command),
      ReplaceItemCommand() => _replaceItem(current, command),
      UpdateItemCommand() => _updateItem(current, command),
      ToggleItemLockCommand() => _toggleLock(current, command),
      ReorderItemLayerCommand() => _reorderLayer(current, command),
      SelectPageCommand() => _selectPage(current, command),
      AddPageCommand() => _addPage(current, command),
      RenamePageCommand() => _renamePage(current, command),
      DuplicatePageCommand() => _duplicatePage(current, command),
      RemovePageCommand() => _removePage(current, command),
      ReorderPagesCommand() => _reorderPages(current, command),
      UpdateGridPolicyCommand() => _validateAndReturn(
        current,
        current.copyWith(grid: command.policy, source: 'user'),
      ),
      UpdateDashboardThemeCommand() => _validateAndReturn(
        current,
        current.copyWith(theme: command.theme, source: 'user'),
      ),
    };
  }

  DashboardReduceResult _addItem(
    DashboardPreset current,
    AddItemCommand command,
  ) {
    final page = current.activePage;
    final id = command.itemId ?? _nextId(command.type.replaceAll('_', '-'));
    final defaultRect =
        command.rect ??
        DashboardWidgetSpecs.defaultRect(
          command.type,
          templateId: command.templateId,
        );
    final resolver = GridPolicyResolver(current.grid);
    final spec = DashboardWidgetSpecs.of(command.type);
    final DashboardRect placedRect;
    if (command.rect != null) {
      placedRect = command.exactPlacement && command.metrics != null
          ? resolver.clampRect(
              defaultRect,
              command.metrics!,
              minWidth: spec.minWidth,
              minHeight: spec.minHeight,
              keepFullyVisible: true,
            )
          : defaultRect;
    } else {
      final preferred = command.metrics != null
          ? GridLayoutMath.centerRect(
              rect: defaultRect,
              resolver: resolver,
              metrics: command.metrics!,
              horizontal: true,
              vertical: true,
            )
          : defaultRect;
      placedRect = GridLayoutMath.findSmartPlacement(
        preferredRect: preferred,
        existingItems: page.items,
        metrics: command.metrics,
        resolver: command.metrics != null ? resolver : null,
      );
    }
    final maxZ = page.items.fold<int>(
      -1,
      (best, item) => math.max(best, item.zIndex),
    );
    final bindings =
        command.bindings ?? DashboardWidgetSpecs.defaultBindings(command.type);
    final primarySignal = bindings['value'];
    final settings =
        command.settings ??
        DashboardWidgetSpecs.defaultSettings(
          command.type,
          primarySignalId: primarySignal,
          templateId: command.templateId,
        );
    final style =
        command.style ??
        DashboardWidgetSpecs.defaultStyle(
          command.type,
          primarySignalId: primarySignal,
        );
    final newItem = DashboardItem(
      id: id,
      type: command.type,
      rect: placedRect,
      zIndex: maxZ + 1,
      bindings: bindings,
      settings: settings,
      style: style,
    );
    return _replaceActivePageItems(current, <DashboardItem>[
      ...page.items,
      newItem,
    ], selectedItemId: id);
  }

  DashboardReduceResult _removeItem(
    DashboardPreset current,
    RemoveItemCommand command,
  ) {
    final page = current.activePage;
    final remaining = page.items
        .where((item) => item.id != command.itemId)
        .toList(growable: false);
    if (remaining.length == page.items.length) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceActivePageItems(current, remaining, clearSelection: true);
  }

  DashboardReduceResult _moveOrResizeItem(
    DashboardPreset current, {
    required String itemId,
    required DashboardRect rect,
  }) {
    final item = _findItem(current.activePage, itemId);
    if (item == null || item.locked || item.rect == rect) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(current, item.copyWith(rect: rect));
  }

  DashboardReduceResult _nudgeItem(
    DashboardPreset current,
    NudgeItemCommand command,
  ) {
    final item = _findItem(current.activePage, command.itemId);
    if (item == null || item.locked) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final nextRect = command.metrics != null
        ? GridLayoutMath.moveRect(
            startRect: item.rect,
            deltaCols: command.dx,
            deltaRows: command.dy,
            resolver: GridPolicyResolver(current.grid),
            metrics: command.metrics!,
          )
        : item.rect.copyWith(
            x: math.max(0, item.rect.x + command.dx),
            y: math.max(0, item.rect.y + command.dy),
          );
    if (nextRect == item.rect) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(current, item.copyWith(rect: nextRect));
  }

  DashboardReduceResult _centerItem(
    DashboardPreset current,
    CenterItemCommand command,
  ) {
    final item = _findItem(current.activePage, command.itemId);
    if (item == null || item.locked) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final centered = GridLayoutMath.centerRect(
      rect: item.rect,
      resolver: GridPolicyResolver(current.grid),
      metrics: command.metrics,
      horizontal: command.horizontal,
      vertical: command.vertical,
    );
    if (centered == item.rect) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(current, item.copyWith(rect: centered));
  }

  DashboardReduceResult _duplicateItem(
    DashboardPreset current,
    DuplicateItemCommand command,
  ) {
    final page = current.activePage;
    final item = _findItem(page, command.itemId);
    if (item == null) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final id = command.newItemId ?? _nextId('${item.id}-copy');
    DashboardItem cloneChild(DashboardItem child) => child.copyWith(
      id: '$id/${child.id}',
      children: child.children.map(cloneChild).toList(growable: false),
    );
    final rawRect = item.rect.copyWith(x: item.rect.x + 2, y: item.rect.y + 2);
    final placedRect = command.metrics != null
        ? GridPolicyResolver(
            current.grid,
          ).clampRect(rawRect, command.metrics!, keepFullyVisible: true)
        : rawRect;
    final maxZ = page.items.fold<int>(
      -1,
      (best, candidate) => math.max(best, candidate.zIndex),
    );
    final copy = item.copyWith(
      id: id,
      rect: placedRect,
      zIndex: maxZ + 1,
      locked: false,
      visible: true,
      children: item.children.map(cloneChild).toList(growable: false),
    );
    return _replaceActivePageItems(current, <DashboardItem>[
      ...page.items,
      copy,
    ], selectedItemId: id);
  }

  DashboardReduceResult _replaceItem(
    DashboardPreset current,
    ReplaceItemCommand command,
  ) {
    if (_findItem(current.activePage, command.item.id) == null) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(current, command.item);
  }

  DashboardReduceResult _updateItem(
    DashboardPreset current,
    UpdateItemCommand command,
  ) {
    final item = _findItem(current.activePage, command.itemId);
    if (item == null) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(
      current,
      item.copyWith(
        type: command.type ?? item.type,
        rect: command.rect ?? item.rect,
        bindings: command.bindings ?? item.bindings,
        settings: command.settings ?? item.settings,
        style: command.style ?? item.style,
        locked: command.locked ?? item.locked,
      ),
    );
  }

  DashboardReduceResult _toggleLock(
    DashboardPreset current,
    ToggleItemLockCommand command,
  ) {
    final item = _findItem(current.activePage, command.itemId);
    if (item == null) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return _replaceSingleItem(current, item.copyWith(locked: !item.locked));
  }

  DashboardReduceResult _reorderLayer(
    DashboardPreset current,
    ReorderItemLayerCommand command,
  ) {
    final ordered = <DashboardItem>[...current.activePage.items]
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    final index = ordered.indexWhere((item) => item.id == command.itemId);
    if (index < 0) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final targetIndex = switch (command.direction) {
      LayerMoveDirection.toFront => ordered.length - 1,
      LayerMoveDirection.forward => math.min(ordered.length - 1, index + 1),
      LayerMoveDirection.backward => math.max(0, index - 1),
      LayerMoveDirection.toBack => 0,
    };
    if (targetIndex == index) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final moved = ordered.removeAt(index);
    ordered.insert(targetIndex, moved);
    final normalized = ordered
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(zIndex: entry.key))
        .toList(growable: false);
    return _replaceActivePageItems(current, normalized);
  }

  DashboardReduceResult _selectPage(
    DashboardPreset current,
    SelectPageCommand command,
  ) {
    if (!current.pages.any((page) => page.id == command.pageId) ||
        command.pageId == current.activePageId) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    return DashboardReduceResult(
      preset: current.copyWithPages(
        current.pages,
        activePageId: command.pageId,
      ),
      changed: true,
      clearSelection: true,
    );
  }

  DashboardReduceResult _addPage(
    DashboardPreset current,
    AddPageCommand command,
  ) {
    final nextIndex = current.pages.length;
    final id = command.pageId ?? _nextId('page');
    final page = DashboardPage(
      id: id,
      name: command.name?.trim().isNotEmpty == true
          ? command.name!.trim()
          : 'Page ${nextIndex + 1}',
      order: nextIndex,
    );
    return _validateAndReturn(
      current,
      current
          .copyWithPages(<DashboardPage>[
            ...current.pages,
            page,
          ], activePageId: id)
          .copyWith(source: 'user'),
      clearSelection: true,
    );
  }

  DashboardReduceResult _renamePage(
    DashboardPreset current,
    RenamePageCommand command,
  ) {
    final trimmed = command.name.trim();
    if (trimmed.isEmpty) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final pages = current.pages
        .map(
          (page) =>
              page.id == command.pageId ? page.copyWith(name: trimmed) : page,
        )
        .toList(growable: false);
    return _validateAndReturn(
      current,
      current.copyWithPages(pages).copyWith(source: 'user'),
    );
  }

  DashboardReduceResult _duplicatePage(
    DashboardPreset current,
    DuplicatePageCommand command,
  ) {
    final source = current.pages.cast<DashboardPage?>().firstWhere(
      (page) => page?.id == command.pageId,
      orElse: () => null,
    );
    if (source == null) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final newPageId = command.newPageId ?? _nextId('page');
    DashboardItem cloneItem(DashboardItem item, int idx) {
      final clonedId = '${item.id}-$newPageId-$idx';
      return item.copyWith(
        id: clonedId,
        children: item.children
            .asMap()
            .entries
            .map((entry) => cloneItem(entry.value, entry.key))
            .toList(growable: false),
      );
    }

    final clonedPage = DashboardPage(
      id: newPageId,
      name: command.newName?.trim().isNotEmpty == true
          ? command.newName!.trim()
          : '${source.name} (Copy)',
      order: current.pages.length,
      items: source.items
          .asMap()
          .entries
          .map((entry) => cloneItem(entry.value, entry.key))
          .toList(growable: false),
    );
    return _validateAndReturn(
      current,
      current
          .copyWithPages(<DashboardPage>[
            ...current.pages,
            clonedPage,
          ], activePageId: newPageId)
          .copyWith(source: 'user'),
      clearSelection: true,
    );
  }

  DashboardReduceResult _removePage(
    DashboardPreset current,
    RemovePageCommand command,
  ) {
    if (current.pages.length <= 1) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final index = current.pages.indexWhere((page) => page.id == command.pageId);
    if (index < 0) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final remaining = <DashboardPage>[...current.pages]..removeAt(index);
    final normalized = remaining
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(order: entry.key))
        .toList(growable: false);
    final activeId = command.pageId == current.activePageId
        ? normalized[index.clamp(0, normalized.length - 1)].id
        : current.activePageId;
    return _validateAndReturn(
      current,
      current
          .copyWithPages(normalized, activePageId: activeId)
          .copyWith(source: 'user'),
      clearSelection: true,
    );
  }

  DashboardReduceResult _reorderPages(
    DashboardPreset current,
    ReorderPagesCommand command,
  ) {
    final pages = <DashboardPage>[...current.pages];
    if (command.oldIndex < 0 ||
        command.oldIndex >= pages.length ||
        command.newIndex < 0 ||
        command.newIndex > pages.length) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    var insertAt = command.newIndex;
    if (insertAt > command.oldIndex) insertAt -= 1;
    if (insertAt == command.oldIndex) {
      return DashboardReduceResult(preset: current, changed: false);
    }
    final moved = pages.removeAt(command.oldIndex);
    pages.insert(insertAt.clamp(0, pages.length), moved);
    final normalized = pages
        .asMap()
        .entries
        .map((entry) => entry.value.copyWith(order: entry.key))
        .toList(growable: false);
    return _validateAndReturn(
      current,
      current.copyWithPages(normalized).copyWith(source: 'user'),
    );
  }

  DashboardItem? _findItem(DashboardPage page, String itemId) {
    for (final item in page.items) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  DashboardReduceResult _replaceSingleItem(
    DashboardPreset current,
    DashboardItem updated,
  ) {
    final items = current.activePage.items
        .map((item) => item.id == updated.id ? updated : item)
        .toList(growable: false);
    return _replaceActivePageItems(current, items);
  }

  DashboardReduceResult _replaceActivePageItems(
    DashboardPreset current,
    List<DashboardItem> items, {
    String? selectedItemId,
    bool clearSelection = false,
  }) {
    final page = current.activePage.copyWith(items: items);
    final pages = current.pages
        .map((candidate) => candidate.id == page.id ? page : candidate)
        .toList(growable: false);
    return _validateAndReturn(
      current,
      current.copyWithPages(pages).copyWith(source: 'user'),
      selectedItemId: selectedItemId,
      clearSelection: clearSelection,
    );
  }

  DashboardReduceResult _validateAndReturn(
    DashboardPreset previous,
    DashboardPreset candidate, {
    String? selectedItemId,
    bool clearSelection = false,
  }) {
    final validation = validator.validate(candidate);
    if (!validation.isValid) {
      return DashboardReduceResult(
        preset: previous,
        changed: false,
        validationErrors: validation.errors,
      );
    }
    if (candidate.toJsonString() == previous.toJsonString()) {
      return DashboardReduceResult(preset: previous, changed: false);
    }
    return DashboardReduceResult(
      preset: candidate,
      changed: true,
      selectedItemId: selectedItemId,
      clearSelection: clearSelection,
    );
  }
}
