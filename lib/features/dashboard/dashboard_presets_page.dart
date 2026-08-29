import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPresetsPage extends ConsumerWidget {
  const DashboardPresetsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(dashboardPresetControllerProvider);
    final l10n = AppLocalizations.of(context);
    final preset = controller.preset;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboard),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.dashboardEditor,
            onPressed: () => context.push('/dashboard/editor'),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: ListTile(
              leading: const Icon(Icons.dashboard_customize),
              title: Text(preset.name),
              subtitle: Text('${preset.pages.length} pages · ${preset.source}'),
              trailing: IconButton(
                tooltip: l10n.resetDashboard,
                onPressed: controller.isSaving ? null : controller.reset,
                icon: const Icon(Icons.restore),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...preset.pages.map(
            (page) => Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${page.order + 1}')),
                title: Text(page.name),
                subtitle: Text('${page.items.length} widgets'),
                trailing: page.id == preset.activePageId
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () {
                  controller.setActivePage(page.id);
                  context.pop();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
