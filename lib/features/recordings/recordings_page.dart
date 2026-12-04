import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/recording/recording_summary.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/widgets/signal_picker_sheet.dart';
import 'package:obd_dashboard/features/recordings/session_chart_page.dart';
import 'package:obd_dashboard/features/recordings/state/recording_controller.dart';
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

  Future<void> _exportSession(
    DriveSession session,
    _ExportFormat format,
  ) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<({bool save, bool redact})>(
      context: context,
      builder: (_) => const _ExportPrivacyDialog(),
    );
    if (choice == null || !mounted) return;
    try {
      final controller = ref.read(recordingControllerProvider);
      final picker = ref.read(dashboardTextFilePickerProvider);
      final content = switch (format) {
        _ExportFormat.csv => await controller.exportSessionCsv(
          session,
          redactSensitive: choice.redact,
        ),
        _ExportFormat.json => await controller.exportSessionJson(
          session,
          redactSensitive: choice.redact,
        ),
      };
      if (!mounted) return;
      if (choice.save) {
        try {
          final saved = await picker.saveTextFile(
            suggestedName: 'drive-session-${session.id}.${format.name}',
            mimeType: format.mimeType,
            content: content,
          );
          if (saved == true) _showMessage(l10n.sessionExportSaved);
          return;
        } on MissingPluginException {
          if (!choice.redact) {
            _showMessage(l10n.sessionExportFailed);
            return;
          }
          // Redacted exports can still fall back to clipboard when the native
          // file channel is absent.
        } on UnsupportedError {
          if (!choice.redact) {
            _showMessage(l10n.sessionExportFailed);
            return;
          }
          // The platform may not provide a document picker.
        }
      }
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: content));
      _showMessage(
        choice.save
            ? l10n.sessionExportFallback
            : format == _ExportFormat.csv
            ? l10n.exportCsvCopied
            : l10n.exportJsonCopied,
      );
    } on Object {
      _showMessage(l10n.sessionExportFailed);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeletion({
    required String title,
    required String body,
    required Future<void> Function(RecordingController) delete,
  }) async {
    final l10n = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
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
    );
    if (accepted != true || !mounted) return;
    await delete(ref.read(recordingControllerProvider));
  }

  void _openChart(DriveSession session) {
    final controller = ref.read(recordingControllerProvider);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SessionChartPage(
          session: session,
          samplesFuture: controller.listSamples(session.id),
        ),
      ),
    );
  }

  void _showSummary(DriveSession session) {
    final controller = ref.read(recordingControllerProvider);
    Future<DriveSessionSummary>? summary;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _SessionSummarySheet(
        session: session,
        summary: summary ??= controller.summarizeSession(session),
        onOpenChart: () {
          Navigator.of(sheetContext).pop();
          _openChart(session);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(recordingControllerProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.yMd(localeTag).add_Hms();

    final recordingCard = Card(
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
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                const Icon(Icons.tune, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.recordedSignals} · ${controller.recordAllSignals ? l10n.allSignals : l10n.selectedSignalsCount(controller.selectedSignalIds.length)}',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey<String>('recordings-add-signal'),
                  onPressed: controller.isRecording
                      ? null
                      : () async {
                          final picked = await showMultiSignalPickerSheet(
                            context: context,
                            excludedSignalIds: controller.selectedSignalIds,
                          );
                          if (picked != null && picked.isNotEmpty) {
                            controller.addRecordedSignals(picked);
                          }
                        },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addSignalAction),
                ),
              ],
            ),
            if (!controller.recordAllSignals) ...<Widget>[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final signalId in controller.selectedSignalIds)
                    InputChip(
                      label: Text(
                        DashboardWidgetCatalog.signalName(l10n, signalId),
                      ),
                      onDeleted: controller.isRecording
                          ? null
                          : () => controller.removeRecordedSignal(signalId),
                    ),
                  TextButton(
                    onPressed: controller.isRecording
                        ? null
                        : controller.selectAllSignals,
                    child: Text(l10n.allSignals),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.isBusy
                    ? null
                    : controller.isRecording
                    ? controller.stopRecording
                    : controller.isLoading
                    ? null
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
    );

    final sessionsHeader = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(l10n.driveSessions, style: theme.textTheme.titleMedium),
          ),
          PopupMenuButton<_CleanupAction>(
            tooltip: l10n.sessionStorageCleanup,
            icon: const Icon(Icons.cleaning_services_outlined),
            onSelected: (action) => switch (action) {
              _CleanupAction.simulator => _confirmDeletion(
                title: l10n.sessionDeleteSimulator,
                body: l10n.sessionDeleteSimulatorConfirm,
                delete: (controller) => controller.deleteSimulatorSessions(),
              ),
              _CleanupAction.older => _confirmDeletion(
                title: l10n.sessionDeleteOlder,
                body: l10n.sessionDeleteOlderConfirm,
                delete: (controller) => controller.deleteSessionsOlderThan(
                  const Duration(days: 30),
                ),
              ),
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _CleanupAction.simulator,
                child: Text(l10n.sessionDeleteSimulator),
              ),
              PopupMenuItem(
                value: _CleanupAction.older,
                child: Text(l10n.sessionDeleteOlder),
              ),
            ],
          ),
        ],
      ),
    );

    final sessionContent = <Widget>[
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
          final duration = DriveSessionSummary.durationFor(
            session,
            asOf: isActive ? DateTime.now() : null,
          );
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
                onTap: () => _showSummary(session),
                title: Text(dateFormat.format(session.startedAt.toLocal())),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Chip(label: Text(_sourceLabel(l10n, session))),
                    Text(
                      '${_formatDuration(duration, localeTag)} · '
                      '${l10n.samplesRecorded(isActive ? controller.liveSampleCount : session.sampleCount)}',
                    ),
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) {
                    switch (action) {
                      case 'chart':
                        _openChart(session);
                      case 'csv':
                        _exportSession(session, _ExportFormat.csv);
                      case 'json':
                        _exportSession(session, _ExportFormat.json);
                      case 'delete':
                        _confirmDeletion(
                          title: l10n.deleteSessionTitle,
                          body: l10n.deleteSessionBody,
                          delete: (controller) =>
                              controller.deleteSession(session.id),
                        );
                    }
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'chart',
                      child: ListTile(
                        leading: const Icon(Icons.show_chart),
                        title: Text(l10n.viewChart),
                      ),
                    ),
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
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape =
            constraints.maxWidth >= 680 &&
            constraints.maxWidth > constraints.maxHeight;
        if (isLandscape) {
          return Row(
            key: const ValueKey<String>('recordings-landscape-row'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                width: math.min(350.0, constraints.maxWidth * 0.43),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                  children: <Widget>[recordingCard],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
                  children: <Widget>[sessionsHeader, ...sessionContent],
                ),
              ),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            recordingCard,
            const SizedBox(height: 16),
            sessionsHeader,
            ...sessionContent,
          ],
        );
      },
    );
  }
}

enum _CleanupAction { simulator, older }

enum _ExportFormat {
  csv('text/csv'),
  json('application/json');

  const _ExportFormat(this.mimeType);
  final String mimeType;
}

class _ExportPrivacyDialog extends StatefulWidget {
  const _ExportPrivacyDialog();

  @override
  State<_ExportPrivacyDialog> createState() => _ExportPrivacyDialogState();
}

class _ExportPrivacyDialogState extends State<_ExportPrivacyDialog> {
  bool _redact = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.sessionExportPrivacy),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.sessionExportPrivacyNotice),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.sessionExportRedact),
            value: _redact,
            onChanged: (value) => setState(() => _redact = value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(context).pop((save: false, redact: _redact)),
          child: Text(l10n.sessionExportCopy),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop((save: true, redact: _redact)),
          child: Text(l10n.sessionExportSave),
        ),
      ],
    );
  }
}

class _SessionSummarySheet extends StatelessWidget {
  const _SessionSummarySheet({
    required this.session,
    required this.summary,
    required this.onOpenChart,
  });

  final DriveSession session;
  final Future<DriveSessionSummary> summary;
  final VoidCallback onOpenChart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final numbers = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = 2;
    return FractionallySizedBox(
      heightFactor: 0.8,
      child: SafeArea(
        top: false,
        child: FutureBuilder<DriveSessionSummary>(
          future: summary,
          builder: (context, snapshot) {
            final data = snapshot.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                Text(
                  l10n.sessionSummary,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(label: Text(_sourceLabel(l10n, session))),
                ),
                if (session.adapterName case final adapter?) Text(adapter),
                if (data != null) ...[
                  Text(
                    '${l10n.tripDuration} · ${_formatDuration(data.duration, locale)}',
                  ),
                  Text(l10n.samplesRecorded(data.totalSamples)),
                  Text(l10n.sessionUsableSamples(data.usableSamples)),
                  if (data.usableSamples > 0) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.tonalIcon(
                        key: const ValueKey<String>('summary-view-chart'),
                        onPressed: onOpenChart,
                        icon: const Icon(Icons.show_chart),
                        label: Text(l10n.viewChart),
                      ),
                    ),
                  ],
                  const Divider(),
                  if (data.signals.isEmpty) Text(l10n.sessionNoUsableSamples),
                  for (final signal in data.signals)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        DashboardWidgetCatalog.signalName(
                          l10n,
                          signal.signalId,
                        ),
                      ),
                      subtitle: Text(
                        l10n.sessionSignalStats(
                          numbers.format(signal.min),
                          numbers.format(signal.average),
                          numbers.format(signal.max),
                          signal.unit,
                        ),
                      ),
                      trailing: Text(numbers.format(signal.count)),
                    ),
                ] else if (snapshot.hasError)
                  Text(l10n.sessionSummaryFailed)
                else
                  const Center(child: CircularProgressIndicator()),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _sourceLabel(AppLocalizations l10n, DriveSession session) =>
    switch (session.sourceLabel) {
      'obd' => l10n.recordingSourceObd,
      'simulator' => l10n.recordingSourceSimulator,
      _ => l10n.recordingSourceUnknown,
    };

String _formatDuration(Duration duration, String locale) {
  final number = NumberFormat('00', locale);
  return [
    duration.inHours,
    duration.inMinutes.remainder(60),
    duration.inSeconds.remainder(60),
  ].map(number.format).join(':');
}
