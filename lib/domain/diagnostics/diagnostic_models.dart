class DiagnosticTroubleCode {
  const DiagnosticTroubleCode({
    required this.code,
    required this.status,
    required this.readAt,
    this.description,
  });

  final String code;
  final String status;
  final DateTime readAt;
  final String? description;
}

abstract interface class DiagnosticsRepository {
  Future<List<DiagnosticTroubleCode>> readCodes();
  Future<void> clearCodes();
}
