import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/data/export/session_export_formatter.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/recording/recording_summary.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Coordinates drive-session recording, bounded batched SQLite persistence,
/// session listing, deletion, and CSV/JSON export.
class RecordingController extends ChangeNotifier {
  RecordingController(
    RecordingRepository Function() repositoryFactory,
    this._source, {
    this.flushBatchSize = 18,
    this.flushInterval = const Duration(seconds: 2),
    this.maxBufferedSamples = 1000,
  }) : _repositoryFactory = repositoryFactory,
       _desiredSource = _source {
    if (flushBatchSize <= 0) {
      throw ArgumentError.value(flushBatchSize, 'flushBatchSize');
    }
    if (maxBufferedSamples <= 0) {
      throw ArgumentError.value(maxBufferedSamples, 'maxBufferedSamples');
    }
  }

  final RecordingRepository Function() _repositoryFactory;
  RecordingRepository? _cachedRepository;
  RecordingRepository get _repository =>
      _cachedRepository ??= _repositoryFactory();
  TelemetrySource _source;
  TelemetrySource _desiredSource;
  Future<bool>? _pendingStart;
  Future<bool>? _activeStop;
  final int flushBatchSize;
  final Duration flushInterval;
  final int maxBufferedSamples;

  final List<TelemetrySample> _buffer = <TelemetrySample>[];
  StreamSubscription<TelemetrySample>? _subscription;
  Timer? _flushTimer;
  Future<void>? _activeFlush;

  List<DriveSession> _sessions = const <DriveSession>[];
  DriveSession? _activeSession;
  Set<String> _selectedSignalIds = <String>{};
  int _liveSampleCount = 0;
  int _droppedSampleCount = 0;
  bool _lastFlushFailed = false;
  bool _isLoading = false;
  bool _isBusy = false;
  Object? _error;
  bool _disposed = false;

  List<DriveSession> get sessions => List<DriveSession>.unmodifiable(_sessions);
  DriveSession? get activeSession => _activeSession;
  Set<String> get selectedSignalIds =>
      Set<String>.unmodifiable(_selectedSignalIds);
  bool get recordAllSignals => _selectedSignalIds.isEmpty;
  bool isSignalSelected(String signalId) =>
      _selectedSignalIds.isEmpty || _selectedSignalIds.contains(signalId);
  bool get isRecording => _activeSession != null;
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy;
  Object? get error => _error;
  int get liveSampleCount => _liveSampleCount;
  int get droppedSampleCount => _droppedSampleCount;
  bool get hasWriteFailure => _lastFlushFailed || _droppedSampleCount > 0;

  void selectAllSignals() {
    if (_disposed || isRecording || _selectedSignalIds.isEmpty) return;
    _selectedSignalIds = <String>{};
    _notifySafely();
  }

  void setSelectedSignalIds(Set<String> signalIds) {
    if (_disposed || isRecording) return;
    _selectedSignalIds = Set<String>.from(signalIds);
    _notifySafely();
  }

  void toggleSignalSelection(
    String signalId,
    Iterable<String> availableSignalIds,
  ) {
    if (_disposed || isRecording) return;
    final available = availableSignalIds.toSet();
    final next = _selectedSignalIds.isEmpty
        ? Set<String>.from(available)
        : Set<String>.from(_selectedSignalIds);
    if (next.contains(signalId)) {
      if (next.length <= 1) return;
      next.remove(signalId);
    } else {
      next.add(signalId);
    }
    _selectedSignalIds =
        available.isNotEmpty && next.containsAll(available) ? <String>{} : next;
    _notifySafely();
  }

  /// Adds one or more signal IDs to the custom recording list.
  void addRecordedSignals(Iterable<String> signalIds) {
    if (_disposed || isRecording) return;
    final next = Set<String>.from(_selectedSignalIds);
    for (final id in signalIds) {
      final trimmed = id.trim();
      if (trimmed.isNotEmpty) next.add(trimmed);
    }
    if (next.length == _selectedSignalIds.length) return;
    _selectedSignalIds = next;
    _notifySafely();
  }

  /// Removes [signalId] from the custom recording list. If the list becomes
  /// empty, recording reverts to capturing all available signals.
  void removeRecordedSignal(String signalId) {
    if (_disposed || isRecording || _selectedSignalIds.isEmpty) return;
    final next = Set<String>.from(_selectedSignalIds)..remove(signalId);
    _selectedSignalIds = next;
    _notifySafely();
  }

  RecordingSnapshot get snapshot => RecordingSnapshot(
    isRecording: isRecording,
    activeSessionId: _activeSession?.id,
    startedAt: _activeSession?.startedAt,
    sampleCount: _liveSampleCount,
  );

  void _notifySafely() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadSessions() async {
    if (_disposed || _isLoading) return;
    _isLoading = true;
    _notifySafely();
    try {
      await _pendingStart;
      if (_disposed) return;
      await _repository.recoverInterruptedSessions(
        activeSessionId: _activeSession?.id,
      );
      final loaded = await _repository.listSessions();
      if (_disposed) return;
      _sessions = loaded;
      if (!isRecording && !hasWriteFailure) _error = null;
    } on Object catch (error) {
      if (!_disposed) _error = error;
    } finally {
      _isLoading = false;
      _notifySafely();
    }
  }

  Future<bool> startRecording() async {
    if (_disposed || _isBusy || _isLoading || isRecording) return false;
    _isBusy = true;
    _error = null;
    final start = _pendingStart = Future<bool>.microtask(
      _performStartRecording,
    );
    _notifySafely();
    try {
      return await start;
    } finally {
      _pendingStart = null;
      _isBusy = false;
      _notifySafely();
    }
  }

  Future<bool> _performStartRecording() async {
    try {
      await _reloadSessionsQuietly();
      if (_disposed) return false;
      final source = _source;
      final obd = source is ObdTelemetrySource ? source : null;
      final adapter = obd?.adapterInfo;
      final banner = adapter?.adapterBanner.trim();
      final session = await _repository.startSession(
        sourceLabel: (obd?.source ?? SignalSource.simulator).name,
        adapterName: banner == null || banner.isEmpty
            ? adapter?.detectedProtocol
            : banner,
      );
      if (_disposed) {
        await _repository.endSession(session.id);
        return false;
      }
      if (!identical(source, _source)) {
        // A replacement arrived while SQLite was creating the session.
        await _repository.deleteSession(session.id);
        return false;
      }
      _activeSession = session;
      _sessions = [session, ..._sessions];
      _liveSampleCount = 0;
      _droppedSampleCount = 0;
      _lastFlushFailed = false;
      _buffer.clear();
      _startCapture();
      return true;
    } on Object catch (error) {
      if (!_disposed) _error = error;
      return false;
    }
  }

  void _startCapture() {
    _subscription = _source.samples.listen(_enqueueSample);
    _flushTimer = Timer.periodic(flushInterval, (_) => unawaited(flush()));
  }

  void _enqueueSample(TelemetrySample sample) {
    if (_disposed || !isRecording) return;
    if (_selectedSignalIds.isNotEmpty &&
        !_selectedSignalIds.contains(sample.signalId)) {
      return;
    }
    if (_buffer.length >= maxBufferedSamples) {
      _droppedSampleCount++;
      _error = StateError(
        'Recording buffer limit reached ($maxBufferedSamples samples)',
      );
      unawaited(flush());
      _notifySafely();
      return;
    }
    final sanitized = sample.value != null && !sample.value!.isFinite
        ? sample.copyWith(value: null)
        : sample;
    _buffer.add(sanitized);
    _liveSampleCount++;
    if (_buffer.length >= flushBatchSize) {
      unawaited(flush());
    } else {
      _notifySafely();
    }
  }

  Future<void> flush() {
    final active = _activeFlush;
    if (active != null) return active;
    final sessionId = _activeSession?.id;
    if (_disposed || sessionId == null || _buffer.isEmpty) {
      return Future.value();
    }
    return _activeFlush = Future<void>.microtask(() => _flushBatch(sessionId))
        .whenComplete(() {
          _activeFlush = null;
          _notifySafely();
        });
  }

  Future<void> _flushBatch(String sessionId) async {
    if (_disposed) return;
    final batch = List<TelemetrySample>.of(_buffer, growable: false);
    try {
      await _repository.appendSamples(sessionId, batch);
      _buffer.removeRange(0, batch.length);
      _lastFlushFailed = false;
      if (!_disposed && _droppedSampleCount == 0 && _buffer.isEmpty) {
        _error = null;
      }
      await _reloadSessionsQuietly();
    } on Object catch (error) {
      _lastFlushFailed = true;
      if (!_disposed) _error = error;
    }
  }

  Future<bool> stopRecording({bool discardOnFailure = false}) async {
    if (_disposed || !isRecording) return false;
    final inFlight = _activeStop;
    if (inFlight != null) return inFlight;
    if (_isBusy) return false;
    final future = _performStopRecording(discardOnFailure: discardOnFailure);
    _activeStop = future;
    try {
      return await future;
    } finally {
      if (identical(_activeStop, future)) _activeStop = null;
    }
  }

  Future<bool> _performStopRecording({required bool discardOnFailure}) async {
    _isBusy = true;
    _notifySafely();
    final session = _activeSession!;
    var endSessionFailed = false;
    try {
      _flushTimer?.cancel();
      _flushTimer = null;
      await _activeFlush;
      await flush();
      var flushFailed = _lastFlushFailed || _buffer.isNotEmpty;
      if (flushFailed && _error == null) {
        _error = StateError('Unpersisted recording samples remain');
      }
      if (flushFailed && !discardOnFailure) {
        // Retain capture subscription, buffered samples, and active session so
        // no samples are lost during a failed flush and stop can be retried.
        return false;
      }
      await _subscription?.cancel();
      _subscription = null;
      if (_buffer.isNotEmpty) {
        await flush();
        flushFailed = _lastFlushFailed || _buffer.isNotEmpty;
        if (flushFailed && _error == null) {
          _error = StateError('Unpersisted recording samples remain');
        }
        if (flushFailed && !discardOnFailure) {
          return false;
        }
      }
      try {
        await _repository.endSession(session.id);
      } on Object catch (error) {
        endSessionFailed = true;
        if (!_disposed) _error = error;
      }
      if (endSessionFailed && !discardOnFailure) {
        // Keep the session open in controller state so stopRecording can retry
        // persisting endSession instead of stranding an unclosed DB session.
        return false;
      }
      if (_disposed) return false;
      final hadDroppedSamples = _droppedSampleCount > 0;
      _activeSession = null;
      _liveSampleCount = 0;
      _buffer.clear();
      _source = _desiredSource;
      await _reloadSessionsQuietly();
      return !flushFailed && !endSessionFailed && !hadDroppedSamples;
    } on Object catch (error) {
      if (!_disposed) _error = error;
      return false;
    } finally {
      if (!_disposed && isRecording) {
        if (_subscription == null) {
          _startCapture();
        } else {
          _flushTimer ??= Timer.periodic(
            flushInterval,
            (_) => unawaited(flush()),
          );
        }
      }
      _isBusy = false;
      _notifySafely();
    }
  }

  /// Safely stops any active recording before binding a replacement
  /// [TelemetrySource], preventing source switches from dropping pending rows.
  /// Always converges to the latest requested source even when rapid switches
  /// overlap an in-flight stop.
  Future<bool> updateSource(TelemetrySource nextSource) async {
    if (_disposed) return false;
    _desiredSource = nextSource;
    if (!isRecording) {
      if (!identical(_source, _desiredSource)) {
        _source = _desiredSource;
      }
      return true;
    }
    final finalized = await stopRecording();
    if (_disposed) return false;
    if (!finalized && isRecording) {
      return false;
    }
    _source = _desiredSource;
    return true;
  }

  Future<void> deleteSession(String sessionId) async {
    if (_disposed || _activeSession?.id == sessionId) return;
    await _deleteSessions(() => _repository.deleteSession(sessionId));
  }

  Future<void> deleteSessionsOlderThan(Duration maxAge) => _deleteSessions(
    () => _repository.deleteSessionsOlderThan(
      maxAge,
      activeSessionId: _activeSession?.id,
    ),
  );

  Future<void> deleteSimulatorSessions() => _deleteSessions(
    () => _repository.deleteSimulatorSessions(
      activeSessionId: _activeSession?.id,
    ),
  );

  Future<void> _deleteSessions(Future<void> Function() delete) async {
    if (_disposed) return;
    try {
      await delete();
      await _reloadSessionsQuietly();
    } on Object catch (error) {
      if (!_disposed) _error = error;
    }
    _notifySafely();
  }

  Future<List<TelemetrySample>> _samplesWithPending(String sessionId) async {
    final persisted = await _repository.listSamples(sessionId);
    if (_activeSession?.id != sessionId || _buffer.isEmpty) {
      return persisted;
    }
    final seenSequences = <int>{for (final sample in persisted) sample.sequence};
    final merged = <TelemetrySample>[
      ...persisted,
      for (final pending in _buffer)
        if (seenSequences.add(pending.sequence)) pending,
    ]..sort((a, b) {
      final ts = a.timestamp.compareTo(b.timestamp);
      return ts != 0 ? ts : a.sequence.compareTo(b.sequence);
    });
    return List<TelemetrySample>.unmodifiable(merged);
  }

  Future<List<TelemetrySample>> listSamples(String sessionId) =>
      _samplesWithPending(sessionId);

  Future<DriveSessionSummary> summarizeSession(DriveSession session) async {
    final samples = await _samplesWithPending(session.id);
    return DriveSessionSummary.fromSamples(
      session,
      samples,
      asOf: _activeSession?.id == session.id ? DateTime.now() : null,
    );
  }

  Future<String> exportSessionCsv(
    DriveSession session, {
    bool redactSensitive = true,
  }) async {
    final samples = await _samplesWithPending(session.id);
    return SessionExportFormatter.toCsv(
      session,
      samples,
      redactSensitive: redactSensitive,
    );
  }

  Future<String> exportSessionJson(
    DriveSession session, {
    bool redactSensitive = true,
  }) async {
    final samples = await _samplesWithPending(session.id);
    return SessionExportFormatter.toJsonString(
      session.copyWith(sampleCount: samples.length),
      samples,
      redactSensitive: redactSensitive,
    );
  }

  Future<void> _reloadSessionsQuietly() async {
    try {
      final loaded = await _repository.listSessions();
      if (!_disposed) _sessions = loaded;
    } on Object catch (_) {
      // Keep previous list if transient refresh fails.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _flushTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
