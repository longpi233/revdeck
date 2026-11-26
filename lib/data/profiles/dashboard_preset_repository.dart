import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:obd_dashboard/domain/dashboard/dashboard_preset_repository.dart';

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
