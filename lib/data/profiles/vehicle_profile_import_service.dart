import 'dart:convert';

class VehicleProfileImportResult {
  const VehicleProfileImportResult({
    required this.id,
    required this.signalCount,
    required this.diagnosticsEnabled,
  });

  final String id;
  final int signalCount;
  final bool diagnosticsEnabled;
}

/// Minimal safe importer for the scaffold. Full JSON Schema validation and
/// restricted decoder validation are next implementation slices.
class VehicleProfileImportService {
  VehicleProfileImportResult validateAndSummarize(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    final id = json['id'];
    final signals = json['signals'];
    if (id is! String || id.isEmpty || signals is! List<Object?>) {
      throw const FormatException('Invalid vehicle profile shape.');
    }

    final diagnostics = json['diagnostics'];
    return VehicleProfileImportResult(
      id: id,
      signalCount: signals.length,
      diagnosticsEnabled:
          diagnostics is Map<String, Object?> &&
          diagnostics['allowClear'] == true,
    );
  }
}
