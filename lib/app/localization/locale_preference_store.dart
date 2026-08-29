import 'package:flutter/services.dart';

abstract interface class LocalePreferenceStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
}

/// Android-backed storage for the language preference. A memory fallback keeps
/// previews and non-Android development builds usable until their native store
/// is implemented.
class PlatformLocalePreferenceStore implements LocalePreferenceStore {
  PlatformLocalePreferenceStore({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('obd_dashboard/preferences');

  final MethodChannel _channel;
  final Map<String, String> _fallback = <String, String>{};

  @override
  Future<String?> getString(String key) async {
    try {
      return await _channel.invokeMethod<String>('getString', <String, Object?>{
        'key': key,
      });
    } on MissingPluginException {
      return _fallback[key];
    } on PlatformException {
      return _fallback[key];
    }
  }

  @override
  Future<void> setString(String key, String value) async {
    _fallback[key] = value;
    try {
      await _channel.invokeMethod<void>('setString', <String, Object?>{
        'key': key,
        'value': value,
      });
    } on MissingPluginException {
      // Keep the in-memory value for previews/non-Android platforms.
    } on PlatformException {
      // Keep the in-memory value if the platform store is unavailable.
    }
  }
}
