import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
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

  factory DashboardPresetLibrary.fromJson(Map<String, dynamic> json) {
    final presets = (json['presets'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(DashboardPreset.fromJson)
        .toList(growable: false);
    if (presets.isEmpty) {
      final demo = DashboardPreset.demo();
      return DashboardPresetLibrary(
        presets: <DashboardPreset>[demo],
        activePresetId: demo.id,
      );
    }
    final requested = json['activePresetId'] as String?;
    final activeId = presets.any((preset) => preset.id == requested)
        ? requested!
        : presets.first.id;
    return DashboardPresetLibrary(presets: presets, activePresetId: activeId);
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
    if (savedLibrary != null && savedLibrary.isNotEmpty) {
      try {
        return DashboardPresetLibrary.fromJson(
          jsonDecode(savedLibrary) as Map<String, dynamic>,
        );
      } on Object {
        await prefs.remove(_libraryStorageKey);
      }
    }

    final legacy = prefs.getString(_legacyStorageKey);
    if (legacy != null && legacy.isNotEmpty) {
      try {
        final preset = DashboardPreset.fromJsonString(legacy);
        final library = DashboardPresetLibrary(
          presets: <DashboardPreset>[preset],
          activePresetId: preset.id,
        );
        await saveLibrary(library);
        return library;
      } on Object {
        await prefs.remove(_legacyStorageKey);
      }
    }

    try {
      final source = await rootBundle.loadString(_assetPath);
      final preset = DashboardPreset.fromJsonString(source);
      final library = DashboardPresetLibrary(
        presets: <DashboardPreset>[preset],
        activePresetId: preset.id,
      );
      await saveLibrary(library);
      return library;
    } on Object {
      final preset = DashboardPreset.demo();
      return DashboardPresetLibrary(
        presets: <DashboardPreset>[preset],
        activePresetId: preset.id,
      );
    }
  }

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    final prefs = await _prefs();
    await prefs.setString(_libraryStorageKey, jsonEncode(library.toJson()));
  }

  @override
  Future<void> clearSaved() async {
    final prefs = await _prefs();
    await prefs.remove(_libraryStorageKey);
    await prefs.remove(_legacyStorageKey);
  }
}
