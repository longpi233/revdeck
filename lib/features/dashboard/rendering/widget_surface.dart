import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/rendering/dashboard_widget_context.dart';

/// Shared Fluent/Material-3 surface container for dashboard widgets.
///
/// Communicates alerting and degraded data quality with explicit icons and
/// border contrast rather than relying on color alone.
class DashboardWidgetSurface extends StatelessWidget {
  const DashboardWidgetSurface({
    required this.child,
    this.color,
    this.alerting = false,
    this.qualityLabel,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final Color? color;
  final bool alerting;
  final String? qualityLabel;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
        );
        final shortest = math.min(size.width, size.height);
        final padding = shortest < 34
            ? 2.0
            : shortest < 64
            ? 5.0
            : 8.0;
        final showStatusIndicator =
            shortest >= 40 && (alerting || qualityLabel != null);

        final isDark = theme.brightness == Brightness.dark;
        final tintedBase = Color.alphaBlend(
          theme.colorScheme.primary.withAlpha(isDark ? 28 : 14),
          theme.colorScheme.surfaceContainerHigh,
        ).withAlpha(228);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: color ?? tintedBase,
            borderRadius: dashboardWidgetBorderRadiusForSize(size),
            border: Border.all(
              color: alerting
                  ? theme.colorScheme.error
                  : qualityLabel != null
                  ? theme.colorScheme.tertiary
                  : theme.colorScheme.primary.withAlpha(isDark ? 64 : 42),
              width: alerting ? 2 : 1,
            ),
            boxShadow: alerting
                ? <BoxShadow>[
                    BoxShadow(
                      color: theme.colorScheme.error.withAlpha(80),
                      blurRadius: 10,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          padding: EdgeInsets.all(padding),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              child,
              if (showStatusIndicator)
                Align(
                  alignment: Alignment.topRight,
                  child: IgnorePointer(
                    child: _StatusPill(
                      alerting: alerting,
                      qualityLabel: qualityLabel,
                      compact: size.width < 92,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );

    if (semanticLabel == null || semanticLabel!.isEmpty) return surface;
    return Semantics(
      container: true,
      readOnly: true,
      label: semanticLabel,
      child: ExcludeSemantics(child: surface),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.alerting,
    required this.qualityLabel,
    required this.compact,
  });

  final bool alerting;
  final String? qualityLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = alerting
        ? scheme.errorContainer.withAlpha(230)
        : scheme.tertiaryContainer.withAlpha(230);
    final foreground = alerting
        ? scheme.onErrorContainer
        : scheme.onTertiaryContainer;
    final icon = alerting
        ? Icons.warning_amber_rounded
        : Icons.signal_cellular_alt_1_bar_rounded;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 12, color: foreground),
            if (!compact && qualityLabel != null && !alerting) ...<Widget>[
              const SizedBox(width: 3),
              Text(
                qualityLabel!,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
