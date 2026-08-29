import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/localization/locale_resolution.dart';

void main() {
  test('prefers exact locale match', () {
    const supported = <Locale>[
      Locale('en'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    ];

    final result = resolveSupportedLocale(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      supported,
    );

    expect(result.scriptCode, 'Hans');
    expect(result.languageCode, 'zh');
  });

  test('maps Chinese regional locales to simplified Chinese', () {
    const supported = <Locale>[
      Locale('en'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    ];

    final result = resolveSupportedLocale(const Locale('zh', 'CN'), supported);

    expect(result.languageCode, 'zh');
    expect(result.scriptCode, 'Hans');
  });

  test('falls back to English for an unsupported locale', () {
    const supported = <Locale>[
      Locale('en'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    ];

    expect(
      resolveSupportedLocale(const Locale('fr'), supported),
      const Locale('en'),
    );
  });
}
