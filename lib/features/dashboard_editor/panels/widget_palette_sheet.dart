import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_widget_spec.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class WidgetPaletteSelection {
  const WidgetPaletteSelection({required this.type, this.templateId});

  final String type;
  final String? templateId;
}

/// Categorized widget & combination-cluster palette sheet.
Future<WidgetPaletteSelection?> showWidgetPaletteSheet(BuildContext context) {
  return showModalBottomSheet<WidgetPaletteSelection>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _WidgetPaletteSheet(),
  );
}

class _WidgetPaletteSheet extends StatelessWidget {
  const _WidgetPaletteSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final gaugeSpecs = DashboardWidgetSpecs.byCategory(
      DashboardWidgetCategory.gaugesAndBars,
    );
    final infoSpecs = DashboardWidgetSpecs.byCategory(
      DashboardWidgetCategory.infoAndStatus,
    );

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              l10n.widgetCategoriesGauges,
              style: theme.textTheme.titleMedium,
            ),
          ),
          _SpecGrid(specs: gaugeSpecs),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              l10n.widgetCategoriesInfo,
              style: theme.textTheme.titleMedium,
            ),
          ),
          _SpecGrid(specs: infoSpecs),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              l10n.combinationClusters,
              style: theme.textTheme.titleMedium,
            ),
          ),
          ...DashboardWidgetSpecs.compositeTemplates.map(
            (template) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: SizedBox(
                    width: 72,
                    height: 48,
                    child: _ClusterPreviewThumb(templateId: template.id),
                  ),
                  title: Text(
                    DashboardWidgetCatalog.templateName(l10n, template.id),
                  ),
                  subtitle: Text(
                    DashboardWidgetCatalog.templateDescription(
                      l10n,
                      template.id,
                    ),
                  ),
                  trailing: const Icon(Icons.add_circle_outline),
                  onTap: () => Navigator.of(context).pop(
                    WidgetPaletteSelection(
                      type: 'composite_gauge',
                      templateId: template.id,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecGrid extends StatelessWidget {
  const _SpecGrid({required this.specs});

  final List<DashboardWidgetSpec> specs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        final itemWidth = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: specs
              .map(
                (spec) => SizedBox(
                  width: itemWidth,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(
                        context,
                      ).pop(WidgetPaletteSelection(type: spec.type)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              DashboardWidgetCatalog.widgetIcon(spec.type),
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    DashboardWidgetCatalog.widgetName(
                                      l10n,
                                      spec.type,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    '${spec.defaultRect.w}×${spec.defaultRect.h}',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _ClusterPreviewThumb extends StatelessWidget {
  const _ClusterPreviewThumb({required this.templateId});

  final String templateId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final surface = theme.colorScheme.surfaceContainerHighest;
    if (templateId == 'audi_sport') {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            Container(width: 5, height: 32, color: color),
            Text('88', style: theme.textTheme.titleMedium),
            Container(width: 5, height: 32, color: theme.colorScheme.tertiary),
          ],
        ),
      );
    }
    if (templateId == 'track_digital') {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Container(height: 5, color: color),
              Text('132', style: theme.textTheme.titleSmall),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Container(
                      height: 3,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 5,
            top: 10,
            child: Icon(Icons.circle_outlined, size: 22, color: color),
          ),
          Positioned(
            right: 5,
            top: 10,
            child: Icon(
              Icons.circle_outlined,
              size: 22,
              color: theme.colorScheme.tertiary,
            ),
          ),
          const Center(child: Text('88')),
        ],
      ),
    );
  }
}
