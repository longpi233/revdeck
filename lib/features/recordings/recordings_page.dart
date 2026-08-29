import 'package:flutter/material.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class RecordingsPage extends StatelessWidget {
  const RecordingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: ListTile(
            leading: const Icon(Icons.route),
            title: Text(l10n.recordings),
            subtitle: Text(l10n.recordingsScaffoldBody),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.recordingNotStarted),
                const SizedBox(height: 12),
                Text(l10n.samplesRecorded(0)),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.file_download_outlined),
                  label: Text(l10n.exportData),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
