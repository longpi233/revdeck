import 'package:freezed_annotation/freezed_annotation.dart';

part 'diagnostic_models.freezed.dart';
part 'diagnostic_models.g.dart';

@freezed
class DiagnosticTroubleCode with _$DiagnosticTroubleCode {
  const factory DiagnosticTroubleCode({
    required String code,
    required String status,
    required DateTime readAt,
    String? description,
  }) = _DiagnosticTroubleCode;

  factory DiagnosticTroubleCode.fromJson(Map<String, dynamic> json) =>
      _$DiagnosticTroubleCodeFromJson(json);
}

abstract interface class DiagnosticsRepository {
  Future<List<DiagnosticTroubleCode>> readCodes();
  Future<void> clearCodes();
}
