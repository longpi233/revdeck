class DriveSession {
  const DriveSession({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.sampleCount = 0,
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int sampleCount;
}

abstract interface class RecordingRepository {
  Future<DriveSession> startSession();
  Future<void> appendSamples(String sessionId, List<Object> samples);
  Future<void> endSession(String sessionId);
  Future<List<DriveSession>> listSessions();
  Future<void> deleteSession(String sessionId);
}
