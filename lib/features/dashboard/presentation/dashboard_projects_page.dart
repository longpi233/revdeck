import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/state/dashboard_library_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPresetsPage extends ConsumerStatefulWidget {
  const DashboardPresetsPage({super.key});

  @override
  ConsumerState<DashboardPresetsPage> createState() =>
      _DashboardPresetsPageState();
}

class _DashboardPresetsPageState extends ConsumerState<DashboardPresetsPage> {
  Future<String?> _askForName({required String title, String? initial}) {
    return showDialog<String>(
      context: context,
      builder: (_) => _DashboardNameDialog(title: title, initial: initial),
    );
  }

  Future<bool> _confirm({required String title, required String body}) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(AppLocalizations.of(context).cancel),
              ),
              FilledButton.tonal(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(AppLocalizations.of(context).deleteAction),
              ),
            ],
          ),
        ) ??
        false;
  }

  bool _blockIfDrivingLocked() {
    if (!ref.read(appPreferencesControllerProvider).drivingModeLocked) {
      return false;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).drivingModeBlockedEdit),
      ),
    );
    return true;
  }

  Future<void> _createProject() async {
    if (_blockIfDrivingLocked()) return;
    final result = await showDialog<_NewProjectSpec>(
      context: context,
      builder: (_) => const _NewProjectDialog(),
    );
    if (!mounted || result == null || result.name.trim().isEmpty) return;
    ref
        .read(dashboardLibraryControllerProvider)
        .createProject(result.name, template: result.template);
  }

  Future<void> _renameProject(DashboardPreset project) async {
    if (_blockIfDrivingLocked()) return;
    final l10n = AppLocalizations.of(context);
    final name = await _askForName(
      title: l10n.renameDashboard,
      initial: project.name,
    );
    if (!mounted || name == null) return;
    ref
        .read(dashboardLibraryControllerProvider)
        .renameProject(project.id, name);
  }

  void _duplicateProject(DashboardPreset project) {
    if (_blockIfDrivingLocked()) return;
    ref.read(dashboardLibraryControllerProvider).duplicateProject(project.id);
  }

  Future<void> _deleteProject(DashboardPreset project) async {
    if (_blockIfDrivingLocked()) return;
    final l10n = AppLocalizations.of(context);
    final accepted = await _confirm(
      title: l10n.confirmDeleteDashboardTitle,
      body: '${l10n.confirmDeleteDashboardBody}\n\n${project.name}',
    );
    if (!mounted || !accepted) return;
    ref.read(dashboardLibraryControllerProvider).deleteProject(project.id);
  }

  Future<void> _exportProject(DashboardPreset project) async {
    final source = ref
        .read(dashboardLibraryControllerProvider)
        .exportProjectJson(project.id);
    await Clipboard.setData(ClipboardData(text: source));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).dashboardCopied)),
    );
  }

  Future<void> _importProject() async {
    if (_blockIfDrivingLocked()) return;
    final l10n = AppLocalizations.of(context);
    final sourceKind = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.content_paste_outlined),
              title: Text(l10n.pasteJson),
              onTap: () => Navigator.of(context).pop('paste'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: Text(l10n.importFromFile),
              onTap: () => Navigator.of(context).pop('file'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || sourceKind == null) return;

    String? source;
    if (sourceKind == 'file') {
      try {
        source = await ref.read(dashboardTextFilePickerProvider).pickTextFile();
      } on PlatformException {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.filePickerUnavailable)));
        return;
      }
    } else {
      final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      source = await showDialog<String>(
        context: context,
        builder: (_) => _DashboardJsonImportDialog(
          title: l10n.importDashboard,
          label: l10n.dashboardJsonInput,
          initial: clipboard?.text ?? '',
          cancelLabel: l10n.cancel,
          confirmLabel: l10n.importDashboard,
        ),
      );
    }
    if (!mounted || source == null || source.trim().isEmpty) return;
    final id = ref
        .read(dashboardLibraryControllerProvider)
        .importProjectJson(source);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(id == null ? l10n.importFailed : l10n.dashboardImported),
      ),
    );
  }

  void _startProject(DashboardPreset project, {required bool editing}) {
    final controller = ref.read(dashboardLibraryControllerProvider);
    controller.selectProject(project.id);
    if (editing && _blockIfDrivingLocked()) {
      return;
    }
    context.push(editing ? '/dashboard/editor' : '/dashboard/runtime');
  }

  Future<void> _managePages(DashboardPreset project) async {
    ref.read(dashboardLibraryControllerProvider).selectProject(project.id);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.8,
        child: Consumer(
          builder: (context, ref, _) {
            final controller = ref.watch(dashboardLibraryControllerProvider);
            final locked = ref.watch(
              appPreferencesControllerProvider.select(
                (p) => p.drivingModeLocked,
              ),
            );
            final preset = controller.activePreset;
            final l10n = AppLocalizations.of(context);
            return Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${l10n.managePages}: ${preset.name}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.newDashboardPage,
                        onPressed: locked
                            ? null
                            : () => controller.applyProjectCommand(
                                preset.id,
                                AddPageCommand(
                                  name:
                                      '${l10n.dashboardPage} ${preset.pages.length + 1}',
                                ),
                              ),
                        icon: const Icon(Icons.add_box_outlined),
                      ),
                    ],
                  ),
                ),
                if (locked)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Material(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.lock_outline, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.drivingModeBlockedEdit,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    buildDefaultDragHandles: false,
                    itemCount: preset.pages.length,
                    onReorder: (oldIndex, newIndex) {
                      if (locked) return;
                      controller.applyProjectCommand(
                        preset.id,
                        ReorderPagesCommand(
                          oldIndex: oldIndex,
                          newIndex: newIndex,
                        ),
                      );
                    },
                    proxyDecorator: (child, index, animation) =>
                        AnimatedBuilder(
                          animation: animation,
                          builder: (context, child) => Material(
                            elevation: 6 * animation.value,
                            color: Colors.transparent,
                            child: child,
                          ),
                          child: child,
                        ),
                    itemBuilder: (context, index) {
                      final page = preset.pages[index];
                      final isActive = page.id == preset.activePageId;
                      return Padding(
                        key: ValueKey<String>(page.id),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isActive
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.primaryContainer
                                  : null,
                              child: Text('${index + 1}'),
                            ),
                            title: Text(page.name),
                            subtitle: Text(
                              '${page.items.length} ${l10n.widgetsLabel}',
                            ),
                            onTap: () => controller.setActivePage(page.id),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ReorderableDragStartListener(
                                  index: index,
                                  enabled: !locked,
                                  child: IconButton(
                                    tooltip: l10n.reorderPages,
                                    onPressed: null,
                                    icon: const Icon(Icons.drag_handle),
                                  ),
                                ),
                                IconButton(
                                  tooltip: l10n.duplicatePage,
                                  onPressed: locked
                                      ? null
                                      : () => controller.applyProjectCommand(
                                          preset.id,
                                          DuplicatePageCommand(pageId: page.id),
                                        ),
                                  icon: const Icon(Icons.copy_outlined),
                                ),
                                IconButton(
                                  tooltip: l10n.renameDashboardPage,
                                  onPressed: locked
                                      ? null
                                      : () async {
                                          final name = await _askForName(
                                            title: l10n.renameDashboardPage,
                                            initial: page.name,
                                          );
                                          if (mounted &&
                                              context.mounted &&
                                              name != null &&
                                              !ref
                                                  .read(
                                                    appPreferencesControllerProvider,
                                                  )
                                                  .drivingModeLocked) {
                                            controller.applyProjectCommand(
                                              preset.id,
                                              RenamePageCommand(
                                                pageId: page.id,
                                                name: name,
                                              ),
                                            );
                                          }
                                        },
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: l10n.deleteDashboardPage,
                                  onPressed: locked || preset.pages.length <= 1
                                      ? null
                                      : () async {
                                          final accepted = await _confirm(
                                            title: l10n.confirmDeletePageTitle,
                                            body:
                                                '${l10n.confirmDeletePageBody}\n\n${page.name}',
                                          );
                                          if (mounted &&
                                              context.mounted &&
                                              accepted &&
                                              !ref
                                                  .read(
                                                    appPreferencesControllerProvider,
                                                  )
                                                  .drivingModeLocked) {
                                            controller.applyProjectCommand(
                                              preset.id,
                                              RemovePageCommand(page.id),
                                            );
                                          }
                                        },
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(dashboardLibraryControllerProvider);
    final l10n = AppLocalizations.of(context);
    if (!controller.isLoading && !controller.isLoaded) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(l10n.dashboardLoadFailed, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: controller.load,
                  child: Text(l10n.retryDashboardStorage),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final viewport = MediaQuery.sizeOf(context);
    final isCompactLandscape =
        viewport.width > viewport.height && viewport.height < 680;

    return Scaffold(
      floatingActionButton: isCompactLandscape
          ? null
          : FloatingActionButton.extended(
              onPressed: controller.isLoaded ? _createProject : null,
              icon: const Icon(Icons.add),
              label: Text(l10n.newDashboardProject),
            ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                isCompactLandscape ? 10 : 16,
                16,
                isCompactLandscape ? 20 : 96,
              ),
              children: <Widget>[
                if (controller.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.dashboardWriteFailed,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: controller.isSaving
                                  ? null
                                  : controller.retrySave,
                              child: Text(l10n.retryDashboardStorage),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.dashboardProjects,
                            style: isCompactLandscape
                                ? Theme.of(context).textTheme.titleLarge
                                : Theme.of(context).textTheme.headlineMedium,
                          ),
                          if (!isCompactLandscape) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              l10n.dashboardProjectsDescription,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: l10n.importDashboard,
                      onPressed: _importProject,
                      icon: const Icon(Icons.file_download_outlined),
                    ),
                    if (isCompactLandscape) ...<Widget>[
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: controller.isLoaded ? _createProject : null,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.newDashboardProject),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: isCompactLandscape ? 10 : 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth >= 1080
                        ? (constraints.maxWidth - 24) / 3
                        : constraints.maxWidth >= 700
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: controller.projects
                          .map(
                            (project) => SizedBox(
                              width: width,
                              child: _ProjectCard(
                                project: project,
                                active:
                                    project.id == controller.activeProjectId,
                                onStart: () =>
                                    _startProject(project, editing: false),
                                onEdit: () =>
                                    _startProject(project, editing: true),
                                onDuplicate: () => _duplicateProject(project),
                                onRename: () => _renameProject(project),
                                onDelete: () => _deleteProject(project),
                                onPages: () => _managePages(project),
                                onExport: () => _exportProject(project),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class _CompactScrollDialog extends StatelessWidget {
  const _CompactScrollDialog({
    required this.title,
    required this.content,
    required this.actions,
    this.maxWidth = 420,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DefaultTextStyle.merge(
                style: theme.textTheme.headlineSmall,
                child: title,
              ),
              const SizedBox(height: 16),
              content,
              const SizedBox(height: 20),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                overflowSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewProjectSpec {
  const _NewProjectSpec({required this.name, required this.template});

  final String name;
  final DashboardStarterTemplate template;
}

class _NewProjectDialog extends StatefulWidget {
  const _NewProjectDialog();

  @override
  State<_NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<_NewProjectDialog> {
  final TextEditingController _controller = TextEditingController();
  DashboardStarterTemplate _template = DashboardStarterTemplate.blank;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(
      context,
    ).pop(_NewProjectSpec(name: _controller.text, template: _template));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _CompactScrollDialog(
      title: Text(l10n.newDashboardProject),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.projectName),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.createFromTemplate,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                label: Text(l10n.templateBlank),
                selected: _template == DashboardStarterTemplate.blank,
                onSelected: (_) => setState(
                  () => _template = DashboardStarterTemplate.blank,
                ),
              ),
              ChoiceChip(
                label: Text(l10n.templateDefaultDriving),
                selected:
                    _template == DashboardStarterTemplate.defaultDriving,
                onSelected: (_) => setState(
                  () => _template = DashboardStarterTemplate.defaultDriving,
                ),
              ),
              ChoiceChip(
                label: Text(l10n.templateSportCluster),
                selected: _template == DashboardStarterTemplate.sportCluster,
                onSelected: (_) => setState(
                  () => _template = DashboardStarterTemplate.sportCluster,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.confirm)),
      ],
    );
  }
}

class _DashboardNameDialog extends StatefulWidget {
  const _DashboardNameDialog({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_DashboardNameDialog> createState() => _DashboardNameDialogState();
}

class _DashboardNameDialogState extends State<_DashboardNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _CompactScrollDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.projectName),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}

class _DashboardJsonImportDialog extends StatefulWidget {
  const _DashboardJsonImportDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  final String title;
  final String label;
  final String initial;
  final String cancelLabel;
  final String confirmLabel;

  @override
  State<_DashboardJsonImportDialog> createState() =>
      _DashboardJsonImportDialogState();
}

class _DashboardJsonImportDialogState
    extends State<_DashboardJsonImportDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _CompactScrollDialog(
      maxWidth: 680,
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        minLines: 4,
        maxLines: 12,
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.active,
    required this.onStart,
    required this.onEdit,
    required this.onDuplicate,
    required this.onRename,
    required this.onDelete,
    required this.onPages,
    required this.onExport,
  });

  final DashboardPreset project;
  final bool active;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onPages;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final widgetCount = project.pages.fold<int>(
      0,
      (sum, page) => sum + page.items.length,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: active
            ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
            : BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _MiniLayoutPreview(project: project),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: active
                      ? theme.colorScheme.primaryContainer
                      : null,
                  child: Icon(
                    active ? Icons.dashboard : Icons.dashboard_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${project.pages.length} ${l10n.pagesLabel} · $widgetCount ${l10n.widgetsLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'rename':
                        onRename();
                      case 'duplicate':
                        onDuplicate();
                      case 'pages':
                        onPages();
                      case 'export':
                        onExport();
                      case 'delete':
                        onDelete();
                    }
                  },
                  itemBuilder: (context) => <PopupMenuEntry<String>>[
                    PopupMenuItem(
                      value: 'rename',
                      child: ListTile(
                        leading: const Icon(Icons.drive_file_rename_outline),
                        title: Text(l10n.renameDashboard),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      child: ListTile(
                        leading: const Icon(Icons.copy_outlined),
                        title: Text(l10n.duplicateDashboard),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'pages',
                      child: ListTile(
                        leading: const Icon(Icons.view_carousel_outlined),
                        title: Text(l10n.managePages),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'export',
                      child: ListTile(
                        leading: const Icon(Icons.file_upload_outlined),
                        title: Text(l10n.exportDashboard),
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: Text(l10n.deleteDashboard),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(l10n.startDashboard),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.editDashboard),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Schematic miniature preview of the active page's widget layout.
class _MiniLayoutPreview extends StatelessWidget {
  const _MiniLayoutPreview({required this.project});

  final DashboardPreset project;

  @override
  Widget build(BuildContext context) {
    final bg = DashboardWidgetCatalog.parseHexColor(
      project.theme.background,
      Theme.of(context).colorScheme.surfaceContainerLowest,
    );
    final page = project.activePage;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 16 / 7,
        child: ColoredBox(
          color: bg,
          child: CustomPaint(
            painter: _MiniLayoutPainter(
              page: page,
              designCols: project.grid.designSpace.columns.toDouble(),
              designRows: project.grid.designSpace.rows.toDouble(),
              defaultAccent: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniLayoutPainter extends CustomPainter {
  const _MiniLayoutPainter({
    required this.page,
    required this.designCols,
    required this.designRows,
    required this.defaultAccent,
  });

  final DashboardPage page;
  final double designCols;
  final double designRows;
  final Color defaultAccent;

  @override
  void paint(Canvas canvas, Size size) {
    if (page.items.isEmpty) return;
    var maxRight = designCols;
    var maxBottom = designRows;
    for (final item in page.items) {
      if (item.rect.x + item.rect.w > maxRight) {
        maxRight = (item.rect.x + item.rect.w).toDouble();
      }
      if (item.rect.y + item.rect.h > maxBottom) {
        maxBottom = (item.rect.y + item.rect.h).toDouble();
      }
    }
    final pad = 6.0;
    final usableW = (size.width - pad * 2).clamp(1.0, size.width);
    final usableH = (size.height - pad * 2).clamp(1.0, size.height);
    for (final item in page.items) {
      final accent = DashboardWidgetCatalog.parseHexColor(
        item.style['accent'],
        defaultAccent,
      );
      final rect = Rect.fromLTWH(
        pad + (item.rect.x / maxRight) * usableW,
        pad + (item.rect.y / maxBottom) * usableH,
        ((item.rect.w / maxRight) * usableW).clamp(4.0, usableW),
        ((item.rect.h / maxBottom) * usableH).clamp(4.0, usableH),
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
      canvas.drawRRect(rrect, Paint()..color = accent.withAlpha(55));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = accent.withAlpha(190)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniLayoutPainter oldDelegate) =>
      oldDelegate.page != page || oldDelegate.defaultAccent != defaultAccent;
}
