import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Modal sheet for editing dashboard canvas background and square-cell grid
/// policy via undoable [DashboardCommand]s.
Future<void> showCanvasSettingsSheet(
  BuildContext context,
  DashboardEditorController editor,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CanvasSettingsSheet(editor: editor),
  );
}

class _CanvasSettingsSheet extends StatefulWidget {
  const _CanvasSettingsSheet({required this.editor});

  final DashboardEditorController editor;

  @override
  State<_CanvasSettingsSheet> createState() => _CanvasSettingsSheetState();
}

class _CanvasSettingsSheetState extends State<_CanvasSettingsSheet> {
  late final TextEditingController _bgController = TextEditingController(
    text: widget.editor.preset.theme.background,
  );
  late DashboardSizingMode _sizingMode = widget.editor.preset.grid.sizingMode;
  late int _targetCells = widget.editor.preset.grid.targetShortAxisCells;
  late double _cellSizeDp = widget.editor.preset.grid.cellSizeDp;
  late double _gap = widget.editor.preset.grid.gap;

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  void _apply() {
    final bg = _bgController.text.trim();
    if (bg.isNotEmpty && bg != widget.editor.preset.theme.background) {
      widget.editor.dispatch(
        UpdateDashboardThemeCommand(
          widget.editor.preset.theme.copyWith(background: bg),
        ),
      );
    }
    final nextPolicy = widget.editor.preset.grid.copyWith(
      sizingMode: _sizingMode,
      targetShortAxisCells: _targetCells,
      cellSizeDp: _cellSizeDp,
      gap: _gap,
    );
    widget.editor.dispatch(UpdateGridPolicyCommand(nextPolicy));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.canvasSettings,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.cancel,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Text(l10n.canvasBackground, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DashboardWidgetCatalog.backgroundSwatches
                      .map((hex) {
                        final selected =
                            _bgController.text.trim().toUpperCase() ==
                            hex.toUpperCase();
                        final color = DashboardWidgetCatalog.parseHexColor(
                          hex,
                          Colors.black,
                        );
                        return InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => setState(() => _bgController.text = hex),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.outline,
                                    width: selected ? 3 : 1,
                                  ),
                                ),
                                child: selected
                                    ? Icon(
                                        Icons.check,
                                        size: 16,
                                        color: color.computeLuminance() > 0.5
                                            ? Colors.black
                                            : Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bgController,
                  decoration: InputDecoration(
                    labelText: l10n.canvasBackground,
                    hintText: '#080B10',
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.gridSizingMode, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                SegmentedButton<DashboardSizingMode>(
                  segments: <ButtonSegment<DashboardSizingMode>>[
                    ButtonSegment<DashboardSizingMode>(
                      value: DashboardSizingMode.adaptiveTargetDensity,
                      label: Text(l10n.gridModeAdaptive),
                    ),
                    ButtonSegment<DashboardSizingMode>(
                      value: DashboardSizingMode.fixedLogicalCell,
                      label: Text(l10n.gridModeFixed),
                    ),
                  ],
                  selected: <DashboardSizingMode>{_sizingMode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      setState(() => _sizingMode = selection.first);
                    }
                  },
                ),
                const SizedBox(height: 16),
                if (_sizingMode ==
                    DashboardSizingMode.adaptiveTargetDensity) ...<Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(l10n.gridTargetDensity),
                      Text('$_targetCells', style: theme.textTheme.titleSmall),
                    ],
                  ),
                  Slider(
                    value: _targetCells.toDouble().clamp(40, 120),
                    min: 40,
                    max: 120,
                    divisions: 16,
                    label: '$_targetCells',
                    onChanged: (value) =>
                        setState(() => _targetCells = value.round()),
                  ),
                ] else ...<Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(l10n.gridCellSize),
                      Text(
                        '${_cellSizeDp.toStringAsFixed(0)} dp',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  Slider(
                    value: _cellSizeDp.clamp(4, 20),
                    min: 4,
                    max: 20,
                    divisions: 16,
                    label: '${_cellSizeDp.toStringAsFixed(0)} dp',
                    onChanged: (value) =>
                        setState(() => _cellSizeDp = value.roundToDouble()),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(l10n.gridGap),
                    Text(
                      '${_gap.toStringAsFixed(0)} dp',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                Slider(
                  value: _gap.clamp(0, 8),
                  min: 0,
                  max: 8,
                  divisions: 8,
                  label: '${_gap.toStringAsFixed(0)} dp',
                  onChanged: (value) =>
                      setState(() => _gap = value.roundToDouble()),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(l10n.applyChanges),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
