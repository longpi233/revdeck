import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final telemetry = ref.watch(telemetryControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final l10n = AppLocalizations.of(context);
    final snapshot = telemetry.snapshot;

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
                    formatter: (value) => value.toStringAsFixed(0),
                    icon: Icons.speed,
                  ),
                  TelemetryCard(
                    definition: SignalCatalog.vehicleSpeed,
                    sample: snapshot[SignalCatalog.vehicleSpeed.id],
                    label: l10n.vehicleSpeed,
                    formatter: (value) => value.toStringAsFixed(0),
                    icon: Icons.directions_car_filled,
                  ),
                  TelemetryCard(
                    definition: SignalCatalog.coolantTemperature,
                    sample: snapshot[SignalCatalog.coolantTemperature.id],
                    label: l10n.coolantTemperature,
                    formatter: (value) => value.toStringAsFixed(1),
                    icon: Icons.thermostat,
                    warningAt: 105,
                  ),
                  TelemetryCard(
                    definition: SignalCatalog.engineLoad,
                    sample: snapshot[SignalCatalog.engineLoad.id],
                    label: l10n.engineLoad,
                    formatter: (value) => value.toStringAsFixed(1),
                    icon: Icons.battery_charging_full,
                  ),
                  TelemetryCard(
                    definition: SignalCatalog.intakeAirTemperature,
                    sample: snapshot[SignalCatalog.intakeAirTemperature.id],
                    label: l10n.intakeAirTemperature,
                    formatter: (value) => value.toStringAsFixed(1),
                    icon: Icons.air,
                  ),
                  TelemetryCard(
                    definition: SignalCatalog.batteryVoltage,
                    sample: snapshot[SignalCatalog.batteryVoltage.id],
                    label: l10n.batteryVoltage,
                    formatter: (value) => value.toStringAsFixed(1),
                    icon: Icons.electrical_services,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.navigation_outlined),
                  title: Text(l10n.navigationPreview),
                  subtitle: Text(l10n.navigationPreviewBody),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.connectionNotImplemented)),
                  ),
                ),
              ),
            ],
          ),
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
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 28,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                isConnected ? Icons.link : Icons.developer_mode,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isConnected ? l10n.connectionReady : l10n.simulatorAdapter,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lastUpdated == null
                        ? l10n.waitingForTelemetry
                        : '${l10n.lastUpdated}: ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(lastUpdated!))}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Icon(
              isConnected ? Icons.check_circle : Icons.circle_outlined,
              color: isConnected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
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
  final String Function(double) formatter;
  final IconData icon;
  final double? warningAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = sample?.value;
    final isWarning = value != null && warningAt != null && value >= warningAt!;
    final color = isWarning
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const Spacer(),
            Text(
              value == null ? '--' : formatter(value),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              sample?.unit ?? definition.unit,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
