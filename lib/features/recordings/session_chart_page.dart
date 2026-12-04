import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_widget_catalog.dart';
import 'package:obd_dashboard/features/dashboard/widgets/signal_picker_sheet.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

/// Interactive multi-signal time-series chart for a recorded [DriveSession].
///
/// Supports pinch-to-zoom, horizontal drag panning, multi-signal selection
/// overlays, and tap-to-inspect value readout.
class SessionChartPage extends StatefulWidget {
  const SessionChartPage({
    required this.session,
    required this.samplesFuture,
    super.key,
  });

  final DriveSession session;
  final Future<List<TelemetrySample>> samplesFuture;

  @override
  State<SessionChartPage> createState() => _SessionChartPageState();
}

class _SessionChartPageState extends State<SessionChartPage> {
  static const List<Color> _seriesColors = <Color>[
    Color(0xFF4F7CFF),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFE11D48),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF84CC16),
  ];

  final Set<String> _selectedSignals = <String>{};
  bool _initializedSelection = false;
  List<TelemetrySample>? _cachedRawSamples;
  _PreparedChartData? _cachedChartData;
  double _zoom = 1.0;
  double _panStart = 0.0;
  double? _inspectFraction;
  Size _plotSize = Size.zero;

  double _gestureStartZoom = 1.0;
  double _gestureStartPan = 0.0;
  double _gestureStartFocalX = 0.0;

  static const double _leftMargin = 46.0;
  static const double _rightMargin = 10.0;

  void _zoomAroundCenter(double factor) {
    setState(() {
      final oldWidth = 1.0 / _zoom;
      final center = _panStart + oldWidth / 2;
      _zoom = (_zoom * factor).clamp(1.0, 40.0);
      final newWidth = 1.0 / _zoom;
      _panStart = (center - newWidth / 2).clamp(
        0.0,
        math.max(0.0, 1.0 - newWidth),
      );
      _inspectFraction = null;
    });
  }

  void _resetZoom() {
    setState(() {
      _zoom = 1.0;
      _panStart = 0.0;
      _inspectFraction = null;
    });
  }

  Color _colorForSignal(String signalId, List<String> allSignalIds) {
    final index = math.max(0, allSignalIds.indexOf(signalId));
    return _seriesColors[index % _seriesColors.length];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.yMd(locale).add_Hms();
    final viewport = MediaQuery.sizeOf(context);
    final isLandscape = viewport.width > viewport.height && viewport.width >= 560;
    final dateText = dateFormat.format(widget.session.startedAt.toLocal());

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isLandscape ? 44 : null,
        title: isLandscape
            ? Row(
                children: <Widget>[
                  Text(l10n.sessionChartTitle),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      dateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.sessionChartTitle),
                  Text(
                    dateText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('chart-zoom-out'),
            tooltip: l10n.chartZoomOut,
            onPressed: _zoom > 1.01 ? () => _zoomAroundCenter(1 / 1.6) : null,
            icon: const Icon(Icons.zoom_out),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '${_zoom.toStringAsFixed(1)}x',
                key: const ValueKey<String>('chart-zoom-label'),
                style: theme.textTheme.labelMedium,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey<String>('chart-zoom-in'),
            tooltip: l10n.chartZoomIn,
            onPressed: _zoom < 39.9 ? () => _zoomAroundCenter(1.6) : null,
            icon: const Icon(Icons.zoom_in),
          ),
          IconButton(
            key: const ValueKey<String>('chart-zoom-reset'),
            tooltip: l10n.chartResetZoom,
            onPressed: (_zoom > 1.01 || _inspectFraction != null)
                ? _resetZoom
                : null,
            icon: const Icon(Icons.fit_screen),
          ),
        ],
      ),
      body: FutureBuilder<List<TelemetrySample>>(
        future: widget.samplesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(l10n.sessionSummaryFailed));
          }

          final rawSamples = snapshot.data ?? const <TelemetrySample>[];
          if (!identical(_cachedRawSamples, rawSamples)) {
            _cachedRawSamples = rawSamples;
            _cachedChartData = _PreparedChartData.fromSamples(rawSamples);
          }
          final prepared = _cachedChartData!;
          if (prepared.series.isEmpty) {
            return Center(child: Text(l10n.sessionNoUsableSamples));
          }

          final seriesKeys = [for (final s in prepared.series) s.key];
          if (!_initializedSelection) {
            _initializedSelection = true;
            _selectedSignals.add(seriesKeys.first);
          }
          final minMs = prepared.minMs;
          final maxMs = prepared.maxMs;
          final visibleWidth = 1.0 / _zoom;
          final clampedPan = _panStart
              .clamp(0.0, math.max(0.0, 1.0 - visibleWidth))
              .toDouble();
          final panEnd = (clampedPan + visibleWidth).clamp(0.0, 1.0);
          final totalMs = math.max(1000, maxMs - minMs);
          final windowStartMs = minMs + (clampedPan * totalMs).round();
          final windowEndMs = minMs + (panEnd * totalMs).round();

          String displayLabel(_PreparedSeries entry) {
            final base = DashboardWidgetCatalog.signalName(l10n, entry.signalId);
            return entry.hasUnitConflict && entry.unit.isNotEmpty
                ? '$base (${entry.unit})'
                : base;
          }

          final seriesList = [
            for (final entry in prepared.series)
              if (_selectedSignals.contains(entry.key))
                _ChartSeriesData(
                  key: entry.key,
                  signalId: entry.signalId,
                  label: displayLabel(entry),
                  unit: entry.unit,
                  color: _colorForSignal(entry.key, seriesKeys),
                  usableSamples: entry.usableSamples,
                  segments: entry.segments,
                  outageTimestampsMs: entry.outageTimestampsMs,
                  minVal: entry.minVal,
                  maxVal: entry.maxVal,
                  gapThresholdMs: entry.gapThresholdMs,
                ),
          ];

          final inspectMs = _inspectFraction == null
              ? null
              : windowStartMs +
                    (_inspectFraction! * (windowEndMs - windowStartMs)).round();

          final timeRangeText = Text(
            '${_formatElapsed(windowStartMs - minMs)} – ${_formatElapsed(windowEndMs - minMs)}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          );

          final inspectedWidgets = <Widget>[
            if (inspectMs != null)
              for (final series in seriesList)
                Builder(
                  builder: (_) {
                    final nearest = _nearestFreshSample(series, inspectMs);
                    final formatted = nearest?.value == null
                        ? '--'
                        : '${nearest!.value!.toStringAsFixed(1)} ${series.unit}'
                              .trim();
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: series.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${series.label}: $formatted',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
          ];

          Future<void> openSignalPicker() async {
            final defs = prepared.series
                .map((entry) {
                  final baseDef = entry.hasUnitConflict
                      ? null
                      : SignalCatalog.byId(entry.key);
                  return baseDef ??
                      SignalDefinition(
                        id: entry.key,
                        labelKey: displayLabel(entry),
                        unit: entry.unit,
                        updateGroup: 'custom',
                      );
                })
                .toList(growable: false);
            final picked = await showMultiSignalPickerSheet(
              context: context,
              initialSelected: _selectedSignals,
              signals: defs,
            );
            if (picked != null && picked.isNotEmpty && mounted) {
              setState(() {
                _selectedSignals
                  ..clear()
                  ..addAll(picked);
              });
            }
          }

          Widget buildChip(_PreparedSeries entry) => FilterChip(
            selected: _selectedSignals.contains(entry.key),
            avatar: CircleAvatar(
              radius: 6,
              backgroundColor: _colorForSignal(entry.key, seriesKeys),
            ),
            label: Text(displayLabel(entry)),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedSignals.add(entry.key);
                } else if (_selectedSignals.length > 1) {
                  _selectedSignals.remove(entry.key);
                }
              });
            },
          );

          final chartCard = Card(
            child: LayoutBuilder(
              builder: (context, constraints) {
                _plotSize = constraints.biggest;
                if (seriesList.isEmpty) {
                  return Center(child: Text(l10n.chartNoData));
                }
                return GestureDetector(
                  key: const ValueKey<String>('session-chart-gesture'),
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (details) {
                    _gestureStartZoom = _zoom;
                    _gestureStartPan = clampedPan;
                    _gestureStartFocalX = details.localFocalPoint.dx;
                  },
                  onScaleUpdate: (details) {
                    final plotWidth = math.max(
                      1.0,
                      _plotSize.width - _leftMargin - _rightMargin,
                    );
                    final nextZoom = (_gestureStartZoom * details.scale).clamp(
                      1.0,
                      40.0,
                    );
                    final nextWidth = 1.0 / nextZoom;
                    final startWidth = 1.0 / _gestureStartZoom;
                    final focalStartFrac =
                        ((_gestureStartFocalX - _leftMargin) / plotWidth).clamp(
                          0.0,
                          1.0,
                        );
                    final anchorTime =
                        _gestureStartPan + focalStartFrac * startWidth;
                    final focalNowFrac =
                        ((details.localFocalPoint.dx - _leftMargin) / plotWidth)
                            .clamp(0.0, 1.0);
                    final nextPan = (anchorTime - focalNowFrac * nextWidth)
                        .clamp(0.0, math.max(0.0, 1.0 - nextWidth))
                        .toDouble();
                    setState(() {
                      _zoom = nextZoom;
                      _panStart = nextPan;
                    });
                  },
                  onTapUp: (details) {
                    final plotWidth = math.max(
                      1.0,
                      _plotSize.width - _leftMargin - _rightMargin,
                    );
                    final frac = ((details.localPosition.dx - _leftMargin) /
                            plotWidth)
                        .clamp(0.0, 1.0);
                    setState(() => _inspectFraction = frac);
                  },
                  child: CustomPaint(
                    painter: _SessionLineChartPainter(
                      seriesList: seriesList,
                      minMs: minMs,
                      windowStartMs: windowStartMs,
                      windowEndMs: windowEndMs,
                      inspectMs: inspectMs,
                      axisColor: theme.colorScheme.onSurfaceVariant,
                      surfaceColor: theme.colorScheme.surface,
                    ),
                    size: Size.infinite,
                  ),
                );
              },
            ),
          );

          if (isLandscape) {
            return SafeArea(
              top: false,
              child: Row(
                key: const ValueKey<String>('session-chart-landscape-row'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    width: 196,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
                      children: <Widget>[
                        timeRangeText,
                        if (inspectedWidgets.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 6),
                          ...inspectedWidgets,
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final entry in prepared.series)
                              buildChip(entry),
                            if (prepared.series.length > 1)
                              ActionChip(
                                avatar: const Icon(Icons.search, size: 16),
                                label: Text(l10n.addSignalAction),
                                onPressed: openSignalPicker,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 12, 12),
                      child: chartCard,
                    ),
                  ),
                ],
              ),
            );
          }

          return SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        for (final entry in prepared.series)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: buildChip(entry),
                          ),
                        if (prepared.series.length > 1)
                          ActionChip(
                            avatar: const Icon(Icons.search, size: 16),
                            label: Text(l10n.addSignalAction),
                            onPressed: openSignalPicker,
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      timeRangeText,
                      ...inspectedWidgets,
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    child: chartCard,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PreparedSeries {
  const _PreparedSeries({
    required this.key,
    required this.signalId,
    required this.unit,
    required this.hasUnitConflict,
    required this.usableSamples,
    required this.segments,
    required this.outageTimestampsMs,
    required this.minVal,
    required this.maxVal,
    required this.gapThresholdMs,
  });

  final String key;
  final String signalId;
  final String unit;
  final bool hasUnitConflict;
  final List<TelemetrySample> usableSamples;
  final List<List<TelemetrySample>> segments;
  final List<int> outageTimestampsMs;
  final double minVal;
  final double maxVal;
  final int gapThresholdMs;
}

class _PreparedChartData {
  const _PreparedChartData({
    required this.series,
    required this.minMs,
    required this.maxMs,
  });

  final List<_PreparedSeries> series;
  final int minMs;
  final int maxMs;

  static _PreparedChartData fromSamples(List<TelemetrySample> rawSamples) {
    if (rawSamples.isEmpty) {
      return const _PreparedChartData(series: <_PreparedSeries>[], minMs: 0, maxMs: 0);
    }
    final sorted = List<TelemetrySample>.of(rawSamples)
      ..sort((a, b) {
        final ts = a.timestamp.compareTo(b.timestamp);
        return ts != 0 ? ts : a.sequence.compareTo(b.sequence);
      });

    final unitsBySignal = <String, Set<String>>{};
    int? minMs;
    int? maxMs;
    for (final s in sorted) {
      if (!s.isUsable || s.value == null || !s.value!.isFinite) continue;
      final ms = s.timestamp.millisecondsSinceEpoch;
      minMs = minMs == null ? ms : math.min(minMs, ms);
      maxMs = maxMs == null ? ms : math.max(maxMs, ms);
      final unit = s.unit.isNotEmpty
          ? s.unit
          : (SignalCatalog.byId(s.signalId)?.unit ?? '');
      unitsBySignal.putIfAbsent(s.signalId, () => <String>{}).add(unit);
    }
    if (minMs == null || maxMs == null || unitsBySignal.isEmpty) {
      return const _PreparedChartData(series: <_PreparedSeries>[], minMs: 0, maxMs: 0);
    }

    final rawBuckets = <String, List<TelemetrySample>>{};
    final metaByKey = <String, (String signalId, String unit, bool conflict)>{};
    for (final s in sorted) {
      final unitSet = unitsBySignal[s.signalId];
      if (unitSet == null || unitSet.isEmpty) continue;
      final hasConflict = unitSet.length > 1;
      if (!hasConflict) {
        final key = s.signalId;
        metaByKey.putIfAbsent(key, () => (s.signalId, unitSet.first, false));
        rawBuckets.putIfAbsent(key, () => <TelemetrySample>[]).add(s);
      } else {
        final sampleUnit = s.unit.isNotEmpty
            ? s.unit
            : (SignalCatalog.byId(s.signalId)?.unit ?? '');
        if (s.isUsable && s.value != null && s.value!.isFinite) {
          final key = '${s.signalId}|$sampleUnit';
          metaByKey.putIfAbsent(key, () => (s.signalId, sampleUnit, true));
          rawBuckets.putIfAbsent(key, () => <TelemetrySample>[]).add(s);
        } else {
          // Propagate outage markers to matching unit bucket (or all buckets
          // when an outage sample carries no unit).
          for (final unit in unitSet) {
            if (sampleUnit.isEmpty || sampleUnit == unit) {
              final key = '${s.signalId}|$unit';
              metaByKey.putIfAbsent(key, () => (s.signalId, unit, true));
              rawBuckets.putIfAbsent(key, () => <TelemetrySample>[]).add(s);
            }
          }
        }
      }
    }

    final seriesList = <_PreparedSeries>[];
    for (final entry in rawBuckets.entries) {
      final meta = metaByKey[entry.key]!;
      final usable = <TelemetrySample>[];
      final outageMs = <int>[];
      var lo = double.infinity;
      var hi = double.negativeInfinity;
      for (final s in entry.value) {
        if (s.isUsable && s.value != null && s.value!.isFinite) {
          usable.add(s);
          final v = s.value!;
          if (v < lo) lo = v;
          if (v > hi) hi = v;
        } else {
          outageMs.add(s.timestamp.millisecondsSinceEpoch);
        }
      }
      if (usable.isEmpty) continue;
      if ((hi - lo).abs() < 0.0001) {
        lo -= 1;
        hi += 1;
      }

      final deltas = <int>[];
      for (var i = 1; i < usable.length; i++) {
        final d =
            usable[i].timestamp.millisecondsSinceEpoch -
            usable[i - 1].timestamp.millisecondsSinceEpoch;
        if (d > 0) deltas.add(d);
      }
      final gapThresholdMs = deltas.isEmpty
          ? 30000
          : (() {
              deltas.sort();
              final median = deltas[deltas.length ~/ 2];
              return math.max(10000, math.min(60000, median * 5));
            })();

      final segments = <List<TelemetrySample>>[];
      var current = <TelemetrySample>[];
      int? lastUsableMs;
      for (final s in entry.value) {
        if (!s.isUsable || s.value == null || !s.value!.isFinite) {
          if (current.isNotEmpty) {
            segments.add(List<TelemetrySample>.unmodifiable(current));
            current = <TelemetrySample>[];
          }
          lastUsableMs = null;
          continue;
        }
        final ms = s.timestamp.millisecondsSinceEpoch;
        if (lastUsableMs != null &&
            ms - lastUsableMs > gapThresholdMs &&
            current.isNotEmpty) {
          segments.add(List<TelemetrySample>.unmodifiable(current));
          current = <TelemetrySample>[];
        }
        current.add(s);
        lastUsableMs = ms;
      }
      if (current.isNotEmpty) {
        segments.add(List<TelemetrySample>.unmodifiable(current));
      }

      seriesList.add(
        _PreparedSeries(
          key: entry.key,
          signalId: meta.$1,
          unit: meta.$2,
          hasUnitConflict: meta.$3,
          usableSamples: List<TelemetrySample>.unmodifiable(usable),
          segments: List<List<TelemetrySample>>.unmodifiable(segments),
          outageTimestampsMs: List<int>.unmodifiable(outageMs),
          minVal: lo,
          maxVal: hi,
          gapThresholdMs: gapThresholdMs,
        ),
      );
    }

    return _PreparedChartData(
      series: List<_PreparedSeries>.unmodifiable(seriesList),
      minMs: minMs,
      maxMs: maxMs,
    );
  }
}

class _ChartSeriesData {
  const _ChartSeriesData({
    required this.key,
    required this.signalId,
    required this.label,
    required this.unit,
    required this.color,
    required this.usableSamples,
    required this.segments,
    required this.outageTimestampsMs,
    required this.minVal,
    required this.maxVal,
    required this.gapThresholdMs,
  });

  final String key;
  final String signalId;
  final String label;
  final String unit;
  final Color color;
  final List<TelemetrySample> usableSamples;
  final List<List<TelemetrySample>> segments;
  final List<int> outageTimestampsMs;
  final double minVal;
  final double maxVal;
  final int gapThresholdMs;
}

class _SessionLineChartPainter extends CustomPainter {
  const _SessionLineChartPainter({
    required this.seriesList,
    required this.minMs,
    required this.windowStartMs,
    required this.windowEndMs,
    required this.inspectMs,
    required this.axisColor,
    required this.surfaceColor,
  });

  final List<_ChartSeriesData> seriesList;
  final int minMs;
  final int windowStartMs;
  final int windowEndMs;
  final int? inspectMs;
  final Color axisColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const left = 46.0;
    const top = 14.0;
    const right = 10.0;
    const bottom = 26.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      math.max(left + 8, size.width - right),
      math.max(top + 8, size.height - bottom),
    );

    final axisPaint = Paint()
      ..color = axisColor.withAlpha(185)
      ..strokeWidth = 1.2;
    final gridPaint = Paint()
      ..color = axisColor.withAlpha(70)
      ..strokeWidth = 0.8;

    canvas.drawLine(plot.topLeft, plot.bottomLeft, axisPaint);
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axisPaint);

    final labelStyle = TextStyle(
      color: axisColor.withAlpha(220),
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    final singleSeries = seriesList.length == 1 ? seriesList.first : null;
    final double singleMin = singleSeries?.minVal ?? 0;
    final double singleMax = singleSeries?.maxVal ?? 100;

    // Horizontal Y grid & scale labels.
    for (var i = 0; i <= 4; i++) {
      final frac = i / 4;
      final y = plot.top + plot.height * frac;
      if (i < 4) {
        canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      }
      final labelText = singleSeries != null
          ? (singleMax - (singleMax - singleMin) * frac).toStringAsFixed(
              (singleMax - singleMin).abs() < 20 ? 1 : 0,
            )
          : '${(100 * (1 - frac)).round()}%';
      final tp = TextPainter(
        text: TextSpan(text: labelText, style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: left - 6);
      tp.paint(
        canvas,
        Offset(math.max(2, left - tp.width - 5), y - tp.height / 2),
      );
    }

    // Vertical X grid & elapsed time labels.
    final spanMs = math.max(1, windowEndMs - windowStartMs);
    for (var i = 0; i <= 4; i++) {
      final frac = i / 4;
      final x = plot.left + plot.width * frac;
      if (i > 0 && i < 4) {
        canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      }
      final elapsed = (windowStartMs - minMs) + (spanMs * frac).round();
      final tp = TextPainter(
        text: TextSpan(text: _formatElapsed(elapsed), style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final textX = (x - tp.width / 2)
          .clamp(plot.left, math.max(plot.left, plot.right - tp.width))
          .toDouble();
      tp.paint(canvas, Offset(textX, plot.bottom + 5));
    }

    canvas.save();
    canvas.clipRect(plot.inflate(2));
    for (final series in seriesList) {
      final minVal = series.minVal;
      final spanVal = math.max(0.0001, series.maxVal - minVal);
      for (final segment in series.segments) {
        final visible = _visibleSubset(segment, windowStartMs, windowEndMs);
        final points = _bucketSamplePoints(
          visible: visible,
          plot: plot,
          windowStartMs: windowStartMs,
          spanMs: spanMs,
          minVal: minVal,
          spanVal: spanVal,
        );
        if (points.isEmpty) continue;
        if (points.length == 1) {
          canvas.drawCircle(points.first, 3.5, Paint()..color = series.color);
          continue;
        }

        final path = _buildSmoothCurvePath(points);
        if (seriesList.length == 1) {
          final fillPath = Path.from(path)
            ..lineTo(points.last.dx, plot.bottom)
            ..lineTo(points.first.dx, plot.bottom)
            ..close();
          canvas.drawPath(
            fillPath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  series.color.withAlpha(64),
                  series.color.withAlpha(4),
                ],
              ).createShader(plot),
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = series.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    if (inspectMs != null) {
      final xFrac = ((inspectMs! - windowStartMs) / spanMs).clamp(0.0, 1.0);
      final crosshairX = plot.left + plot.width * xFrac;
      canvas.drawLine(
        Offset(crosshairX, plot.top),
        Offset(crosshairX, plot.bottom),
        Paint()
          ..color = axisColor.withAlpha(200)
          ..strokeWidth = 1.2,
      );
      for (final series in seriesList) {
        final nearest = _nearestFreshSample(series, inspectMs!);
        if (nearest?.value == null) continue;
        final spanVal = math.max(0.0001, series.maxVal - series.minVal);
        final xDotFrac =
            (nearest!.timestamp.millisecondsSinceEpoch - windowStartMs) / spanMs;
        final dotX = plot.left + plot.width * xDotFrac;
        final dotY =
            plot.bottom -
            plot.height *
                (((nearest.value! - series.minVal) / spanVal).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(dotX, dotY), 5, Paint()..color = series.color);
        canvas.drawCircle(
          Offset(dotX, dotY),
          2.5,
          Paint()..color = surfaceColor,
        );
      }
    }
    canvas.restore();
  }

  static List<TelemetrySample> _visibleSubset(
    List<TelemetrySample> sorted,
    int windowStartMs,
    int windowEndMs,
  ) {
    if (sorted.isEmpty) return const <TelemetrySample>[];
    if (sorted.last.timestamp.millisecondsSinceEpoch < windowStartMs ||
        sorted.first.timestamp.millisecondsSinceEpoch > windowEndMs) {
      return const <TelemetrySample>[];
    }
    if (sorted.length <= 2) return sorted;

    var lo = 0;
    var hi = sorted.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sorted[mid].timestamp.millisecondsSinceEpoch < windowStartMs) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    final firstIdx = math.max(0, lo - 1);

    lo = firstIdx;
    hi = sorted.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (sorted[mid].timestamp.millisecondsSinceEpoch > windowEndMs) {
        hi = mid - 1;
      } else {
        lo = mid;
      }
    }
    final lastIdx = math.min(sorted.length - 1, lo + 1);
    return sorted.sublist(firstIdx, lastIdx + 1);
  }

  static Offset _sampleOffset(
    TelemetrySample sample, {
    required Rect plot,
    required int windowStartMs,
    required int spanMs,
    required double minVal,
    required double spanVal,
  }) {
    final xFrac =
        (sample.timestamp.millisecondsSinceEpoch - windowStartMs) / spanMs;
    final x = plot.left + plot.width * xFrac;
    final yFrac = ((sample.value! - minVal) / spanVal).clamp(0.0, 1.0);
    final y = plot.bottom - plot.height * yFrac;
    return Offset(x, y);
  }

  /// Aggregates dense samples using disjoint half-open time buckets while
  /// pinning endpoints and preserving sparse extrema.
  static List<Offset> _bucketSamplePoints({
    required List<TelemetrySample> visible,
    required Rect plot,
    required int windowStartMs,
    required int spanMs,
    required double minVal,
    required double spanVal,
  }) {
    if (visible.isEmpty) return const <Offset>[];
    final maxBuckets = math.max(80, (plot.width / 3).round());
    final raw = <Offset>[];
    if (visible.length <= maxBuckets) {
      for (final sample in visible) {
        final pt = _sampleOffset(
          sample,
          plot: plot,
          windowStartMs: windowStartMs,
          spanMs: spanMs,
          minVal: minVal,
          spanVal: spanVal,
        );
        if (raw.isNotEmpty && (pt.dx - raw.last.dx).abs() < 0.5) {
          raw[raw.length - 1] = Offset(
            (raw.last.dx + pt.dx) / 2,
            (raw.last.dy + pt.dy) / 2,
          );
        } else {
          raw.add(pt);
        }
      }
      return raw;
    }

    raw.add(
      _sampleOffset(
        visible.first,
        plot: plot,
        windowStartMs: windowStartMs,
        spanMs: spanMs,
        minVal: minVal,
        spanVal: spanVal,
      ),
    );
    for (var b = 1; b < maxBuckets - 1; b++) {
      final start = (b * visible.length) ~/ maxBuckets;
      final end = ((b + 1) * visible.length) ~/ maxBuckets;
      if (end <= start) continue;
      var sumX = 0.0;
      var sumY = 0.0;
      for (var i = start; i < end; i++) {
        final pt = _sampleOffset(
          visible[i],
          plot: plot,
          windowStartMs: windowStartMs,
          spanMs: spanMs,
          minVal: minVal,
          spanVal: spanVal,
        );
        sumX += pt.dx;
        sumY += pt.dy;
      }
      final count = end - start;
      final pt = Offset(sumX / count, sumY / count);
      if (pt.dx > raw.last.dx + 0.25) {
        raw.add(pt);
      }
    }
    final lastPt = _sampleOffset(
      visible.last,
      plot: plot,
      windowStartMs: windowStartMs,
      spanMs: spanMs,
      minVal: minVal,
      spanVal: spanVal,
    );
    if (lastPt.dx > raw.last.dx + 0.001) {
      raw.add(lastPt);
    }
    return raw;
  }

  /// Monotone Cubic Hermite (Fritsch-Carlson) spline so curves are smooth
  /// without ever overshooting plateaus or halving real peaks.
  static Path _buildSmoothCurvePath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    final n = points.length;
    if (n == 2) {
      path.lineTo(points[1].dx, points[1].dy);
      return path;
    }

    final dx = List<double>.filled(n - 1, 0);
    final m = List<double>.filled(n - 1, 0);
    for (var i = 0; i < n - 1; i++) {
      final deltaX = points[i + 1].dx - points[i].dx;
      dx[i] = deltaX;
      m[i] = deltaX > 0.0001
          ? (points[i + 1].dy - points[i].dy) / deltaX
          : 0.0;
    }

    final d = List<double>.filled(n, 0);
    d[0] = m[0];
    d[n - 1] = m[n - 2];
    for (var i = 1; i < n - 1; i++) {
      if (m[i - 1] * m[i] <= 0) {
        d[i] = 0;
      } else {
        final w1 = 2 * dx[i] + dx[i - 1];
        final w2 = dx[i] + 2 * dx[i - 1];
        d[i] = (w1 + w2) / (w1 / m[i - 1] + w2 / m[i]);
      }
    }

    for (var i = 0; i < n - 1; i++) {
      final segDx = dx[i];
      if (segDx <= 0.0001) {
        path.lineTo(points[i + 1].dx, points[i + 1].dy);
        continue;
      }
      final third = segDx / 3;
      path.cubicTo(
        points[i].dx + third,
        points[i].dy + d[i] * third,
        points[i + 1].dx - third,
        points[i + 1].dy - d[i + 1] * third,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _SessionLineChartPainter oldDelegate) =>
      oldDelegate.seriesList != seriesList ||
      oldDelegate.windowStartMs != windowStartMs ||
      oldDelegate.windowEndMs != windowEndMs ||
      oldDelegate.inspectMs != inspectMs ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.surfaceColor != surfaceColor;
}

TelemetrySample? _nearestFreshSample(_ChartSeriesData series, int targetMs) {
  final sorted = series.usableSamples;
  if (sorted.isEmpty) return null;
  var lo = 0;
  var hi = sorted.length - 1;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (sorted[mid].timestamp.millisecondsSinceEpoch < targetMs) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  final candidates = <TelemetrySample>[
    sorted[lo],
    if (lo > 0) sorted[lo - 1],
  ]..sort(
      (a, b) => (a.timestamp.millisecondsSinceEpoch - targetMs).abs().compareTo(
        (b.timestamp.millisecondsSinceEpoch - targetMs).abs(),
      ),
    );
  final halfGap = series.gapThresholdMs / 2;
  for (final candidate in candidates) {
    final ms = candidate.timestamp.millisecondsSinceEpoch;
    if ((ms - targetMs).abs() > halfGap) continue;
    if (_hasOutageBetween(series.outageTimestampsMs, ms, targetMs)) continue;
    return candidate;
  }
  return null;
}

bool _hasOutageBetween(List<int> outageMs, int a, int b) {
  if (outageMs.isEmpty || a == b) return false;
  final loBound = math.min(a, b);
  final hiBound = math.max(a, b);
  var lo = 0;
  var hi = outageMs.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (outageMs[mid] < loBound) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo < outageMs.length && outageMs[lo] <= hiBound;
}

String _formatElapsed(int elapsedMs) {
  final totalSeconds = math.max(0, (elapsedMs / 1000).round());
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
