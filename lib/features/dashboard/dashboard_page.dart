import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = AppDependencies.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        dependencies.connectionController,
        dependencies.telemetryController,
      ]),
      builder: (context, _) {
        final telemetry = dependencies.telemetryController;
        final connection = dependencies.connectionController;
        final l10n = AppLocalizations.of(context);
        final snapshot = telemetry.snapshot;
        final locale = Localizations.localeOf(context).toLanguageTag();

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900 ? 4 : 2;
            return RefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  _DashboardHeader(
                    isConnected: connection.isReady,
                    lastUpdated: telemetry.lastUpdated,
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: constraints.maxWidth >= 900 ? 1.45 : 1.25,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: <Widget>[
                      TelemetryCard(
                        definition: SignalCatalog.engineRpm,
                        sample: snapshot[SignalCatalog.engineRpm.id],
                        label: l10n.engineRpm,
                        formatter: (value) =>
                            NumberFormat.decimalPattern(locale).format(value),
                        icon: Icons.speed,
                      ),
                      TelemetryCard(
                        definition: SignalCatalog.vehicleSpeed,
                        sample: snapshot[SignalCatalog.vehicleSpeed.id],
                        label: l10n.vehicleSpeed,
                        formatter: (value) =>
                            NumberFormat.decimalPattern(locale).format(value),
                        icon: Icons.directions_car_filled,
                      ),
                      TelemetryCard(
                        definition: SignalCatalog.coolantTemperature,
                        sample: snapshot[SignalCatalog.coolantTemperature.id],
                        label: l10n.coolantTemperature,
                        formatter: (value) =>
                            NumberFormat.decimalPattern(locale).format(value),
                        icon: Icons.thermostat,
                        warningAt: 105,
                      ),
                      TelemetryCard(
                        definition: SignalCatalog.engineLoad,
                        sample: snapshot[SignalCatalog.engineLoad.id],
                        label: l10n.engineLoad,
                        formatter: (value) =>
                            NumberFormat.decimalPattern(locale).format(value),
                        icon: Icons.battery_charging_full,
                      ),
                      TelemetryCard(
                        definition: SignalCatalog.intakeAirTemperature,
                        sample: snapshot[SignalCatalog.intakeAirTemperature.id],
                        label: l10n.intakeAirTemperature,
                        formatter: (value) =>
                            NumberFormat.decimalPattern(locale).format(value),
                        icon: Icons.air,
                      ),
                      TelemetryCard(
                        definition: SignalCatalog.batteryVoltage,
                        sample: snapshot[SignalCatalog.batteryVoltage.id],
                        label: l10n.batteryVoltage,
                        formatter: (value) =>
                            NumberFormat('0.0', locale).format(value),
                        icon: Icons.electrical_services,
                      ),
                      const NavigationSummaryCard(),
                      const TripSummaryCard(),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.isConnected, this.lastUpdated});

  final bool isConnected;
  final DateTime? lastUpdated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final updated = lastUpdated == null
        ? l10n.dataUnavailable
        : MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(lastUpdated!));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Icon(
              isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: isConnected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isConnected ? l10n.connected : l10n.disconnected,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    '${l10n.lastUpdated}: $updated',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Chip(
              label: Text(l10n.simulatorAdapter),
              avatar: const Icon(Icons.developer_board, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class TelemetryCard extends StatelessWidget {
  const TelemetryCard({
    required this.definition,
    required this.sample,
    required this.label,
    required this.formatter,
    required this.icon,
    this.warningAt,
    super.key,
  });

  final SignalDefinition definition;
  final TelemetrySample? sample;
  final String label;
  final String Function(double value) formatter;
  final IconData icon;
  final double? warningAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isWarning =
        warningAt != null &&
        sample?.value != null &&
        sample!.value! >= warningAt!;
    final value = sample?.value == null ? '--' : formatter(sample!.value!);
    final qualityLabel = switch (sample?.quality) {
      SignalQuality.stale => l10n.dataStale,
      SignalQuality.unsupported => l10n.unsupported,
      SignalQuality.timeout ||
      SignalQuality.decodeError ||
      SignalQuality.outOfRange => l10n.dataUnavailable,
      _ => null,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  icon,
                  color: isWarning
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                const Spacer(),
                if (qualityLabel != null)
                  Text(
                    qualityLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(label, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isWarning ? theme.colorScheme.error : null,
              ),
            ),
            Text(definition.unit, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class NavigationSummaryCard extends StatelessWidget {
  const NavigationSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.navigation, color: theme.colorScheme.tertiary),
            const Spacer(),
            Text(l10n.navigation, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(l10n.navigationUnavailable, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(l10n.providerNotConfigured, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class TripSummaryCard extends StatelessWidget {
  const TripSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.analytics_outlined, color: theme.colorScheme.secondary),
            const Spacer(),
            Text(l10n.tripSummary, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(l10n.samplesRecorded(0), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(l10n.recordingNotStarted, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
