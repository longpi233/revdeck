import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/data/database/app_database.dart'
    show AppDatabase, AuditEvent;
import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/connections/connection_controller.dart';

enum DiagnosticsReadStatus {
  disconnected,
  unsupported,
  idle,
  reading,
  empty,
  loaded,
  error,
}

enum DtcClearBlockReason {
  confirmations,
  drivingLocked,
  moving,
  speedUnavailable,
  recordingActive,
  unsupported,
  disconnected,
  busy,
  auditUnavailable,
}

class DiagnosticsController extends ChangeNotifier {
  DiagnosticsController(
    TelemetrySource source,
    this._connection, {
    required Future<void> Function(List<DtcRecord>) persist,
    AppDatabase? auditDatabase,
    SignalSource? auditSource,
    bool Function()? isDrivingModeLocked,
    double? Function()? latestVehicleSpeedKmh,
    bool Function()? isDriveRecordingActive,
  }) : _source = source,
       _persist = persist,
       _auditDatabase = auditDatabase,
       _auditSource = auditSource,
       _isDrivingModeLocked = isDrivingModeLocked,
       _latestVehicleSpeedKmh = latestVehicleSpeedKmh,
       _isDriveRecordingActive = isDriveRecordingActive,
       _wasReady = _connection.isReady {
    _status = _initialStatus;
    _connection.addListener(_connectionChanged);
    _initialAuditLoad = _refreshAuditEvents();
  }

  static const clearAuditAction = 'dtc_clear';
  static const clearAttemptAuditAction = 'dtc_clear_attempt';

  final TelemetrySource _source;
  final ConnectionController _connection;
  final Future<void> Function(List<DtcRecord>) _persist;
  final AppDatabase? _auditDatabase;
  final SignalSource? _auditSource;
  final bool Function()? _isDrivingModeLocked;
  final double? Function()? _latestVehicleSpeedKmh;
  final bool Function()? _isDriveRecordingActive;
  late final Future<bool> _initialAuditLoad;
  List<AuditEvent> _auditEvents = const [];
  bool _auditUnavailable = false;
  bool _clearing = false;
  late DiagnosticsReadStatus _status;
  List<DtcRecord> _records = const [];
  Object? _error;
  Object? _persistError;
  int _generation = 0;
  int _connectionRevision = 0;
  bool _disposed = false;
  bool _wasReady;

  DiagnosticsReadStatus get status => _status;
  List<DtcRecord> get records => _records;
  Object? get error => _error;
  Object? get persistError => _persistError;
  List<AuditEvent> get auditEvents => _auditEvents;
  bool get auditUnavailable => _auditUnavailable;
  bool get isClearing => _clearing;
  int get connectionRevision => _connectionRevision;
  bool get canRead =>
      !_disposed &&
      _source is DtcReadableTelemetrySource &&
      _connection.isReady &&
      !_clearing &&
      _status != DiagnosticsReadStatus.reading;

  static bool _isMoving(double? speed) =>
      speed != null &&
      (!speed.isFinite || speed < 0 || speed > maxDtcClearSpeedKmh);

  DtcClearBlockReason? clearBlockReason({
    required bool drivingModeLocked,
    required double? vehicleSpeedKmh,
  }) {
    if (_disposed || !_connection.isReady) {
      return DtcClearBlockReason.disconnected;
    }
    if (drivingModeLocked) return DtcClearBlockReason.drivingLocked;
    if (_isDriveRecordingActive?.call() ?? false) {
      return DtcClearBlockReason.recordingActive;
    }
    if (_isMoving(vehicleSpeedKmh)) return DtcClearBlockReason.moving;
    if (_source is! DtcClearableTelemetrySource) {
      return DtcClearBlockReason.unsupported;
    }
    if (_clearing || _status == DiagnosticsReadStatus.reading) {
      return DtcClearBlockReason.busy;
    }
    if (_auditDatabase == null) {
      return DtcClearBlockReason.auditUnavailable;
    }
    return null;
  }

  ElmAdapterInfo? get adapterInfo {
    final source = _source;
    return _connection.isReady && source is ObdTelemetrySource
        ? source.adapterInfo
        : null;
  }

  DiagnosticsReadStatus get _initialStatus =>
      _source is! DtcReadableTelemetrySource
      ? DiagnosticsReadStatus.unsupported
      : _connection.isReady
      ? DiagnosticsReadStatus.idle
      : DiagnosticsReadStatus.disconnected;

  void _connectionChanged() {
    if (_disposed || _source is! DtcReadableTelemetrySource) return;
    final ready = _connection.isReady;
    if (ready == _wasReady) return;
    _wasReady = ready;
    _generation++;
    _connectionRevision++;
    _records = const [];
    _persistError = null;
    final failedRead =
        _status == DiagnosticsReadStatus.reading &&
        _connection.status == ConnectionStatus.failed;
    _error = failedRead ? _connection.lastError : null;
    _status = failedRead ? DiagnosticsReadStatus.error : _initialStatus;
    notifyListeners();
  }

  Future<bool> clearDtcs({
    required bool confirmedStationary,
    required bool confirmedWarning,
    required bool drivingModeLocked,
    required double? vehicleSpeedKmh,
    int? expectedConnectionRevision,
  }) async {
    final source = _source;
    final revision = expectedConnectionRevision ?? _connectionRevision;
    DtcClearBlockReason? safetyBlock([double? speedAtSend]) {
      if (!confirmedStationary || !confirmedWarning) {
        return DtcClearBlockReason.confirmations;
      }
      if (_disposed ||
          !_connection.isReady ||
          revision != _connectionRevision) {
        return DtcClearBlockReason.disconnected;
      }
      if (drivingModeLocked || (_isDrivingModeLocked?.call() ?? false)) {
        return DtcClearBlockReason.drivingLocked;
      }
      if (_isDriveRecordingActive?.call() ?? false) {
        return DtcClearBlockReason.recordingActive;
      }
      if (_isMoving(vehicleSpeedKmh) ||
          _isMoving(_latestVehicleSpeedKmh?.call()) ||
          _isMoving(speedAtSend)) {
        return DtcClearBlockReason.moving;
      }
      return null;
    }

    final blocked =
        safetyBlock() ??
        clearBlockReason(
          drivingModeLocked: drivingModeLocked,
          vehicleSpeedKmh: vehicleSpeedKmh,
        );
    if (blocked != null || source is! DtcClearableTelemetrySource) {
      await _recordClear(
        'blocked',
        reason: (blocked ?? DtcClearBlockReason.unsupported).name,
        clearedCount: 0,
      );
      return false;
    }

    final generation = ++_generation;
    bool current() => !_disposed && generation == _generation;
    final previous = switch (_status) {
      DiagnosticsReadStatus.loaded ||
      DiagnosticsReadStatus.empty => _clearableKeys(_records),
      _ => null,
    };
    _clearing = true;
    notifyListeners();
    try {
      if (!await _initialAuditLoad && !await _refreshAuditEvents()) {
        return false;
      }
      void checkSafety([double? speedAtSend]) {
        final reason = safetyBlock(speedAtSend);
        if (reason != null) throw reason;
      }

      int? attemptId;
      try {
        checkSafety();
        attemptId = await _appendClearAudit(
          'requested',
          action: clearAttemptAuditAction,
        );
        if (attemptId == null) return false;
        checkSafety();
        await source.clearDtcs(userConfirmed: true, beforeSend: checkSafety);
      } on DtcClearBlockReason catch (reason) {
        await _recordClear(
          'blocked',
          attemptId: attemptId,
          reason: reason.name,
          clearedCount: 0,
        );
        return false;
      } on DtcClearSpeedFailure catch (failure) {
        final reason = failure == DtcClearSpeedFailure.moving
            ? DtcClearBlockReason.moving
            : DtcClearBlockReason.speedUnavailable;
        await _recordClear(
          'blocked',
          attemptId: attemptId,
          reason: reason.name,
          clearedCount: 0,
        );
        return false;
      } on Object {
        await _recordClear(
          'failed',
          attemptId: attemptId,
          reason: 'clearUnconfirmed',
        );
        return false;
      }

      int? clearedCount;
      String? reason;
      try {
        if (!current()) throw StateError('Diagnostic session changed');
        _records = const [];
        final records = await source.readDtcs();
        if (!current()) throw StateError('Diagnostic session changed');
        clearedCount = previous?.difference(_clearableKeys(records)).length;
        _setRecords(records);
        await _persist(records);
      } on Object catch (error) {
        reason = 'refreshFailed';
        if (current()) {
          _error = error;
          _status = DiagnosticsReadStatus.error;
        }
      }
      await _recordClear(
        'success',
        attemptId: attemptId,
        reason: reason,
        clearedCount: clearedCount,
      );
      return true;
    } finally {
      _clearing = false;
      if (!_disposed) notifyListeners();
    }
  }

  static Set<(String, String)> _clearableKeys(List<DtcRecord> records) => {
    for (final record in records)
      if (record.status == 'stored' || record.status == 'pending')
        (record.code, record.status),
  };

  Future<void> _recordClear(
    String outcome, {
    int? attemptId,
    String? reason,
    int? clearedCount,
  }) async {
    await _initialAuditLoad;
    final id = await _appendClearAudit(
      outcome,
      action: clearAuditAction,
      attemptId: attemptId,
      reason: reason,
      clearedCount: clearedCount,
    );
    if (id != null) await _refreshAuditEvents();
  }

  Future<int?> _appendClearAudit(
    String outcome, {
    required String action,
    int? attemptId,
    String? reason,
    int? clearedCount,
  }) async {
    final database = _auditDatabase;
    if (database == null) return null;
    try {
      final source = _source;
      return await database.recordAuditEvent(
        eventType: action,
        message: outcome,
        metadata: {
          'outcome': outcome,
          'source':
              (_auditSource ??
                      (source is ObdTelemetrySource ? source.source : null))
                  ?.name ??
              'unknown',
          'clearedCount': clearedCount,
          if (attemptId != null) 'attemptId': attemptId,
          if (reason != null) 'reason': reason,
        },
      );
    } on Object {
      _auditUnavailable = true;
      if (!_disposed) notifyListeners();
      return null;
    }
  }

  Future<bool> _refreshAuditEvents() async {
    final database = _auditDatabase;
    if (database == null) return false;
    try {
      final outcomes = await database.listAuditEvents(action: clearAuditAction);
      final attempts = await database.listAuditEvents(
        action: clearAttemptAuditAction,
      );
      final matchedAttemptIds = <int>{};
      for (final event in outcomes) {
        final raw = event.metadataJson;
        if (raw == null || raw.isEmpty) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map && decoded['attemptId'] is int) {
            matchedAttemptIds.add(decoded['attemptId'] as int);
          }
        } on FormatException {
          // Ignore malformed metadata when linking attempts to outcomes.
        }
      }
      final merged = <AuditEvent>[
        ...outcomes,
        for (final attempt in attempts)
          if (!matchedAttemptIds.contains(attempt.id)) attempt,
      ]..sort((a, b) {
        final ts = b.timestamp.compareTo(a.timestamp);
        return ts != 0 ? ts : b.id.compareTo(a.id);
      });
      _auditEvents = List.unmodifiable(merged.take(20));
      _auditUnavailable = false;
    } on Object {
      _auditUnavailable = true;
    }
    if (!_disposed) notifyListeners();
    return !_auditUnavailable;
  }

  void _setRecords(List<DtcRecord> records) {
    _records = List.unmodifiable(records);
    _error = null;
    _status = records.isEmpty
        ? DiagnosticsReadStatus.empty
        : DiagnosticsReadStatus.loaded;
  }

  Future<void> readDtcs() async {
    final source = _source;
    if (!canRead || source is! DtcReadableTelemetrySource) return;
    final generation = ++_generation;
    _status = DiagnosticsReadStatus.reading;
    _records = const [];
    _error = null;
    _persistError = null;
    notifyListeners();
    if (_disposed || generation != _generation) return;
    try {
      final records = await source.readDtcs();
      if (_disposed || generation != _generation) return;
      _setRecords(records);
      try {
        await _persist(records);
      } on Object catch (error) {
        if (!_disposed && generation == _generation) {
          _persistError = error;
        }
      }
    } on Object catch (error) {
      if (_disposed || generation != _generation) return;
      _error = error;
      _status = error is UnsupportedError
          ? DiagnosticsReadStatus.unsupported
          : DiagnosticsReadStatus.error;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connection.removeListener(_connectionChanged);
    super.dispose();
  }
}
