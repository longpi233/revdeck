import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/scrollable_toolbar_strip.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Compact floating top bar for the WYSIWYG dashboard editor.
class EditorTopBar extends StatelessWidget {
  const EditorTopBar({
    required this.preset,
    required this.pageIndex,
    required this.pageCount,
    required this.canUndo,
    required this.canRedo,
    required this.hasUnsavedChanges,
    required this.isSaving,
    required this.showInspectorToggle,
    required this.inspectorOpen,
    required this.onOpenPageManager,
    required this.onUndo,
    required this.onRedo,
    required this.onToggleInspector,
    required this.onSave,
    required this.onExit,
    super.key,
  });

  final DashboardPreset preset;
  final int pageIndex;
  final int pageCount;
  final bool canUndo;
  final bool canRedo;
  final bool hasUnsavedChanges;
  final bool isSaving;
  final bool showInspectorToggle;
  final bool inspectorOpen;
  final VoidCallback onOpenPageManager;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onToggleInspector;
  final VoidCallback onSave;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Material(
          elevation: 6,
          color: theme.colorScheme.surfaceContainerHigh.withAlpha(242),
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: ScrollableToolbarStrip(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: l10n.exitEditing,
                    onPressed: onExit,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onOpenPageManager,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (hasUnsavedChanges) ...<Widget>[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.tertiary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            '${preset.name} · ${preset.activePage.name}',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(width: 6),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Text(
                                '$pageIndex/$pageCount',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSecondaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.arrow_drop_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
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
                  if (showInspectorToggle)
                    IconButton(
                      tooltip: inspectorOpen
                          ? l10n.closeInspector
                          : l10n.inspectorPanel,
                      onPressed: onToggleInspector,
                      icon: Icon(
                        inspectorOpen
                            ? Icons.view_sidebar
                            : Icons.view_sidebar_outlined,
                      ),
                    ),
                  const SizedBox(width: 4),
                  FilledButton.tonalIcon(
                    onPressed: isSaving ? null : onSave,
                    icon: isSaving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(l10n.saveDashboard),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
