import 'package:flutter/material.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';

class LocaleController extends ChangeNotifier {
  LocaleController(this._store);

  static const _modeKey = 'locale.mode';
  static const _languageKey = 'locale.language';

  final LocalePreferenceStore _store;
  LocaleMode _mode = LocaleMode.system;
  Locale _manualLocale = const Locale('en');
  bool _loaded = false;
  bool _disposed = false;
  int _revision = 0;
  Object? error;
  Future<void> _writeTail = Future<void>.value();

  LocaleMode get mode => _mode;
  Locale get manualLocale => _manualLocale;
  bool get isLoaded => _loaded;

  Locale? get effectiveLocale =>
      _mode == LocaleMode.system ? null : _manualLocale;

  Future<void> load() async {
    final revision = _revision;
    try {
      final rawMode = await _store.getString(_modeKey);
      final rawLanguage = await _store.getString(_languageKey);
      if (_disposed || revision != _revision) return;
      _mode = rawMode == LocaleMode.manual.name
          ? LocaleMode.manual
          : LocaleMode.system;
      _manualLocale = parseSupportedLocale(rawLanguage) ?? const Locale('en');
      _loaded = true;
      notifyListeners();
    } on Object catch (failure) {
      if (_disposed || revision != _revision) return;
      error = failure;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> useSystemLocale() {
    if (_disposed) return Future<void>.value();
    _mode = LocaleMode.system;
    return _persistPreference();
  }

  Future<void> useLocale(Locale locale) {
    if (_disposed) return Future<void>.value();
    _mode = LocaleMode.manual;
    _manualLocale = locale;
    return _persistPreference();
  }

  Future<void> _persistPreference() {
    final revision = ++_revision;
    final mode = _mode.name;
    final language = _manualLocale.toLanguageTag();
    _loaded = true;
    notifyListeners();
    _writeTail = _writeTail.then((_) async {
      try {
        await _store.setString(_modeKey, mode);
        await _store.setString(_languageKey, language);
        if (!_disposed && revision == _revision) error = null;
      } on Object catch (failure) {
        if (!_disposed && revision == _revision) error = failure;
      }
      if (!_disposed && revision == _revision) notifyListeners();
    });
    return _writeTail;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static Locale? parseSupportedLocale(String? languageTag) {
    switch (languageTag) {
      case 'en':
      case 'en-US':
        return const Locale('en');
      case 'zh-Hans':
      case 'zh-CN':
        return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
      default:
        return null;
    }
  }
}

enum LocaleMode { system, manual }
