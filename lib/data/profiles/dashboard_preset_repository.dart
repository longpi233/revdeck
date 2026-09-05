import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

abstract interface class DashboardPresetRepository {
  Future<DashboardPresetLibrary> loadLibrary();
  Future<void> saveLibrary(DashboardPresetLibrary library);
  Future<void> clearSaved();
}

class LocalDashboardPresetRepository implements DashboardPresetRepository {
  LocalDashboardPresetRepository({SharedPreferences? preferences})
    : _preferences = preferences;

  static const _libraryStorageKey = 'dashboard.library.v3';
  static const _legacyStorageKey = 'dashboard.preset.v2';
  static const _assetPath = 'assets/dashboard_templates/default-driving.json';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<DashboardPresetLibrary> loadLibrary() async {
    final prefs = await _prefs();
    final savedLibrary = prefs.getString(_libraryStorageKey);
    if (savedLibrary != null) {
      // Never delete unreadable user data or replace it with a demo. The UI
      // blocks mutations and allows retry while the original bytes survive.
      return DashboardPresetLibrary.fromJson(
        jsonDecode(savedLibrary) as Map<String, dynamic>,
      );
    }

    final legacy = prefs.getString(_legacyStorageKey);
    if (legacy != null) {
      final preset = DashboardPreset.fromJsonString(legacy);
      final library = DashboardPresetLibrary(
        presets: <DashboardPreset>[preset],
        activePresetId: preset.id,
      );
      library.validate();
      await saveLibrary(library);
      return library;
    }

    try {
      final source = await rootBundle.loadString(_assetPath);
      final preset = DashboardPreset.fromJsonString(source);
      final library = DashboardPresetLibrary(
        presets: <DashboardPreset>[preset],
        activePresetId: preset.id,
      );
      library.validate();
      return library;
    } on FlutterError {
      final preset = DashboardPreset.demo();
      return DashboardPresetLibrary(
        presets: <DashboardPreset>[preset],
        activePresetId: preset.id,
      );
    }
  }

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    library.validate();
    final payload = jsonEncode(library.toJson());
    final prefs = await _prefs();
    if (!await prefs.setString(_libraryStorageKey, payload)) {
      throw StateError('Dashboard library write was rejected');
    }
  }

  @override
  Future<void> clearSaved() async {
    final prefs = await _prefs();
    await prefs.remove(_libraryStorageKey);
    await prefs.remove(_legacyStorageKey);
  }
}
