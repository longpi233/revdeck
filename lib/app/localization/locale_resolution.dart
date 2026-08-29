import 'package:flutter/material.dart';

const supportedAppLocales = <Locale>[
  Locale('en'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
];

Locale resolveSupportedLocale(
  Locale? deviceLocale,
  Iterable<Locale> supportedLocales,
) {
  if (deviceLocale == null) return supportedLocales.first;

  for (final supported in supportedLocales) {
    if (supported.languageCode == deviceLocale.languageCode &&
        supported.scriptCode == deviceLocale.scriptCode &&
        supported.countryCode == deviceLocale.countryCode) {
      return supported;
    }
  }

  if (deviceLocale.languageCode == 'zh') {
    return supportedLocales.firstWhere(
      (locale) => locale.languageCode == 'zh' && locale.scriptCode == 'Hans',
      orElse: () => supportedLocales.first,
    );
  }

  return supportedLocales.firstWhere(
    (locale) => locale.languageCode == deviceLocale.languageCode,
    orElse: () => supportedLocales.first,
  );
}
