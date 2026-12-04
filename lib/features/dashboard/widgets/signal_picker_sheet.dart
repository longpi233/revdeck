import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Opens a searchable, categorized modal bottom sheet for choosing one
/// telemetry signal. Returns the chosen signal ID or `null` if cancelled.
Future<String?> showSingleSignalPickerSheet({
  required BuildContext context,
  String? selectedSignalId,
  List<SignalDefinition>? signals,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SignalPickerSheet(
      multiSelect: false,
      initialSelected: selectedSignalId == null
          ? const <String>{}
          : <String>{selectedSignalId},
      signals: signals ?? SignalCatalog.all,
    ),
  );
}

/// Opens a searchable, categorized modal bottom sheet for adding one or more
/// telemetry signals (for example, to the recording signal list).
Future<List<String>?> showMultiSignalPickerSheet({
  required BuildContext context,
  Set<String> excludedSignalIds = const <String>{},
  Set<String> initialSelected = const <String>{},
  List<SignalDefinition>? signals,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SignalPickerSheet(
      multiSelect: true,
      excludedSignalIds: excludedSignalIds,
      initialSelected: initialSelected,
      signals: signals ?? SignalCatalog.all,
    ),
  );
}

class _SignalPickerSheet extends StatefulWidget {
  const _SignalPickerSheet({
    required this.multiSelect,
    required this.signals,
    this.excludedSignalIds = const <String>{},
    this.initialSelected = const <String>{},
  });

  final bool multiSelect;
  final List<SignalDefinition> signals;
  final Set<String> excludedSignalIds;
  final Set<String> initialSelected;

  @override
  State<_SignalPickerSheet> createState() => _SignalPickerSheetState();
}

class _SignalPickerSheetState extends State<_SignalPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  SignalCategory? _selectedCategory;
  late final Set<String> _pickedIds = Set<String>.from(widget.initialSelected);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SignalDefinition> get _availableSignals => widget.signals
      .where((signal) => !widget.excludedSignalIds.contains(signal.id))
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final available = _availableSignals;
    final query = _searchController.text.trim().toLowerCase();

    final availableCategories = <SignalCategory>[
      for (final category in SignalCategory.values)
        if (available.any((signal) => signal.category == category)) category,
    ];

    final filtered = available.where((signal) {
      if (_selectedCategory != null && signal.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      final label = DashboardWidgetCatalog.signalName(
        l10n,
        signal.id,
      ).toLowerCase();
      return label.contains(query) ||
          signal.id.toLowerCase().contains(query) ||
          signal.unit.toLowerCase().contains(query);
    }).toList(growable: false);

    final grouped = <SignalCategory, List<SignalDefinition>>{};
    for (final signal in filtered) {
      grouped.putIfAbsent(signal.category, () => <SignalDefinition>[]).add(
        signal,
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              widget.multiSelect ? l10n.addSignals : l10n.selectSignal,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              key: const ValueKey<String>('signal-picker-search'),
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.searchSignalsHint,
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: _selectedCategory == null,
                    label: Text(l10n.signalCategoryAll),
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                for (final category in availableCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: _selectedCategory == category,
                      label: Text(
                        DashboardWidgetCatalog.signalCategoryName(
                          l10n,
                          category,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = category),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      l10n.noMatchingSignals,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: <Widget>[
                      for (final category in SignalCategory.values)
                        if (grouped[category] case final group?
                            when group.isNotEmpty) ...<Widget>[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                            child: Text(
                              DashboardWidgetCatalog.signalCategoryName(
                                l10n,
                                category,
                              ),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          for (final signal in group)
                            _buildSignalTile(context, l10n, signal),
                        ],
                    ],
                  ),
          ),
          if (widget.multiSelect) ...<Widget>[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Row(
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _pickedIds.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(
                            _pickedIds.toList(growable: false),
                          ),
                    child: Text(l10n.addSignalCount(_pickedIds.length)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _buildSignalTile(
    BuildContext context,
    AppLocalizations l10n,
    SignalDefinition signal,
  ) {
    final name = DashboardWidgetCatalog.signalName(l10n, signal.id);
    final subtitle = signal.unit.isEmpty
        ? signal.id
        : '${signal.unit} · ${signal.id}';
    final selected = _pickedIds.contains(signal.id);

    if (widget.multiSelect) {
      return CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        value: selected,
        title: Text(name),
        subtitle: Text(subtitle),
        onChanged: (_) => setState(() {
          if (selected) {
            _pickedIds.remove(signal.id);
          } else {
            _pickedIds.add(signal.id);
          }
        }),
      );
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      selected: selected,
      title: Text(name),
      subtitle: Text(subtitle),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: () => Navigator.of(context).pop(signal.id),
    );
  }
}
