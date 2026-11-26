import 'package:flutter/material.dart';

/// Application-wide presentation and driving-safety preferences.
class AppPreferencesController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  bool _drivingModeLocked = false;
  bool _disposed = false;

  ThemeMode get themeMode => _themeMode;
  bool get drivingModeLocked => _drivingModeLocked;

  void setThemeMode(ThemeMode mode) {
    if (_disposed || _themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setDrivingModeLocked(bool locked) {
    if (_disposed || _drivingModeLocked == locked) return;
    _drivingModeLocked = locked;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
