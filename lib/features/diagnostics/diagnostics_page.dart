import 'package:flutter/material.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DiagnosticsPage extends StatelessWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: ListTile(
            leading: const Icon(Icons.car_repair),
            title: Text(l10n.readOnlySimulator),
            subtitle: Text(l10n.diagnosticsScaffoldBody),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.diagnostics,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(l10n.diagnosticsScaffoldBody),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(l10n.clearDtc),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.clearDtcDisabled,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
