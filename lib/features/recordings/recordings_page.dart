import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class RecordingsPage extends ConsumerStatefulWidget {
  const RecordingsPage({super.key});

  @override
  ConsumerState<RecordingsPage> createState() => _RecordingsPageState();
}

class _RecordingsPageState extends ConsumerState<RecordingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(recordingControllerProvider).loadSessions();
      }
    });
  }

  Future<void> _exportCsv(BuildContext context, DriveSession session) async {
    final csv = await ref
        .read(recordingControllerProvider)
        .exportSessionCsv(session);
    await Clipboard.setData(ClipboardData(text: csv));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).exportCsvCopied)),
    );
  }

  Future<void> _exportJson(BuildContext context, DriveSession session) async {
    final json = await ref
        .read(recordingControllerProvider)
        .exportSessionJson(session);
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).exportJsonCopied)),
    );
  }

  Future<void> _deleteSession(
    BuildContext context,
    DriveSession session,
  ) async {
    final l10n = AppLocalizations.of(context);
    final accepted =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.deleteSessionTitle),
            content: Text(l10n.deleteSessionBody),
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
    if (!accepted) return;
    await ref.read(recordingControllerProvider).deleteSession(session.id);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(recordingControllerProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.yMd(localeTag).add_Hms();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      controller.isRecording
                          ? Icons.fiber_manual_record
                          : Icons.route,
                      color: controller.isRecording
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        controller.isRecording
                            ? l10n.recordingActive
                            : l10n.recordingNotStarted,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.samplesRecorded(controller.liveSampleCount),
                  style: theme.textTheme.bodyMedium,
                ),
                if (controller.error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    controller.error.toString(),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.isBusy
                        ? null
                        : controller.isRecording
                        ? controller.stopRecording
                        : controller.startRecording,
                    icon: Icon(
                      controller.isRecording
                          ? Icons.stop_circle_outlined
                          : Icons.fiber_manual_record_outlined,
                    ),
                    label: Text(
                      controller.isRecording
                          ? l10n.stopRecording
                          : l10n.startRecording,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Text(l10n.driveSessions, style: theme.textTheme.titleMedium),
        ),
        if (controller.isLoading && controller.sessions.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (controller.sessions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(l10n.noDriveSessions),
            ),
          )
        else
          ...controller.sessions.map((session) {
            final isActive = controller.activeSession?.id == session.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: Icon(
                    isActive ? Icons.fiber_manual_record : Icons.history,
                    color: isActive
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  title: Text(dateFormat.format(session.startedAt)),
                  subtitle: Text(l10n.samplesRecorded(session.sampleCount)),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      switch (action) {
                        case 'csv':
                          _exportCsv(context, session);
                        case 'json':
                          _exportJson(context, session);
                        case 'delete':
                          _deleteSession(context, session);
                      }
                    },
                    itemBuilder: (_) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'csv',
                        child: ListTile(
                          leading: const Icon(Icons.table_chart_outlined),
                          title: Text('${l10n.exportData} (CSV)'),
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'json',
                        child: ListTile(
                          leading: const Icon(Icons.code_outlined),
                          title: Text('${l10n.exportData} (JSON)'),
                        ),
                      ),
                      if (!isActive) ...<PopupMenuEntry<String>>[
                        const PopupMenuDivider(),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: ListTile(
                            leading: const Icon(Icons.delete_outline),
                            title: Text(l10n.deleteAction),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
