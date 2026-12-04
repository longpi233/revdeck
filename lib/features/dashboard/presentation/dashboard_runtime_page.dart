import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/canvas/dashboard_page_canvas.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widgets/status_widgets.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Pure, distraction-free full-screen driving runtime.
///
/// Contains zero editor tooling, grid painters, or drag/resize state.
/// Telemetry updates flow directly into per-item [ScopedTelemetryWidget]s
/// instead of rebuilding this screen.
class DashboardRuntimeScreen extends ConsumerStatefulWidget {
  const DashboardRuntimeScreen({super.key});

  @override
  ConsumerState<DashboardRuntimeScreen> createState() =>
      _DashboardRuntimeScreenState();
}

class _DashboardRuntimeScreenState
    extends ConsumerState<DashboardRuntimeScreen> {
  PageController? _pageController;
  String? _pageSignature;
  bool _pageSyncPending = false;
  bool _showHud = false;
  Timer? _hudTimer;
  DateTime? _lastBackPressedAt;

  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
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

  Future<void> _openEditor() async {
    final prefs = ref.read(appPreferencesControllerProvider);
    final l10n = AppLocalizations.of(context);
    if (prefs.drivingModeLocked) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.drivingModeBlockedEdit)));
      return;
    }
    await context.push('/dashboard/editor');
    if (mounted) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
    }
  }

  Future<void> _openRuntimeMenu() async {
    final l10n = AppLocalizations.of(context);
    final prefs = ref.read(appPreferencesControllerProvider);
    final recording = ref.read(recordingControllerProvider);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: Icon(
                  prefs.drivingModeLocked
                      ? Icons.lock_outline
                      : Icons.edit_outlined,
                ),
                title: Text(l10n.editDashboard),
                subtitle: prefs.drivingModeLocked
                    ? Text(l10n.drivingModeBlockedEdit)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(_openEditor());
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.directions_car_outlined),
                title: Text(l10n.drivingMode),
                subtitle: Text(l10n.drivingModeDescription),
                value: prefs.drivingModeLocked,
                onChanged: (value) {
                  prefs.setDrivingModeLocked(value);
                  Navigator.of(sheetContext).pop();
                },
              ),
              ListTile(
                leading: Icon(
                  recording.isRecording
                      ? Icons.stop_circle_outlined
                      : Icons.fiber_manual_record_outlined,
                  color: recording.isRecording
                      ? Theme.of(sheetContext).colorScheme.error
                      : null,
                ),
                title: Text(
                  recording.isRecording
                      ? l10n.stopRecording
                      : l10n.startRecording,
                ),
                onTap: recording.isBusy
                    ? null
                    : () async {
                        Navigator.of(sheetContext).pop();
                        final saved = await (recording.isRecording
                            ? recording.stopRecording()
                            : recording.startRecording());
                        if (!saved && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(
                                  context,
                                ).recordingOperationFailed,
                              ),
                            ),
                          );
                        }
                      },
              ),
              ListTile(
                leading: const Icon(Icons.close_fullscreen),
                title: Text(l10n.exitDashboard),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _exitRuntime();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _exitRuntime() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/dashboard');
    }
  }

  void _handleSystemBack() {
    final now = DateTime.now();
    final last = _lastBackPressedAt;
    if (last != null && now.difference(last) <= const Duration(seconds: 2)) {
      _lastBackPressedAt = null;
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      _exitRuntime();
      return;
    }
    _lastBackPressedAt = now;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.pressBackAgainToExit),
          duration: const Duration(seconds: 2),
        ),
      );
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
      if (!mounted) return;
      final current = ref.read(dashboardLibraryControllerProvider).activePreset;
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

  Widget _wrapBackGuard(Widget child) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _handleSystemBack();
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(dashboardLibraryControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final hasTripSummary =
        library.isLoaded &&
        library.activePreset.activePage.items.any(
          (item) => item.type == 'trip_summary',
        );
    ref.watch(
      recordingControllerProvider.select(
        (r) => (r.isRecording, hasTripSummary ? r.liveSampleCount : 0, r.isBusy),
      ),
    );
    final recording = ref.read(recordingControllerProvider);
    final prefs = ref.watch(appPreferencesControllerProvider);
    // Read (do not watch) telemetry so the screen never rebuilds on every tick.
    final telemetry = ref.read(telemetryControllerProvider);
    final l10n = AppLocalizations.of(context);

    if (!library.isLoaded) {
      return _wrapBackGuard(
        Scaffold(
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
        ),
      );
    }

    final preset = library.activePreset;
    final pages = preset.pages;
    _syncPageController(preset);
    final pageIndex =
        pages.indexWhere((page) => page.id == preset.activePageId) + 1;

    return _wrapBackGuard(
      Scaffold(
        backgroundColor: DashboardWidgetCatalog.parseHexColor(
          preset.theme.background,
          Theme.of(context).colorScheme.surface,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            PageView.builder(
              controller: _pageController,
              itemCount: pages.length,
              onPageChanged: (index) {
                if (_pageSyncPending) return;
                library.setActivePage(pages[index].id);
              },
              itemBuilder: (context, index) => DashboardPageCanvas(
                key: ValueKey<String>(pages[index].id),
                page: pages[index],
                policy: preset.grid,
                telemetry: telemetry,
                registry: const DashboardWidgetRegistry(
                  customBuilders: {'dtc_summary': buildLiveDtcSummary},
                ),
                recording: recording.snapshot,
                l10n: l10n,
                onBackgroundTap: _showTransientHud,
                onBackgroundLongPress: _openRuntimeMenu,
              ),
            ),
            if (_showHud)
              _RuntimeHud(
                preset: preset,
                pageIndex: pageIndex,
                pageCount: pages.length,
                connectionReady: connection.isReady,
                isRecording: recording.isRecording,
                drivingModeLocked: prefs.drivingModeLocked,
                onEdit: () => unawaited(_openEditor()),
                onMenu: _openRuntimeMenu,
              ),
          ],
        ),
      ),
    );
  }
}

class _RuntimeHud extends StatelessWidget {
  const _RuntimeHud({
    required this.preset,
    required this.pageIndex,
    required this.pageCount,
    required this.connectionReady,
    required this.isRecording,
    required this.drivingModeLocked,
    required this.onEdit,
    required this.onMenu,
  });

  final DashboardPreset preset;
  final int pageIndex;
  final int pageCount;
  final bool connectionReady;
  final bool isRecording;
  final bool drivingModeLocked;
  final VoidCallback onEdit;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            elevation: 6,
            color: theme.colorScheme.surfaceContainerHigh.withAlpha(238),
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.only(
                left: 14,
                right: 4,
                top: 2,
                bottom: 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    connectionReady ? Icons.link : Icons.developer_mode,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  if (isRecording) ...<Widget>[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.fiber_manual_record,
                      size: 12,
                      color: theme.colorScheme.error,
                    ),
                  ],
                  if (drivingModeLocked) ...<Widget>[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: theme.colorScheme.tertiary,
                    ),
                  ],
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${preset.name} · ${preset.activePage.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pageIndex/$pageCount',
                    style: theme.textTheme.labelSmall,
                  ),
                  IconButton(
                    tooltip: l10n.editDashboard,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    tooltip: l10n.dashboardRuntimeMenu,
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
