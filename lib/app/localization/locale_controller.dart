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

  LocaleMode get mode => _mode;
  Locale get manualLocale => _manualLocale;
  bool get isLoaded => _loaded;

  /// Null means MaterialApp should resolve the operating system locale.
  Locale? get effectiveLocale =>
      _mode == LocaleMode.system ? null : _manualLocale;

  Future<void> load() async {
    final rawMode = await _store.getString(_modeKey);
    final rawLanguage = await _store.getString(_languageKey);

    _mode = rawMode == LocaleMode.manual.name
        ? LocaleMode.manual
        : LocaleMode.system;
    _manualLocale = parseSupportedLocale(rawLanguage) ?? const Locale('en');
    _loaded = true;
    notifyListeners();
  }

  Future<void> useSystemLocale() async {
    _mode = LocaleMode.system;
    await _store.setString(_modeKey, _mode.name);
    notifyListeners();
  }

  Future<void> useLocale(Locale locale) async {
    _mode = LocaleMode.manual;
    _manualLocale = locale;
    await _store.setString(_modeKey, _mode.name);
    await _store.setString(_languageKey, locale.toLanguageTag());
    notifyListeners();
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
