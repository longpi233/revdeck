import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// In-editor multi-page deck manager: switch, add, duplicate, rename, reorder,
/// and delete pages through undoable [DashboardCommand]s.
Future<void> showEditorPageManagerSheet(
  BuildContext context,
  DashboardEditorController editor,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EditorPageManagerSheet(editor: editor),
  );
}

class _EditorPageManagerSheet extends StatelessWidget {
  const _EditorPageManagerSheet({required this.editor});

  final DashboardEditorController editor;

  Future<String?> _askPageName(
    BuildContext context, {
    required String title,
    String? initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _PageNameDialog(title: title, initial: initial),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String pageName) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.confirmDeletePageTitle),
            content: Text('${l10n.confirmDeletePageBody}\n\n$pageName'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton.tonal(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.deleteAction),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FractionallySizedBox(
      heightFactor: 0.78,
      child: ListenableBuilder(
        listenable: editor,
        builder: (context, _) {
          final pages = editor.pages;
          final activeId = editor.preset.activePageId;
          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${l10n.managePages} · ${editor.preset.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => editor.dispatch(
                        AddPageCommand(
                          name: '${l10n.dashboardPage} ${pages.length + 1}',
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.newDashboardPage),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: pages.length,
                  onReorder: (oldIndex, newIndex) => editor.dispatch(
                    ReorderPagesCommand(oldIndex: oldIndex, newIndex: newIndex),
                  ),
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    final active = page.id == activeId;
                    return Card(
                      key: ValueKey<String>(page.id),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: active
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: Text('${index + 1}'),
                        ),
                        title: Text(page.name),
                        subtitle: Text(
                          '${page.items.length} ${l10n.widgetsLabel}',
                        ),
                        onTap: () {
                          editor.dispatch(SelectPageCommand(page.id));
                          Navigator.of(context).pop();
                        },
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton(
                              tooltip: l10n.duplicatePage,
                              onPressed: () => editor.dispatch(
                                DuplicatePageCommand(pageId: page.id),
                              ),
                              icon: const Icon(Icons.copy_outlined),
                            ),
                            IconButton(
                              tooltip: l10n.renameDashboardPage,
                              onPressed: () async {
                                final name = await _askPageName(
                                  context,
                                  title: l10n.renameDashboardPage,
                                  initial: page.name,
                                );
                                if (name != null) {
                                  editor.dispatch(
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
                              onPressed: pages.length <= 1
                                  ? null
                                  : () async {
                                      final ok = await _confirmDelete(
                                        context,
                                        page.name,
                                      );
                                      if (ok) {
                                        editor.dispatch(
                                          RemovePageCommand(page.id),
                                        );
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
    );
  }
}

class _PageNameDialog extends StatefulWidget {
  const _PageNameDialog({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_PageNameDialog> createState() => _PageNameDialogState();
}

class _PageNameDialogState extends State<_PageNameDialog> {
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
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.dashboardPage),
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
