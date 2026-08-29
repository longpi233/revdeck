import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

part 'recording_models.freezed.dart';
part 'recording_models.g.dart';

@freezed
class DriveSession with _$DriveSession {
  const factory DriveSession({
    required String id,
    required DateTime startedAt,
    DateTime? endedAt,
    @Default(0) int sampleCount,
  }) = _DriveSession;

  factory DriveSession.fromJson(Map<String, dynamic> json) =>
      _$DriveSessionFromJson(json);
}

abstract interface class RecordingRepository {
  Future<DriveSession> startSession();
  Future<void> appendSamples(String sessionId, List<TelemetrySample> samples);
  Future<void> endSession(String sessionId);
  Future<List<DriveSession>> listSessions();
  Future<void> deleteSession(String sessionId);
}
