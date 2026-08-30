import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPresetsPage extends ConsumerStatefulWidget {
  const DashboardPresetsPage({super.key});

  @override
  ConsumerState<DashboardPresetsPage> createState() =>
      _DashboardPresetsPageState();
}

class _DashboardPresetsPageState extends ConsumerState<DashboardPresetsPage> {
  Future<String?> _askForName({required String title, String? initial}) async {
    final controller = TextEditingController(text: initial ?? '');
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).projectName,
            ),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: Text(AppLocalizations.of(context).confirm),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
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

  Future<void> _createProject() async {
    final l10n = AppLocalizations.of(context);
    final name = await _askForName(title: l10n.newDashboardProject);
    if (!mounted || name == null || name.trim().isEmpty) return;
    ref.read(dashboardPresetControllerProvider).createProject(name);
  }

  Future<void> _renameProject(DashboardPreset project) async {
    final l10n = AppLocalizations.of(context);
    final name = await _askForName(
      title: l10n.renameDashboard,
      initial: project.name,
    );
    if (!mounted || name == null) return;
    ref.read(dashboardPresetControllerProvider).renameProject(project.id, name);
  }

  Future<void> _deleteProject(DashboardPreset project) async {
    final l10n = AppLocalizations.of(context);
    final accepted = await _confirm(
      title: l10n.confirmDeleteDashboardTitle,
      body: '${l10n.confirmDeleteDashboardBody}\n\n${project.name}',
    );
    if (!mounted || !accepted) return;
    ref.read(dashboardPresetControllerProvider).deleteProject(project.id);
  }

  Future<void> _exportProject(DashboardPreset project) async {
    final source = ref
        .read(dashboardPresetControllerProvider)
        .exportProjectJson(project.id);
    await Clipboard.setData(ClipboardData(text: source));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).dashboardCopied)),
    );
  }

  Future<void> _importProject() async {
    final l10n = AppLocalizations.of(context);
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final input = TextEditingController(text: clipboard?.text ?? '');
    try {
      final source = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.importDashboard),
          content: SizedBox(
            width: 680,
            child: TextField(
              controller: input,
              minLines: 8,
              maxLines: 18,
              decoration: InputDecoration(labelText: l10n.dashboardJsonInput),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(input.text),
              child: Text(l10n.importDashboard),
            ),
          ],
        ),
      );
      if (!mounted || source == null) return;
      final id = ref
          .read(dashboardPresetControllerProvider)
          .importProjectJson(source);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            id == null ? l10n.importFailed : l10n.dashboardImported,
          ),
        ),
      );
    } finally {
      input.dispose();
    }
  }

  void _startProject(DashboardPreset project, {required bool editing}) {
    final controller = ref.read(dashboardPresetControllerProvider);
    controller.selectProject(project.id);
    context.push(editing ? '/dashboard/editor' : '/dashboard/runtime');
  }

  Future<void> _managePages(DashboardPreset project) async {
    ref.read(dashboardPresetControllerProvider).selectProject(project.id);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.8,
        child: Consumer(
          builder: (context, ref, _) {
            final controller = ref.watch(dashboardPresetControllerProvider);
            final preset = controller.preset;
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
                        onPressed: () => controller.addPage(
                          name:
                              '${l10n.dashboardPage} ${preset.pages.length + 1}',
                        ),
                        icon: const Icon(Icons.add_box_outlined),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: preset.pages.length,
                    itemBuilder: (context, index) {
                      final page = preset.pages[index];
                      return Card(
                        key: ValueKey<String>(page.id),
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${index + 1}')),
                          title: Text(page.name),
                          subtitle: Text(
                            '${page.items.length} ${l10n.widgetsLabel}',
                          ),
                          onTap: () => controller.setActivePage(page.id),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: l10n.renameDashboardPage,
                                onPressed: () async {
                                  final name = await _askForName(
                                    title: l10n.renameDashboardPage,
                                    initial: page.name,
                                  );
                                  if (name != null) {
                                    controller.renamePage(page.id, name);
                                  }
                                },
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: l10n.deleteDashboardPage,
                                onPressed: preset.pages.length <= 1
                                    ? null
                                    : () async {
                                        final accepted = await _confirm(
                                          title: l10n.confirmDeletePageTitle,
                                          body:
                                              '${l10n.confirmDeletePageBody}\n\n${page.name}',
                                        );
                                        if (accepted) {
                                          controller.removePage(page.id);
                                        }
                                      },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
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
    final controller = ref.watch(dashboardPresetControllerProvider);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createProject,
        icon: const Icon(Icons.add),
        label: Text(l10n.newDashboardProject),
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.dashboardProjects,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.dashboardProjectsDescription,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: l10n.importDashboard,
                      onPressed: _importProject,
                      icon: const Icon(Icons.file_download_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.active,
    required this.onStart,
    required this.onEdit,
    required this.onRename,
    required this.onDelete,
    required this.onPages,
    required this.onExport,
  });

  final DashboardPreset project;
  final bool active;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onPages;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final widgetCount = project.pages.fold<int>(
      0,
      (sum, page) => sum + page.items.length,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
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
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${project.pages.length} ${l10n.pagesLabel} · $widgetCount ${l10n.widgetsLabel}',
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'rename':
                        onRename();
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
            const SizedBox(height: 16),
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
