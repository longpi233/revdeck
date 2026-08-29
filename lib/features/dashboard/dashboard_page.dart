import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page_canvas.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => const DashboardRuntimeScreen();
}

class DashboardRuntimeScreen extends ConsumerStatefulWidget {
  const DashboardRuntimeScreen({super.key});

  @override
  ConsumerState<DashboardRuntimeScreen> createState() =>
      _DashboardRuntimeScreenState();
}

class _DashboardRuntimeScreenState
    extends ConsumerState<DashboardRuntimeScreen> {
  PageController? _pageController;
  bool _showHud = false;
  Timer? _hudTimer;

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

  Future<void> _openRuntimeMenu() async {
    _showTransientHud();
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
                context.push('/dashboard/editor');
              },
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_customize_outlined),
              title: Text(l10n.dashboard),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/dashboard/presets');
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(l10n.resetDashboard),
              onTap: () async {
                Navigator.of(context).pop();
                await ref.read(dashboardPresetControllerProvider).reset();
              },
            ),
            ListTile(
              leading: const Icon(Icons.fullscreen_exit),
              title: Text(l10n.exitFullscreen),
              onTap: () async {
                Navigator.of(context).pop();
                await SystemChrome.setEnabledSystemUIMode(
                  SystemUiMode.edgeToEdge,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presetController = ref.watch(dashboardPresetControllerProvider);
    final telemetry = ref.watch(telemetryControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final l10n = AppLocalizations.of(context);
    final preset = presetController.preset;
    final pages = preset.pages;
    final initialIndex = pages.indexWhere(
      (page) => page.id == preset.activePageId,
    );
    final safeIndex = initialIndex < 0 ? 0 : initialIndex;
    _pageController ??= PageController(initialPage: safeIndex);

    return ColoredBox(
      color: _backgroundColor(preset.theme.background, context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _showTransientHud,
        onLongPress: _openRuntimeMenu,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (presetController.isLoading && pages.isEmpty)
              const Center(child: CircularProgressIndicator())
            else
              PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                physics: const PageScrollPhysics(),
                onPageChanged: (index) {
                  if (index >= 0 && index < pages.length) {
                    ref
                        .read(dashboardPresetControllerProvider)
                        .setActivePage(pages[index].id);
                  }
                },
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return DashboardPageCanvas(
                    page: page,
                    policy: preset.grid,
                    telemetry: telemetry,
                    l10n: l10n,
                  );
                },
              ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showHud ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: _RuntimeHud(
                  preset: preset,
                  pageIndex: safeIndex,
                  connected: connection.isReady,
                  onMenu: _openRuntimeMenu,
                ),
              ),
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
    required this.connected,
    required this.onMenu,
  });

  final DashboardPreset preset;
  final int pageIndex;
  final bool connected;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Column(
        children: <Widget>[
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withAlpha(220),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        connected ? Icons.link : Icons.developer_mode,
                        size: 16,
                        color: connected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.tertiary,
                      ),
                      const SizedBox(width: 8),
                      Text(preset.name),
                      const SizedBox(width: 12),
                      Text('${pageIndex + 1}/${preset.pages.length}'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Text(
                  preset.pages[pageIndex].name,
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                Tooltip(
                  message: l10n.dashboardRuntimeMenu,
                  child: IconButton.filledTonal(
                    onPressed: onMenu,
                    icon: const Icon(Icons.more_horiz),
                  ),
                ),
              ],
            ),
          ),
        ],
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
