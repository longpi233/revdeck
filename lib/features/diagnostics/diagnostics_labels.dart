import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

String diagnosticsStatusText(
  AppLocalizations l10n,
  DiagnosticsReadStatus status,
  int count,
) => switch (status) {
  DiagnosticsReadStatus.disconnected => l10n.diagnosticsConnect,
  DiagnosticsReadStatus.unsupported => l10n.diagnosticsUnsupported,
  DiagnosticsReadStatus.idle => l10n.diagnosticsNotRead,
  DiagnosticsReadStatus.reading => l10n.diagnosticsReading,
  DiagnosticsReadStatus.empty => l10n.diagnosticsEmpty,
  DiagnosticsReadStatus.loaded => l10n.diagnosticsCodeCount(count),
  DiagnosticsReadStatus.error => l10n.diagnosticsReadError,
};

String dtcClearBlockText(AppLocalizations l10n, DtcClearBlockReason reason) =>
    switch (reason) {
      DtcClearBlockReason.confirmations => l10n.clearDtcConfirmationsRequired,
      DtcClearBlockReason.drivingLocked => l10n.clearDtcDrivingLocked,
      DtcClearBlockReason.moving => l10n.clearDtcMoving,
      DtcClearBlockReason.speedUnavailable => l10n.clearDtcSpeedUnavailable,
      DtcClearBlockReason.recordingActive => l10n.clearDtcRecordingActive,
      DtcClearBlockReason.unsupported => l10n.clearDtcDisabled,
      DtcClearBlockReason.disconnected => l10n.clearDtcConnect,
      DtcClearBlockReason.busy => l10n.clearDtcBusy,
      DtcClearBlockReason.auditUnavailable => l10n.diagnosticsAuditUnavailable,
    };
