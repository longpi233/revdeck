import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Application-wide presentation and driving-safety preferences.
class AppPreferencesController extends ChangeNotifier {
  static const String _themeModeKey = 'app.theme_mode';
  static const String _themePresetKey = 'app.theme_preset';
  static const String _useDynamicColorKey = 'app.use_dynamic_color';
  static const MethodChannel _themeChannel = MethodChannel(
    'obd_dashboard/theme',
  );

  ThemeMode _themeMode = ThemeMode.dark;
  AppThemePreset _themePreset = AppThemePreset.cobalt;
  bool _useDynamicColor = false;
  Color? _dynamicSeedColor;
  bool _drivingModeLocked = false;
  bool _disposed = false;

  ThemeMode get themeMode => _themeMode;
  AppThemePreset get themePreset => _themePreset;
  bool get useDynamicColor => _useDynamicColor;
  Color? get dynamicSeedColor => _dynamicSeedColor;
  bool get drivingModeLocked => _drivingModeLocked;

  Color get effectiveSeedColor => _useDynamicColor
      ? (_dynamicSeedColor ?? _themePreset.seedColor)
      : _themePreset.seedColor;

  Future<void> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      final modeName = await prefs.getString(_themeModeKey);
      final presetName = await prefs.getString(_themePresetKey);
      final dynamicEnabled = await prefs.getBool(_useDynamicColorKey);
      if (_disposed) return;
      if (modeName != null) {
        _themeMode = ThemeMode.values.firstWhere(
          (m) => m.name == modeName,
          orElse: () => _themeMode,
        );
      }
      if (presetName != null) {
        _themePreset = AppThemePreset.values.firstWhere(
          (p) => p.name == presetName,
          orElse: () => _themePreset,
        );
      }
      if (dynamicEnabled != null) {
        _useDynamicColor = dynamicEnabled;
      }
      if (_useDynamicColor) {
        await refreshDynamicColor();
      }
      if (!_disposed) notifyListeners();
    } on Object {
      // Fall back to in-memory defaults when platform preferences are absent.
    }
  }

  Future<void> refreshDynamicColor() async {
    try {
      final argb = await _themeChannel.invokeMethod<int>(
        'getDynamicSeedColor',
      );
      if (_disposed) return;
      _dynamicSeedColor = argb == null ? null : Color(argb);
      notifyListeners();
    } on MissingPluginException {
      // Non-Android or test environment.
    } on PlatformException {
      // Ignore dynamic color fetch failures and keep preset fallback.
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (_disposed || _themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    unawaited(_persistString(_themeModeKey, mode.name));
  }

  void setThemePreset(AppThemePreset preset) {
    if (_disposed || _themePreset == preset) return;
    _themePreset = preset;
    notifyListeners();
    unawaited(_persistString(_themePresetKey, preset.name));
  }

  void setUseDynamicColor(bool enabled) {
    if (_disposed || _useDynamicColor == enabled) return;
    _useDynamicColor = enabled;
    notifyListeners();
    unawaited(_persistBool(_useDynamicColorKey, enabled));
    if (enabled && _dynamicSeedColor == null) {
      unawaited(refreshDynamicColor());
    }
  }

  void setDrivingModeLocked(bool locked) {
    if (_disposed || _drivingModeLocked == locked) return;
    _drivingModeLocked = locked;
    notifyListeners();
  }

  Future<void> _persistString(String key, String value) async {
    try {
      await SharedPreferencesAsync().setString(key, value);
    } on Object {
      // Ignore in test/unsupported environments.
    }
  }

  Future<void> _persistBool(String key, bool value) async {
    try {
      await SharedPreferencesAsync().setBool(key, value);
    } on Object {
      // Ignore in test/unsupported environments.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
