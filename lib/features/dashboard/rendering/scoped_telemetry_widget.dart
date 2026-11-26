import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preview_telemetry.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_registry.dart';
import 'package:obd_dashboard/features/dashboard/state/telemetry_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Renders a single [DashboardItem] while subscribing ONLY to the specific
/// telemetry signals bound by that item (and its composite children).
///
/// Static widgets (`text_label`, `spacer`, `navigation_summary`, etc.) do not
/// listen to telemetry streams at all; updating `engine_rpm` will NEVER rebuild
/// a `vehicle_speed` gauge or a static label.
class ScopedTelemetryWidget extends StatelessWidget {
  const ScopedTelemetryWidget({
    required this.item,
    required this.telemetry,
    required this.l10n,
    required this.registry,
    this.recording = const RecordingSnapshot(),
    this.previewTelemetry,
    super.key,
  });

  final DashboardItem item;
  final TelemetryController telemetry;
  final AppLocalizations l10n;
  final DashboardWidgetRegistry registry;
  final RecordingSnapshot recording;
  final EditorPreviewTelemetry? previewTelemetry;

  Set<String> _collectBoundSignals(DashboardItem node) {
    final ids = <String>{};
    for (final entry in node.bindings.entries) {
      final target = entry.value;
      if (target.isEmpty ||
          target.startsWith(r'$parent.') ||
          target == 'navigation' ||
          target == 'recording' ||
          target == 'diagnostics') {
        continue;
      }
      ids.add(target);
    }
    final slots = node.settings['slots'];
    if (slots is Map) {
      for (final slotValue in slots.values) {
        if (slotValue is Map) {
          final target = slotValue['binding'];
          if (target is String &&
              target.isNotEmpty &&
              !target.startsWith(r'$parent.')) {
            ids.add(target);
          }
        }
      }
    }
    for (final child in node.children) {
      ids.addAll(_collectBoundSignals(child));
    }
    return ids;
  }

  @override
  Widget build(BuildContext context) {
    final preview = previewTelemetry;
    if (preview != null) {
      return registry.build(
        context,
        DashboardWidgetContext(
          item: item,
          telemetry: preview.snapshot,
          historyFor: preview.historyFor,
          l10n: l10n,
          recording: recording,
        ),
      );
    }

    final boundSignals = _collectBoundSignals(item);
    if (boundSignals.isEmpty) {
      return registry.build(
        context,
        DashboardWidgetContext(
          item: item,
          telemetry: const TelemetrySnapshot(<String, TelemetrySample>{}),
          historyFor: (_) => const <double>[],
          l10n: l10n,
          recording: recording,
        ),
      );
    }

    final needsHistory =
        item.type == 'sparkline' ||
        item.children.any((child) => child.type == 'sparkline');
    final listenables = <Listenable>[
      for (final signalId in boundSignals) telemetry.sampleListenable(signalId),
      if (needsHistory)
        for (final signalId in boundSignals)
          telemetry.historyListenable(signalId),
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final scopedSamples = <String, TelemetrySample>{};
        for (final signalId in boundSignals) {
          final sample = telemetry.latestFor(signalId);
          if (sample != null) scopedSamples[signalId] = sample;
        }
        return registry.build(
          context,
          DashboardWidgetContext(
            item: item,
            telemetry: TelemetrySnapshot(scopedSamples),
            historyFor: telemetry.history,
            l10n: l10n,
            recording: recording,
          ),
        );
      },
    );
  }
}
