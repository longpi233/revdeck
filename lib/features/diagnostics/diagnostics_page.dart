import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart' show AuditEvent;
import 'package:obd_dashboard/data/simulator/simulator_telemetry_source.dart';
import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/domain/diagnostics/dtc_catalog.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/elm_adapter_details.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_labels.dart';
import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(diagnosticsControllerProvider);
    final source = ref.watch(telemetrySourceProvider);
    final drivingModeLocked = ref.watch(
      appPreferencesControllerProvider.select(
        (prefs) => prefs.drivingModeLocked,
      ),
    );
    final speed = ref.watch(
      telemetryControllerProvider.select(
        (telemetry) => telemetry.vehicleSpeedKmh,
      ),
    );
    ref.watch(
      recordingControllerProvider.select(
        (recording) => recording.isRecording || recording.isBusy,
      ),
    );
    final blocked = controller.clearBlockReason(
      drivingModeLocked: drivingModeLocked,
      vehicleSpeedKmh: speed,
    );
    final isSimulated =
        source is SimulatorTelemetrySource ||
        (source is ObdTelemetrySource &&
            source.source == SignalSource.simulator);
    final adapterInfo = controller.adapterInfo;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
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
                if (isSimulated) Text(l10n.simulatorMode),
                if (adapterInfo != null) ElmAdapterDetails(info: adapterInfo),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: controller.canRead ? controller.readDtcs : null,
                  icon: const Icon(Icons.search),
                  label: Text(l10n.readDtc),
                ),
                if (controller.status == DiagnosticsReadStatus.reading ||
                    controller.isClearing)
                  const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    diagnosticsStatusText(
                      l10n,
                      controller.status,
                      controller.records.length,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: blocked == null
                      ? () => _confirmClear(context, ref, controller)
                      : null,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(l10n.clearDtc),
                ),
                if (blocked != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dtcClearBlockText(l10n, blocked),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (controller.persistError != null &&
            (controller.status == DiagnosticsReadStatus.loaded ||
                controller.status == DiagnosticsReadStatus.empty)) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_rounded,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              title: Text(
                l10n.diagnosticsSaveFailedWarning,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
        ],
        for (final record in controller.records) ...<Widget>[
          const SizedBox(height: 12),
          Card(child: _DtcTile(record: record)),
        ],
        const SizedBox(height: 12),
        _AuditHistory(
          events: controller.auditEvents,
          unavailable: controller.auditUnavailable,
        ),
      ],
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    WidgetRef ref,
    DiagnosticsController controller,
  ) async {
    final revision = controller.connectionRevision;
    final l10n = AppLocalizations.of(context);
    var stationary = false;
    var warning = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.clearDtc),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.clearDtcWarning),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.clearDtcConfirmStationary),
                value: stationary,
                onChanged: (value) =>
                    setState(() => stationary = value ?? false),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.clearDtcConfirmWarning),
                value: warning,
                onChanged: (value) => setState(() => warning = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: stationary && warning
                  ? () => Navigator.of(context).pop(true)
                  : null,
              child: Text(l10n.clearDtc),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.clearDtcs(
      confirmedStationary: stationary,
      confirmedWarning: warning,
      drivingModeLocked: ref
          .read(appPreferencesControllerProvider)
          .drivingModeLocked,
      vehicleSpeedKmh: ref.read(telemetryControllerProvider).vehicleSpeedKmh,
      expectedConnectionRevision: revision,
    );
  }
}

class _DtcTile extends StatelessWidget {
  const _DtcTile({required this.record});

  final DtcRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entry = DtcCatalog.describe(
      record.code,
      isChinese: Localizations.localeOf(context).languageCode == 'zh',
    );
    final status = switch (record.status) {
      'stored' => l10n.diagnosticsStored,
      'pending' => l10n.diagnosticsPending,
      'permanent' => l10n.diagnosticsPermanent,
      _ => record.status,
    };
    return ListTile(
      title: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(record.code),
          Chip(label: Text(status)),
        ],
      ),
      subtitle: Text(switch (entry) {
        DtcCatalogEntry(isListed: true) => [
          [entry.system, ?entry.subsystem].join(' · '),
          entry.description,
        ].join('\n'),
        DtcCatalogEntry() => entry.description,
        null => l10n.diagnosticsUnknownCode,
      }),
    );
  }
}

class _AuditHistory extends StatelessWidget {
  const _AuditHistory({required this.events, required this.unavailable});

  final List<AuditEvent> events;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.diagnosticsAuditHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (unavailable)
              ListTile(
                dense: true,
                title: Text(l10n.diagnosticsAuditUnavailable),
              )
            else if (events.isEmpty)
              ListTile(dense: true, title: Text(l10n.diagnosticsAuditEmpty)),
            for (final event in events) _auditTile(context, event),
          ],
        ),
      ),
    );
  }

  Widget _auditTile(BuildContext context, AuditEvent event) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final localTime = event.timestamp.toLocal();
    final timestamp =
        '${material.formatCompactDate(localTime)} '
        '${material.formatTimeOfDay(TimeOfDay.fromDateTime(localTime), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
    final details = _auditDetails(event.metadataJson);
    final outcome = switch (event.eventType) {
      DiagnosticsController.clearAttemptAuditAction =>
        l10n.diagnosticsAuditInterrupted,
      _ => switch (event.message) {
        'success' => l10n.diagnosticsAuditSuccess,
        'blocked' => l10n.diagnosticsAuditBlocked,
        _ => l10n.diagnosticsAuditFailed,
      },
    };
    final source = switch (details['source']) {
      'simulator' => l10n.simulatorMode,
      'obd' => 'OBD-II',
      _ => null,
    };
    final reason = switch (details['reason']) {
      'clearUnconfirmed' => l10n.diagnosticsAuditUnconfirmed,
      'refreshFailed' => l10n.diagnosticsAuditRefreshFailed,
      final String reason =>
        DtcClearBlockReason.values
            .where((value) => value.name == reason)
            .map((value) => dtcClearBlockText(l10n, value))
            .firstOrNull,
      _ => null,
    };
    final count = details['clearedCount'];
    return ListTile(
      dense: true,
      title: Text('$outcome · $timestamp'),
      subtitle: Text(
        [
          ?source,
          if (event.message == 'success')
            count is int
                ? l10n.diagnosticsAuditClearedCount(count)
                : l10n.diagnosticsAuditCountUnknown,
          ?reason,
        ].join(' · '),
      ),
    );
  }

  Map<String, dynamic> _auditDetails(String? json) {
    if (json == null) return const {};
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Old or malformed metadata can still be shown with its timestamp.
    }
    return const {};
  }
}
