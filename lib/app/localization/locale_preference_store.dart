import 'package:shared_preferences/shared_preferences.dart';

abstract interface class LocalePreferenceStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
}

/// Cross-platform locale storage backed by the official async preferences API.
/// A small in-memory fallback keeps widget tests, previews, and platforms that
/// have not registered a SharedPreferences plugin usable.
class SharedPreferencesLocalePreferenceStore implements LocalePreferenceStore {
  SharedPreferencesLocalePreferenceStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences;

  SharedPreferencesAsync? _preferences;
  final Map<String, String> _fallback = <String, String>{};

  @override
  Future<String?> getString(String key) async {
    try {
      final preferences = _preferences ??= SharedPreferencesAsync();
      return await preferences.getString(key) ?? _fallback[key];
    } on StateError {
      return _fallback[key];
    }
  }

  @override
  Future<void> setString(String key, String value) async {
    _fallback[key] = value;
    try {
      final preferences = _preferences ??= SharedPreferencesAsync();
      await preferences.setString(key, value);
    } on StateError {
      // Keep the in-memory value when no platform implementation is registered.
    }
  }
}

/// In-memory implementation for unit tests and deterministic previews.
class MemoryLocalePreferenceStore implements LocalePreferenceStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> getString(String key) async => _values[key];

  @override
  Future<void> setString(String key, String value) async {
    _values[key] = value;
  }
}
