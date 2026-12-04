import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/features/dashboard/canvas/flutter_grid_transform.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard_editor/canvas/editor_canvas_stage.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/canvas_settings_sheet.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/editor_bottom_dock.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/editor_top_bar.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/item_inspector_panel.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/page_manager_sheet.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/widget_palette_sheet.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Dedicated full-screen visual WYSIWYG dashboard editor.
///
/// Owns an isolated [DashboardEditorController] session cloned from the active
/// project in [DashboardLibraryController]. Exiting discards or commits
/// cleanly without ever leaving global edit flags stuck in the project library.
class DashboardEditorPage extends ConsumerStatefulWidget {
  const DashboardEditorPage({this.editorController, super.key});

  /// Optional controller injection for deterministic widget testing.
  final DashboardEditorController? editorController;

  @override
  ConsumerState<DashboardEditorPage> createState() =>
      _DashboardEditorPageState();
}

class _DashboardEditorPageState extends ConsumerState<DashboardEditorPage> {
  static const double _wideInspectorBreakpoint = 900.0;
  static const double _sideInspectorWidth = 332.0;

  DashboardEditorController? _editor;
  bool _ownsEditor = false;
  PageController? _pageController;
  String? _pageSignature;
  bool _pageSyncPending = false;
  bool _showChrome = true;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    if (widget.editorController != null) {
      _editor = widget.editorController;
      _ownsEditor = false;
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    if (_ownsEditor) {
      _editor?.dispose();
    }
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _ensureEditorInitialized(DashboardPreset sourcePreset) {
    if (_editor != null) return;
    final library = ref.read(dashboardLibraryControllerProvider);
    _editor = DashboardEditorController(
      initialPreset: sourcePreset,
      onPersist: library.commitEditedPreset,
    );
    _ownsEditor = true;
  }

  void _syncPageController(DashboardPreset preset) {
    final index = preset.pages.indexWhere(
      (page) => page.id == preset.activePageId,
    );
    final safeIndex = index < 0 ? 0 : index;
    final signature =
        '${preset.id}/${preset.activePageId}/${preset.pages.map((p) => p.id).join("|")}';
    if (_pageController == null) {
      _pageController = PageController(initialPage: safeIndex, keepPage: false);
      _pageSignature = signature;
      return;
    }
    if (signature == _pageSignature) return;
    _pageSignature = signature;
    if (_pageSyncPending) return;
    _pageSyncPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _editor == null) return;
      final current = _editor!.preset;
      final target = current.pages.indexWhere(
        (p) => p.id == current.activePageId,
      );
      final pager = _pageController!;
      if (pager.hasClients && target >= 0 && pager.page?.round() != target) {
        pager.jumpToPage(target);
      }
      _pageSyncPending = false;
    });
  }

  Future<void> _handleAddWidget({Offset? atCanvasPosition}) async {
    final editor = _editor;
    if (editor == null) return;
    DashboardRect? anchorCell;
    final initialMetrics = editor.lastMetrics;
    if (atCanvasPosition != null && initialMetrics != null) {
      anchorCell = FlutterGridTransform(editor.preset.grid).rectCenteredAtPixel(
        atCanvasPosition,
        width: 1,
        height: 1,
        metrics: initialMetrics,
      );
    }
    final selection = await showWidgetPaletteSheet(context);
    if (!mounted || selection == null) return;
    final metrics = editor.lastMetrics;
    DashboardRect? targetRect;
    var exactPlacement = false;
    if (anchorCell != null && metrics != null) {
      final spec = DashboardWidgetSpecs.of(selection.type);
      final defaultRect = DashboardWidgetCatalog.defaultRect(
        selection.type,
        templateId: selection.templateId,
      );
      final raw = DashboardRect(
        x: (anchorCell.x - defaultRect.w / 2).round(),
        y: (anchorCell.y - defaultRect.h / 2).round(),
        w: defaultRect.w,
        h: defaultRect.h,
      );
      targetRect = FlutterGridTransform(editor.preset.grid).clampRect(
        raw,
        metrics,
        minWidth: spec.minWidth,
        minHeight: spec.minHeight,
        keepFullyVisible: true,
      );
      exactPlacement = true;
    }
    editor.dispatch(
      AddItemCommand(
        type: selection.type,
        templateId: selection.templateId,
        rect: targetRect,
        exactPlacement: exactPlacement,
        metrics: metrics,
      ),
    );
    setState(() => _showChrome = true);
  }

  Future<void> _handleSave() async {
    final editor = _editor;
    if (editor == null) return;
    final saved = await editor.save();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(saved ? l10n.dashboardSaved : l10n.saveFailed)),
    );
  }

  Future<void> _confirmRestore() async {
    final editor = _editor;
    if (editor == null || !editor.hasUnsavedChanges) return;
    final l10n = AppLocalizations.of(context);
    final accepted =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.confirmRestoreTitle),
            content: Text(l10n.confirmRestoreBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton.tonal(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.restoreChanges),
              ),
            ],
          ),
        ) ??
        false;
    if (!mounted || !accepted) return;
    editor.restoreToSaved();
  }

  Future<void> _handleOpenInspector({required bool isWide}) async {
    final editor = _editor;
    if (editor == null) return;
    if (isWide) {
      editor.setInspectorPinnedOpen(true);
      return;
    }
    final selected = editor.selectedItem;
    if (selected == null) return;
    await showItemInspectorSheet(
      context: context,
      editor: editor,
      item: selected,
    );
  }

  Future<void> _handleExit() async {
    if (_exiting) return;
    _exiting = true;
    try {
      await _performExit();
    } finally {
      _exiting = false;
    }
  }

  Future<void> _performExit() async {
    final editor = _editor;
    var saveChanges = false;
    if (editor != null && editor.hasUnsavedChanges) {
      final choice = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          final l10n = AppLocalizations.of(dialogContext);
          return AlertDialog(
            title: Text(l10n.unsavedChanges),
            content: Text(l10n.unsavedChangesDescription),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('cancel'),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('discard'),
                child: Text(l10n.discardChanges),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop('save'),
                child: Text(l10n.saveAndExit),
              ),
            ],
          );
        },
      );
      if (!mounted || choice == null || choice == 'cancel') return;
      saveChanges = choice == 'save';
    }

    if (editor != null) {
      final finished = await editor.finish(saveChanges: saveChanges);
      if (!mounted || !finished) return;
    }

    if (mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/dashboard');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesControllerProvider);
    final library = ref.watch(dashboardLibraryControllerProvider);
    final activePage =
        _editor?.activePage ??
        (library.isLoaded ? library.activePreset.activePage : null);
    final hasTripSummary =
        activePage?.items.any((item) => item.type == 'trip_summary') ?? false;
    ref.watch(
      recordingControllerProvider.select(
        (r) => (r.isRecording, hasTripSummary ? r.liveSampleCount : 0),
      ),
    );
    final recording = ref.read(recordingControllerProvider);
    // Read (do not watch) telemetry so the editor canvas/toolbars do not
    // rebuild on every telemetry tick.
    final telemetry = ref.read(telemetryControllerProvider);
    final l10n = AppLocalizations.of(context);

    if (preferences.drivingModeLocked) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(l10n.drivingModeBlockedEdit, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/dashboard/runtime');
                    }
                  },
                  child: Text(l10n.exitDashboard),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_editor == null && !library.isLoaded) {
      return Scaffold(
        body: Center(
          child: library.isLoading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.dashboardLoadFailed,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: library.load,
                        child: Text(l10n.retryDashboardStorage),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }

    _ensureEditorInitialized(library.activePreset);
    final editor = _editor!;

    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final preset = editor.preset;
        final pages = editor.pages;
        _syncPageController(preset);
        final pageIndex =
            pages.indexWhere((page) => page.id == preset.activePageId) + 1;

        return PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_handleExit());
          },
          child: Scaffold(
            backgroundColor: DashboardWidgetCatalog.parseHexColor(
              preset.theme.background,
              Theme.of(context).colorScheme.surface,
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= _wideInspectorBreakpoint &&
                    (constraints.maxWidth - _sideInspectorWidth - 1) >
                        constraints.maxHeight;
                final showSideInspector = isWide && editor.inspectorPinnedOpen;

                final canvasArea = Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    PageView.builder(
                      controller: _pageController,
                      physics:
                          editor.interaction.isActive ||
                              (editor.zoom - 1.0).abs() > 0.01
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      itemCount: pages.length,
                      onPageChanged: (index) {
                        if (_pageSyncPending) return;
                        editor.dispatch(SelectPageCommand(pages[index].id));
                      },
                      itemBuilder: (context, index) => EditorCanvasStage(
                        key: ValueKey<String>(pages[index].id),
                        page: pages[index],
                        editor: editor,
                        telemetry: telemetry,
                        recording: recording.snapshot,
                        onOpenInspector: () =>
                            unawaited(_handleOpenInspector(isWide: isWide)),
                        onBackgroundTap: () {
                          if (editor.selectedItemId != null) {
                            editor.selectItem(null);
                          } else {
                            setState(() => _showChrome = !_showChrome);
                          }
                        },
                        onBackgroundLongPressAt: (offset) =>
                            unawaited(_handleAddWidget(atCanvasPosition: offset)),
                      ),
                    ),
                    if (_showChrome)
                      Align(
                        alignment: Alignment.topCenter,
                        child: EditorTopBar(
                          preset: preset,
                          pageIndex: pageIndex < 1 ? 1 : pageIndex,
                          pageCount: pages.length,
                          canUndo: editor.canUndo,
                          canRedo: editor.canRedo,
                          hasUnsavedChanges: editor.hasUnsavedChanges,
                          isSaving: editor.isSaving,
                          showInspectorToggle: isWide,
                          inspectorOpen: editor.inspectorPinnedOpen,
                          onOpenPageManager: () => unawaited(
                            showEditorPageManagerSheet(context, editor),
                          ),
                          onUndo: editor.undo,
                          onRedo: editor.redo,
                          onToggleInspector: () =>
                              editor.setInspectorPinnedOpen(
                                !editor.inspectorPinnedOpen,
                              ),
                          onSave: () => unawaited(_handleSave()),
                          onExit: () => unawaited(_handleExit()),
                        ),
                      ),
                    if (_showChrome)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: EditorBottomDock(
                          showGrid: editor.showGrid,
                          snapToGrid: editor.snapToGrid,
                          zoom: editor.zoom,
                          previewScenario: editor.previewScenario,
                          hasUnsavedChanges: editor.hasUnsavedChanges,
                          onAddWidget: () => unawaited(_handleAddWidget()),
                          onToggleGrid: () =>
                              editor.setShowGrid(!editor.showGrid),
                          onToggleSnap: () =>
                              editor.setSnapToGrid(!editor.snapToGrid),
                          onSelectPreviewScenario: editor.setPreviewScenario,
                          onOpenCanvasSettings: () => unawaited(
                            showCanvasSettingsSheet(context, editor),
                          ),
                          onZoomOut: editor.zoomOut,
                          onZoomReset: editor.resetZoom,
                          onZoomIn: editor.zoomIn,
                          onRestore: () => unawaited(_confirmRestore()),
                        ),
                      ),
                  ],
                );

                if (!showSideInspector) return canvasArea;

                return Row(
                  children: <Widget>[
                    Expanded(child: canvasArea),
                    const VerticalDivider(width: 1),
                    SizedBox(
                      width: _sideInspectorWidth,
                      child: Material(
                        color: Theme.of(context).colorScheme.surface,
                        child: SafeArea(
                          left: false,
                          child: ItemInspectorPanel(
                            editor: editor,
                            item: editor.selectedItem,
                            onClose: () => editor.setInspectorPinnedOpen(false),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
