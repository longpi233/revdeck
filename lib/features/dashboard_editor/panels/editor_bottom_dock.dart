import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/scrollable_toolbar_strip.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Compact floating bottom tool dock for adding widgets, toggling grid/snap,
/// switching preview telemetry scenarios, adjusting zoom, and restoring.
class EditorBottomDock extends StatelessWidget {
  const EditorBottomDock({
    required this.showGrid,
    required this.snapToGrid,
    required this.zoom,
    required this.previewScenario,
    required this.hasUnsavedChanges,
    required this.onAddWidget,
    required this.onToggleGrid,
    required this.onToggleSnap,
    required this.onSelectPreviewScenario,
    required this.onOpenCanvasSettings,
    required this.onZoomOut,
    required this.onZoomReset,
    required this.onZoomIn,
    required this.onRestore,
    super.key,
  });

  final bool showGrid;
  final bool snapToGrid;
  final double zoom;
  final EditorPreviewScenario previewScenario;
  final bool hasUnsavedChanges;
  final VoidCallback onAddWidget;
  final VoidCallback onToggleGrid;
  final VoidCallback onToggleSnap;
  final ValueChanged<EditorPreviewScenario> onSelectPreviewScenario;
  final VoidCallback onOpenCanvasSettings;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomReset;
  final VoidCallback onZoomIn;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final zoomPercent = (zoom * 100).round();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Material(
          elevation: 8,
          color: theme.colorScheme.surfaceContainerHigh.withAlpha(246),
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: ScrollableToolbarStrip(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: onAddWidget,
                    icon: const Icon(Icons.add_box_outlined, size: 18),
                    label: Text(l10n.addWidget),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: l10n.dashboardGridOverlay,
                    isSelected: showGrid,
                    onPressed: onToggleGrid,
                    icon: Icon(
                      showGrid ? Icons.grid_on : Icons.grid_off_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.snapToGrid,
                    isSelected: snapToGrid,
                    onPressed: onToggleSnap,
                    icon: Icon(
                      snapToGrid ? Icons.straighten : Icons.straighten_outlined,
                    ),
                  ),
                  PopupMenuButton<EditorPreviewScenario>(
                    tooltip: l10n.previewDataMode,
                    initialValue: previewScenario,
                    onSelected: onSelectPreviewScenario,
                    itemBuilder: (context) => EditorPreviewScenario.values
                        .map(
                          (scenario) => PopupMenuItem<EditorPreviewScenario>(
                            value: scenario,
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  scenario == previewScenario
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DashboardWidgetCatalog.previewScenarioLabel(
                                    l10n,
                                    scenario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(growable: false),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            previewScenario == EditorPreviewScenario.live
                                ? Icons.sensors_outlined
                                : Icons.science_outlined,
                            size: 18,
                            color: previewScenario == EditorPreviewScenario.live
                                ? null
                                : theme.colorScheme.tertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DashboardWidgetCatalog.previewScenarioLabel(
                              l10n,
                              previewScenario,
                            ),
                            style: theme.textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.canvasSettings,
                    onPressed: onOpenCanvasSettings,
                    icon: const Icon(Icons.palette_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.zoomOut,
                    onPressed: zoom > 0.51 ? onZoomOut : null,
                    icon: const Icon(Icons.zoom_out),
                  ),
                  TextButton(
                    onPressed: (zoom - 1.0).abs() > 0.01 ? onZoomReset : null,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    child: Text('$zoomPercent%'),
                  ),
                  IconButton(
                    tooltip: l10n.zoomIn,
                    onPressed: zoom < 2.99 ? onZoomIn : null,
                    icon: const Icon(Icons.zoom_in),
                  ),
                  IconButton(
                    tooltip: l10n.restoreChanges,
                    onPressed: hasUnsavedChanges ? onRestore : null,
                    icon: const Icon(Icons.restore),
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
