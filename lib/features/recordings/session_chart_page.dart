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

          final usable = (snapshot.data ?? const <TelemetrySample>[])
              .where((s) => s.isUsable && s.value != null && s.value!.isFinite)
              .toList(growable: false);
          if (usable.isEmpty) {
            return Center(child: Text(l10n.sessionNoUsableSamples));
          }

          final bySignal = <String, List<TelemetrySample>>{};
          var minMs = usable.first.timestamp.millisecondsSinceEpoch;
          var maxMs = minMs;
          for (final sample in usable) {
            final ms = sample.timestamp.millisecondsSinceEpoch;
            if (ms < minMs) minMs = ms;
            if (ms > maxMs) maxMs = ms;
            bySignal
                .putIfAbsent(sample.signalId, () => <TelemetrySample>[])
                .add(sample);
          }
          for (final list in bySignal.values) {
            list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          }

          final signalIds = bySignal.keys.toList(growable: false);
          if (!_initializedSelection) {
            _initializedSelection = true;
            _selectedSignals.add(signalIds.first);
          }
          final activeSignals = signalIds
              .where(_selectedSignals.contains)
              .toList(growable: false);
          final visibleWidth = 1.0 / _zoom;
          final clampedPan = _panStart
              .clamp(0.0, math.max(0.0, 1.0 - visibleWidth))
              .toDouble();
          final panEnd = (clampedPan + visibleWidth).clamp(0.0, 1.0);
          final totalMs = math.max(1000, maxMs - minMs);
          final windowStartMs = minMs + (clampedPan * totalMs).round();
          final windowEndMs = minMs + (panEnd * totalMs).round();

          final seriesList = activeSignals
              .map(
                (id) => _ChartSeriesData(
                  signalId: id,
                  label: DashboardWidgetCatalog.signalName(l10n, id),
                  unit:
                      bySignal[id]!.first.unit.isNotEmpty
                          ? bySignal[id]!.first.unit
                          : (SignalCatalog.byId(id)?.unit ?? ''),
                  color: _colorForSignal(id, signalIds),
                  samples: bySignal[id]!,
                ),
              )
              .toList(growable: false);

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
                    final nearest = _nearestSample(series.samples, inspectMs);
                    final formatted = nearest?.value == null
                        ? '--'
                        : '${nearest!.value!.toStringAsFixed(1)} ${series.unit}'
                              .trim();
                    return Text(
                      '${series.label}: $formatted',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: series.color,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  },
                ),
          ];

          Future<void> openSignalPicker() async {
            final defs = signalIds
                .map(
                  (id) =>
                      SignalCatalog.byId(id) ??
                      SignalDefinition(
                        id: id,
                        labelKey: id,
                        unit: bySignal[id]!.first.unit,
                        updateGroup: 'custom',
                      ),
                )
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

          Widget buildChip(String id) => FilterChip(
            selected: _selectedSignals.contains(id),
            avatar: CircleAvatar(
              radius: 6,
              backgroundColor: _colorForSignal(id, signalIds),
            ),
            label: Text(DashboardWidgetCatalog.signalName(l10n, id)),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedSignals.add(id);
                } else if (_selectedSignals.length > 1) {
                  _selectedSignals.remove(id);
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
                            for (final id in signalIds) buildChip(id),
                            if (signalIds.length > 1)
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
                        for (final id in signalIds)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: buildChip(id),
                          ),
                        if (signalIds.length > 1)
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

class _ChartSeriesData {
  const _ChartSeriesData({
    required this.signalId,
    required this.label,
    required this.unit,
    required this.color,
    required this.samples,
  });

  final String signalId;
  final String label;
  final String unit;
  final Color color;
  final List<TelemetrySample> samples;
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
    double singleMin = 0;
    double singleMax = 100;
    if (singleSeries != null) {
      final range = _seriesBounds(singleSeries.samples);
      singleMin = range.$1;
      singleMax = range.$2;
    }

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
      final bounds = _seriesBounds(series.samples);
      final minVal = bounds.$1;
      final spanVal = math.max(0.0001, bounds.$2 - bounds.$1);
      final visible = _visibleSubset(series.samples, windowStartMs, windowEndMs);
      final rawPoints = _bucketSamplePoints(
        visible: visible,
        plot: plot,
        windowStartMs: windowStartMs,
        spanMs: spanMs,
        minVal: minVal,
        spanVal: spanVal,
      );
      final points = _smoothInteriorPoints(rawPoints, plot);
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
        final nearest = _nearestSample(series.samples, inspectMs!);
        if (nearest?.value == null) continue;
        final bounds = _seriesBounds(series.samples);
        final spanVal = math.max(0.0001, bounds.$2 - bounds.$1);
        final xDotFrac =
            (nearest!.timestamp.millisecondsSinceEpoch - windowStartMs) / spanMs;
        final dotX = plot.left + plot.width * xDotFrac;
        final dotY =
            plot.bottom -
            plot.height *
                (((nearest.value! - bounds.$1) / spanVal).clamp(0.0, 1.0));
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

  static (double, double) _seriesBounds(List<TelemetrySample> samples) {
    var lo = samples.first.value!;
    var hi = lo;
    for (final s in samples) {
      final v = s.value!;
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    if ((hi - lo).abs() < 0.0001) {
      lo -= 1;
      hi += 1;
    }
    return (lo, hi);
  }

  static List<TelemetrySample> _visibleSubset(
    List<TelemetrySample> sorted,
    int windowStartMs,
    int windowEndMs,
  ) {
    if (sorted.length <= 2) return sorted;
    var firstIdx = 0;
    var lastIdx = sorted.length - 1;
    for (var i = 0; i < sorted.length; i++) {
      if (sorted[i].timestamp.millisecondsSinceEpoch >= windowStartMs) {
        firstIdx = math.max(0, i - 1);
        break;
      }
    }
    for (var i = sorted.length - 1; i >= firstIdx; i--) {
      if (sorted[i].timestamp.millisecondsSinceEpoch <= windowEndMs) {
        lastIdx = math.min(sorted.length - 1, i + 1);
        break;
      }
    }
    return sorted.sublist(firstIdx, lastIdx + 1);
  }

  /// Aggregates dense samples by time bucket to prevent staircase aliasing and
  /// ensure strictly increasing X coordinates for spline interpolation.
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
        final xFrac =
            (sample.timestamp.millisecondsSinceEpoch - windowStartMs) / spanMs;
        final x = plot.left + plot.width * xFrac;
        final yFrac = ((sample.value! - minVal) / spanVal).clamp(0.0, 1.0);
        final y = plot.bottom - plot.height * yFrac;
        if (raw.isNotEmpty && (x - raw.last.dx).abs() < 0.5) {
          raw[raw.length - 1] = Offset((raw.last.dx + x) / 2, (raw.last.dy + y) / 2);
        } else {
          raw.add(Offset(x, y));
        }
      }
      return raw;
    }

    final bucketSpan = visible.length / maxBuckets;
    for (var b = 0; b < maxBuckets; b++) {
      final start = (b * bucketSpan).floor();
      final end = math.min(visible.length, ((b + 1) * bucketSpan).ceil());
      if (end <= start) continue;
      var sumX = 0.0;
      var sumY = 0.0;
      for (var i = start; i < end; i++) {
        final sample = visible[i];
        final xFrac =
            (sample.timestamp.millisecondsSinceEpoch - windowStartMs) / spanMs;
        sumX += plot.left + plot.width * xFrac;
        final yFrac = ((sample.value! - minVal) / spanVal).clamp(0.0, 1.0);
        sumY += plot.bottom - plot.height * yFrac;
      }
      final count = end - start;
      final pt = Offset(sumX / count, sumY / count);
      if (raw.isEmpty || pt.dx > raw.last.dx + 0.25) {
        raw.add(pt);
      }
    }
    return raw;
  }

  /// Gently smooths quantized OBD steps with a 1-2-1 kernel on interior points
  /// while keeping the endpoints pinned.
  static List<Offset> _smoothInteriorPoints(List<Offset> points, Rect plot) {
    if (points.length < 4) return points;
    final smoothed = <Offset>[points.first];
    for (var i = 1; i < points.length - 1; i++) {
      final y = (points[i - 1].dy + 2 * points[i].dy + points[i + 1].dy) / 4;
      smoothed.add(
        Offset(points[i].dx, y.clamp(plot.top, plot.bottom).toDouble()),
      );
    }
    smoothed.add(points.last);
    return smoothed;
  }

  /// Monotone Cubic Hermite (Fritsch-Carlson) spline so curves are smooth
  /// without ever overshooting plateaus or signal bounds.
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

TelemetrySample? _nearestSample(List<TelemetrySample> sorted, int targetMs) {
  if (sorted.isEmpty) return null;
  var best = sorted.first;
  var bestDiff = (best.timestamp.millisecondsSinceEpoch - targetMs).abs();
  for (final sample in sorted) {
    final diff = (sample.timestamp.millisecondsSinceEpoch - targetMs).abs();
    if (diff < bestDiff) {
      bestDiff = diff;
      best = sample;
    }
  }
  return best;
}

String _formatElapsed(int elapsedMs) {
  final totalSeconds = math.max(0, (elapsedMs / 1000).round());
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
