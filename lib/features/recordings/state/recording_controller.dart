import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/data/export/session_export_formatter.dart';
import 'package:obd_dashboard/domain/recording/recording_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

/// Coordinates drive-session recording, bounded batched SQLite persistence,
/// session listing, deletion, and CSV/JSON export.
class RecordingController extends ChangeNotifier {
  RecordingController(
    RecordingRepository Function() repositoryFactory,
    this._source, {
    this.flushBatchSize = 18,
    this.flushInterval = const Duration(seconds: 2),
  }) : _repositoryFactory = repositoryFactory;

  final RecordingRepository Function() _repositoryFactory;
  RecordingRepository? _cachedRepository;
  RecordingRepository get _repository =>
      _cachedRepository ??= _repositoryFactory();
  final TelemetrySource _source;
  final int flushBatchSize;
  final Duration flushInterval;

  final List<TelemetrySample> _buffer = <TelemetrySample>[];
  StreamSubscription<TelemetrySample>? _subscription;
  Timer? _flushTimer;
  Future<void> _writeTail = Future<void>.value();

  List<DriveSession> _sessions = const <DriveSession>[];
  DriveSession? _activeSession;
  int _liveSampleCount = 0;
  bool _isLoading = false;
  bool _isBusy = false;
  Object? _error;
  bool _disposed = false;

  List<DriveSession> get sessions => List<DriveSession>.unmodifiable(_sessions);
  DriveSession? get activeSession => _activeSession;
  bool get isRecording => _activeSession != null;
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy;
  Object? get error => _error;
  int get liveSampleCount => _liveSampleCount;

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
      final loaded = await _repository.listSessions();
      if (_disposed) return;
      _sessions = loaded;
      _error = null;
    } on Object catch (error) {
      if (!_disposed) _error = error;
    } finally {
      _isLoading = false;
      _notifySafely();
    }
  }

  Future<bool> startRecording() async {
    if (_disposed || _isBusy || isRecording) return false;
    _isBusy = true;
    _error = null;
    _notifySafely();
    try {
      final session = await _repository.startSession();
      if (_disposed) {
        await _repository.endSession(session.id);
        return false;
      }
      _activeSession = session;
      _liveSampleCount = 0;
      _buffer.clear();
      _subscription = _source.samples.listen(_enqueueSample);
      _flushTimer = Timer.periodic(flushInterval, (_) => unawaited(flush()));
      await _reloadSessionsQuietly();
      return true;
    } on Object catch (error) {
      if (!_disposed) _error = error;
      return false;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  void _enqueueSample(TelemetrySample sample) {
    if (_disposed || !isRecording) return;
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

  Future<void> flush() async {
    final sessionId = _activeSession?.id;
    if (sessionId == null || _buffer.isEmpty) return;
    final batch = List<TelemetrySample>.of(_buffer, growable: false);
    _buffer.clear();
    final operation = _writeTail.then((_) async {
      try {
        await _repository.appendSamples(sessionId, batch);
        if (!_disposed) _error = null;
      } on Object catch (error) {
        if (!_disposed) _error = error;
        rethrow;
      }
    });
    _writeTail = operation.then<void>((_) {}, onError: (_, __) {});
    try {
      await operation;
      await _reloadSessionsQuietly();
    } on Object catch (_) {
      // Exposed via controller.error.
    }
    _notifySafely();
  }

  Future<bool> stopRecording() async {
    if (_disposed || _isBusy || !isRecording) return false;
    _isBusy = true;
    _notifySafely();
    final session = _activeSession!;
    try {
      _flushTimer?.cancel();
      _flushTimer = null;
      await _subscription?.cancel();
      _subscription = null;
      await flush();
      await _writeTail;
      await _repository.endSession(session.id);
      if (_disposed) return false;
      _activeSession = null;
      _liveSampleCount = 0;
      await _reloadSessionsQuietly();
      return true;
    } on Object catch (error) {
      if (!_disposed) _error = error;
      return false;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  Future<void> deleteSession(String sessionId) async {
    if (_disposed || _activeSession?.id == sessionId) return;
    try {
      await _repository.deleteSession(sessionId);
      await _reloadSessionsQuietly();
    } on Object catch (error) {
      if (!_disposed) _error = error;
    }
    _notifySafely();
  }

  Future<String> exportSessionCsv(DriveSession session) async {
    final samples = await _repository.listSamples(session.id);
    return SessionExportFormatter.toCsv(session, samples);
  }

  Future<String> exportSessionJson(DriveSession session) async {
    final samples = await _repository.listSamples(session.id);
    return SessionExportFormatter.toJsonString(session, samples);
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
