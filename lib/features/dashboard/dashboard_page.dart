import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page_canvas.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_presets_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_sheets.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => const DashboardPresetsPage();
}

class DashboardRuntimeScreen extends ConsumerStatefulWidget {
  const DashboardRuntimeScreen({
    this.initialEditMode = false,
    this.popWhenEditingEnds = false,
    super.key,
  });

  final bool initialEditMode;
  final bool popWhenEditingEnds;

  @override
  ConsumerState<DashboardRuntimeScreen> createState() =>
      _DashboardRuntimeScreenState();
}

class _DashboardRuntimeScreenState
    extends ConsumerState<DashboardRuntimeScreen> {
  PageController? _pageController;
  bool _editing = false;
  bool _showControls = false;
  bool _showHud = false;
  String? _selectedItemId;
  Timer? _hudTimer;

  @override
  void initState() {
    super.initState();
    _editing = widget.initialEditMode;
    _showControls = widget.initialEditMode;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    if (_editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(dashboardPresetControllerProvider).beginEditing();
        }
      });
    }
  }

  @override
  void dispose() {
    _hudTimer?.cancel();
    _pageController?.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _showTransientHud() {
    setState(() => _showHud = true);
    _hudTimer?.cancel();
    _hudTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showHud = false);
    });
  }

  void _enterEditing() {
    ref.read(dashboardPresetControllerProvider).beginEditing();
    setState(() {
      _editing = true;
      _showControls = true;
      _selectedItemId = null;
      _showHud = false;
    });
  }

  Future<void> _exitEditing() async {
    final controller = ref.read(dashboardPresetControllerProvider);
    var saveChanges = false;
    if (controller.hasUnsavedChanges) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return AlertDialog(
            title: Text(l10n.unsavedChanges),
            content: Text(l10n.unsavedChangesDescription),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop('cancel'),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop('discard'),
                child: Text(l10n.discardChanges),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop('save'),
                child: Text(l10n.saveAndExit),
              ),
            ],
          );
        },
      );
      if (!mounted || choice == null || choice == 'cancel') return;
      saveChanges = choice == 'save';
    }
    final finished = await controller.finishEditing(saveChanges: saveChanges);
    if (!mounted || !finished) return;
    if (widget.popWhenEditingEnds) {
      context.pop();
      return;
    }
    setState(() {
      _editing = false;
      _showControls = false;
      _selectedItemId = null;
    });
  }

  Future<void> _saveEditing() async {
    final success = await ref
        .read(dashboardPresetControllerProvider)
        .saveEditing();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success ? l10n.dashboardSaved : l10n.saveFailed)),
    );
  }

  void _restoreEditing() {
    ref.read(dashboardPresetControllerProvider).restoreEditingSnapshot();
    setState(() => _selectedItemId = null);
  }

  Future<void> _addWidget() async {
    final creation = await showDashboardWidgetPicker(context);
    if (!mounted || creation == null) return;
    final id = ref
        .read(dashboardPresetControllerProvider)
        .addItem(
          type: creation.type,
          rect: creation.rect,
          bindings: creation.bindings,
          settings: creation.settings,
        );
    setState(() {
      _selectedItemId = id;
      _showControls = true;
    });
  }

  DashboardItem? _findItem(String itemId) {
    final controller = ref.read(dashboardPresetControllerProvider);
    for (final item in controller.activePage.items) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  Future<void> _editItem(String itemId) async {
    if (!_editing) {
      await _openRuntimeMenu();
      return;
    }
    final item = _findItem(itemId);
    if (item == null) return;
    final result = await showDashboardItemEditor(context, item);
    if (!mounted || result == null) return;
    final controller = ref.read(dashboardPresetControllerProvider);
    switch (result.action) {
      case DashboardItemEditAction.save:
        if (result.item != null) controller.replaceItem(result.item!);
      case DashboardItemEditAction.delete:
        controller.removeItem(itemId);
        setState(() => _selectedItemId = null);
      case DashboardItemEditAction.duplicate:
        final copyId = controller.duplicateItem(itemId);
        setState(() => _selectedItemId = copyId);
      case DashboardItemEditAction.bringToFront:
        controller.reorderItem(itemId, forward: true);
      case DashboardItemEditAction.sendToBack:
        controller.reorderItem(itemId, forward: false);
    }
  }

  Future<void> _openRuntimeMenu() async {
    if (_editing) return;
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.editDashboard),
              onTap: () {
                Navigator.of(context).pop();
                _enterEditing();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: Text(l10n.dashboardProjects),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/dashboard');
              },
            ),
            ListTile(
              leading: const Icon(Icons.close_fullscreen),
              title: Text(l10n.exitDashboard),
              onTap: () {
                Navigator.of(context).pop();
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/dashboard');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _syncPageController(DashboardPreset preset) {
    if (_pageController != null) return;
    final index = preset.pages.indexWhere(
      (page) => page.id == preset.activePageId,
    );
    _pageController = PageController(initialPage: index < 0 ? 0 : index);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(dashboardPresetControllerProvider);
    final telemetry = ref.watch(telemetryControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final l10n = AppLocalizations.of(context);
    final preset = controller.preset;
    final pages = preset.pages;
    _syncPageController(preset);

    return ColoredBox(
      color: _backgroundColor(preset.theme.background, context),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (controller.isLoading && pages.isEmpty)
            const Center(child: CircularProgressIndicator())
          else
            PageView.builder(
              controller: _pageController,
              itemCount: pages.length,
              onPageChanged: (index) {
                controller.setActivePage(pages[index].id);
                setState(() => _selectedItemId = null);
              },
              itemBuilder: (context, index) => DashboardPageCanvas(
                key: ValueKey<String>(pages[index].id),
                page: pages[index],
                policy: preset.grid,
                telemetry: telemetry,
                l10n: l10n,
                editing: _editing,
                showGrid: _editing,
                selectedItemId: _selectedItemId,
                onItemSelected: (id) {
                  setState(() {
                    _selectedItemId = id;
                    _showControls = true;
                  });
                },
                onItemLongPress: _editItem,
                onBackgroundTap: () {
                  if (_editing) {
                    setState(() {
                      _selectedItemId = null;
                      _showControls = !_showControls;
                    });
                  } else {
                    _showTransientHud();
                  }
                },
                onBackgroundLongPress: _openRuntimeMenu,
                onItemMoved: controller.moveItem,
                onItemResized: controller.resizeItem,
              ),
            ),
          if (_editing)
            _EditingHeader(
              preset: preset,
              pageIndex:
                  pages.indexWhere((page) => page.id == preset.activePageId) +
                  1,
              pageCount: pages.length,
              onExit: _exitEditing,
            )
          else if (_showHud)
            _RuntimeHud(
              preset: preset,
              connectionReady: connection.isReady,
              onMenu: _openRuntimeMenu,
            ),
          if (_editing && _showControls)
            _EditingToolbar(
              canUndo: controller.canUndo,
              canRedo: controller.canRedo,
              saving: controller.isSaving,
              onUndo: controller.undo,
              onRedo: controller.redo,
              onAdd: _addWidget,
              onSave: _saveEditing,
              onRestore: _restoreEditing,
              onExit: _exitEditing,
            ),
        ],
      ),
    );
  }
}

class _EditingHeader extends StatelessWidget {
  const _EditingHeader({
    required this.preset,
    required this.pageIndex,
    required this.pageCount,
    required this.onExit,
  });

  final DashboardPreset preset;
  final int pageIndex;
  final int pageCount;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Material(
            color: theme.colorScheme.surfaceContainerHigh.withAlpha(235),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.edit_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text('${preset.name} · ${preset.activePage.name}'),
                  const SizedBox(width: 8),
                  Text('1/$pageCount', style: theme.textTheme.labelSmall),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: AppLocalizations.of(context).exitEditing,
                    visualDensity: VisualDensity.compact,
                    onPressed: onExit,
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuntimeHud extends StatelessWidget {
  const _RuntimeHud({
    required this.preset,
    required this.connectionReady,
    required this.onMenu,
  });

  final DashboardPreset preset;
  final bool connectionReady;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: theme.colorScheme.surfaceContainerHigh.withAlpha(230),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    connectionReady ? Icons.link : Icons.developer_mode,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text('${preset.name} · ${preset.activePage.name}'),
                  IconButton(
                    onPressed: onMenu,
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditingToolbar extends StatelessWidget {
  const _EditingToolbar({
    required this.canUndo,
    required this.canRedo,
    required this.saving,
    required this.onUndo,
    required this.onRedo,
    required this.onAdd,
    required this.onSave,
    required this.onRestore,
    required this.onExit,
  });

  final bool canUndo;
  final bool canRedo;
  final bool saving;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onAdd;
  final VoidCallback onSave;
  final VoidCallback onRestore;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            elevation: 8,
            color: theme.colorScheme.surfaceContainerHigh.withAlpha(245),
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: l10n.undo,
                    onPressed: canUndo ? onUndo : null,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: l10n.redo,
                    onPressed: canRedo ? onRedo : null,
                    icon: const Icon(Icons.redo),
                  ),
                  IconButton(
                    tooltip: l10n.addWidget,
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_box_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.restoreChanges,
                    onPressed: onRestore,
                    icon: const Icon(Icons.restore),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: saving ? null : onSave,
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(l10n.saveDashboard),
                  ),
                  IconButton(
                    tooltip: l10n.exitEditing,
                    onPressed: onExit,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _backgroundColor(String value, BuildContext context) {
  final normalized = value.replaceFirst('#', '');
  final hex = normalized.length == 6 ? 'FF$normalized' : normalized;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? Theme.of(context).colorScheme.surface : Color(parsed);
}
