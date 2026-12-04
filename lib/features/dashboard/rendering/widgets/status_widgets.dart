import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';
import 'package:obd_dashboard/features/dashboard/rendering/widget_surface.dart';
import 'package:obd_dashboard/features/diagnostics/diagnostics_labels.dart';
import 'package:obd_dashboard/features/diagnostics/state/diagnostics_controller.dart';

class StatusBadgeWidget extends StatelessWidget {
  const StatusBadgeWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = contextData.sampleFor('value');
    final isUsable = sample != null && sample.isUsable;
    final value = sample?.value;
    final warningAt = contextData.settingDoubleOrNull('statusWarningAt');
    final criticalAt = contextData.settingDoubleOrNull('statusCriticalAt');

    final bool isCritical =
        isUsable && criticalAt != null && value != null && value >= criticalAt;
    final bool isWarning =
        isUsable &&
        !isCritical &&
        warningAt != null &&
        value != null &&
        value >= warningAt;

    final color = isCritical
        ? theme.colorScheme.error
        : isWarning
        ? theme.colorScheme.tertiary
        : isUsable
        ? DashboardWidgetCatalog.parseHexColor(
            contextData.item.style['accent'],
            theme.colorScheme.primary,
          )
        : theme.colorScheme.outline;

    final normalText =
        (contextData.item.settings['statusNormalText'] as String?)
                ?.trim()
                .isNotEmpty ==
            true
        ? (contextData.item.settings['statusNormalText'] as String).trim()
        : contextData.l10n.connected;
    final warningText =
        (contextData.item.settings['statusWarningText'] as String?)
                ?.trim()
                .isNotEmpty ==
            true
        ? (contextData.item.settings['statusWarningText'] as String).trim()
        : contextData.l10n.previewWarning;
    final criticalText =
        (contextData.item.settings['statusCriticalText'] as String?)
                ?.trim()
                .isNotEmpty ==
            true
        ? (contextData.item.settings['statusCriticalText'] as String).trim()
        : contextData.l10n.previewCritical;

    final statusText = sample == null
        ? contextData.l10n.waitingForTelemetry
        : contextData.qualityBadgeFor(sample) ??
              (isCritical
                  ? criticalText
                  : isWarning
                  ? warningText
                  : normalText);

    return DashboardWidgetSurface(
      alerting: isCritical,
      semanticLabel: '${contextData.labelFor(fallback: 'Status')}, $statusText',
      child: Row(
        children: <Widget>[
          Icon(
            isCritical
                ? Icons.error_outline
                : isWarning
                ? Icons.warning_amber_rounded
                : isUsable
                ? Icons.check_circle_outline
                : Icons.schedule_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          if (contextData.showName)
            Expanded(
              child: Text(
                contextData.labelFor(fallback: 'Status'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            )
          else
            const Spacer(),
          if (contextData.showValue)
            Flexible(
              child: Text(
                statusText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: color),
              ),
            ),
        ],
      ),
    );
  }
}

class NavigationSummaryWidget extends StatelessWidget {
  const NavigationSummaryWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = contextData.labelFor(fallback: contextData.l10n.navigation);
    final body = contextData.l10n.navigationUnavailable;

    return DashboardWidgetSurface(
      semanticLabel: '$title, $body',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (contextData.showName)
            Row(
              children: <Widget>[
                Icon(
                  Icons.navigation_outlined,
                  color: theme.colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TripSummaryWidget extends StatelessWidget {
  const TripSummaryWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recording = contextData.recording;
    final title = contextData.labelFor(fallback: contextData.l10n.tripSummary);
    final status = recording.isRecording
        ? '${contextData.l10n.recordingActive} · ${contextData.l10n.samplesRecorded(recording.sampleCount)}'
        : contextData.l10n.recordingNotStarted;

    return DashboardWidgetSurface(
      semanticLabel: '$title, $status',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (contextData.showName)
            Row(
              children: <Widget>[
                Icon(
                  recording.isRecording
                      ? Icons.fiber_manual_record
                      : Icons.route_outlined,
                  color: recording.isRecording
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                status,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget buildLiveDtcSummary(BuildContext context, DashboardWidgetContext data) {
  return Consumer(
    builder: (context, ref, _) {
      final (status, count) = ref.watch(
        diagnosticsControllerProvider.select(
          (controller) => (controller.status, controller.records.length),
        ),
      );
      return DtcSummaryWidget(contextData: data, status: status, count: count);
    },
  );
}

class DtcSummaryWidget extends StatelessWidget {
  const DtcSummaryWidget({
    required this.contextData,
    this.status = DiagnosticsReadStatus.idle,
    this.count = 0,
    super.key,
  });

  final DashboardWidgetContext contextData;
  final DiagnosticsReadStatus status;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = contextData.labelFor(fallback: contextData.l10n.diagnostics);
    final body = diagnosticsStatusText(contextData.l10n, status, count);

    return DashboardWidgetSurface(
      semanticLabel: '$title, $body',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (contextData.showName)
            Row(
              children: <Widget>[
                Icon(
                  Icons.car_repair_outlined,
                  color: theme.colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TextLabelWidget extends StatelessWidget {
  const TextLabelWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text =
        (contextData.item.settings['text'] as String?)?.trim().isNotEmpty ==
            true
        ? (contextData.item.settings['text'] as String).trim()
        : contextData.labelFor();
    final accent = DashboardWidgetCatalog.parseHexColor(
      contextData.item.style['accent'],
      theme.colorScheme.onSurface,
    );

    return DashboardWidgetSurface(
      semanticLabel: text,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(color: accent),
          ),
        ),
      ),
    );
  }
}

class UnknownDashboardWidget extends StatelessWidget {
  const UnknownDashboardWidget({required this.contextData, super.key});

  final DashboardWidgetContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = DashboardWidgetCatalog.widgetName(
      contextData.l10n,
      contextData.item.type,
    );
    return DashboardWidgetSurface(
      color: theme.colorScheme.errorContainer.withAlpha(180),
      semanticLabel: '${contextData.l10n.unsupported}: $name',
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.extension_off_outlined,
              size: 16,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
