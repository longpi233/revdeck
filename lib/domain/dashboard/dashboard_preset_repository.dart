import 'dart:convert';

import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';

/// Pure domain aggregate representing the complete set of user dashboard
/// projects and the currently selected active project ID.
class DashboardPresetLibrary {
  const DashboardPresetLibrary({
    required this.presets,
    required this.activePresetId,
  });

  final List<DashboardPreset> presets;
  final String activePresetId;

  DashboardPreset get activePreset => presets.firstWhere(
    (preset) => preset.id == activePresetId,
    orElse: () => presets.first,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': 1,
    'activePresetId': activePresetId,
    'presets': presets.map((preset) => preset.toJson()).toList(growable: false),
  };

  /// Deep-clones the library so queued asynchronous persistence writes are
  /// isolated from subsequent in-memory edits.
  DashboardPresetLibrary deepClone() => DashboardPresetLibrary.fromJson(
    jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>,
  );

  void validate() {
    if (presets.isEmpty) {
      throw const FormatException('Library must contain at least one project');
    }
    final ids = <String>{};
    for (final preset in presets) {
      if (!ids.add(preset.id)) {
        throw const FormatException('Duplicate dashboard project id');
      }
      final result = const DashboardPresetValidator().validate(preset);
      if (!result.isValid) throw FormatException(result.errors.join('; '));
    }
    if (!ids.contains(activePresetId)) {
      throw const FormatException('Invalid active dashboard project');
    }
  }

  factory DashboardPresetLibrary.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported library schema version');
    }
    final library = DashboardPresetLibrary(
      presets: (json['presets'] as List<dynamic>)
          .map(
            (value) => DashboardPreset.fromJson(value as Map<String, dynamic>),
          )
          .toList(growable: false),
      activePresetId: json['activePresetId'] as String,
    );
    library.validate();
    return library;
  }
}

/// Pure domain repository boundary for persisting dashboard libraries.
abstract interface class DashboardPresetRepository {
  Future<DashboardPresetLibrary> loadLibrary();
  Future<void> saveLibrary(DashboardPresetLibrary library);
  Future<void> clearSaved();
}
