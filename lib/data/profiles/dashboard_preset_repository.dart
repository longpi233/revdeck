import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class DashboardPresetRepository {
  Future<DashboardPreset> loadDefault();
  Future<void> save(DashboardPreset preset);
  Future<void> clearSaved();
}

class LocalDashboardPresetRepository implements DashboardPresetRepository {
  LocalDashboardPresetRepository({SharedPreferences? preferences})
    : _preferences = preferences;

  static const _storageKey = 'dashboard.preset.v2';
  static const _assetPath = 'assets/dashboard_templates/default-driving.json';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<DashboardPreset> loadDefault() async {
    final prefs = await _prefs();
    final saved = prefs.getString(_storageKey);
    if (saved != null && saved.isNotEmpty) {
      try {
        return DashboardPreset.fromJsonString(saved);
      } on Object {
        await prefs.remove(_storageKey);
      }
    }

    try {
      final source = await rootBundle.loadString(_assetPath);
      final preset = DashboardPreset.fromJsonString(source);
      await save(preset);
      return preset;
    } on Object {
      return DashboardPreset.demo();
    }
  }

  @override
  Future<void> save(DashboardPreset preset) async {
    final prefs = await _prefs();
    await prefs.setString(_storageKey, jsonEncode(preset.toJson()));
  }

  @override
  Future<void> clearSaved() async {
    final prefs = await _prefs();
    await prefs.remove(_storageKey);
  }
}
