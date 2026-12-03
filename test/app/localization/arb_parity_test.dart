import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readArb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test(
    'English, Chinese and Simplified Chinese ARBs share keys and placeholders',
    () {
      final base = _readArb('en');
      for (final locale in ['zh', 'zh_Hans']) {
        final translated = _readArb(locale);
        expect(translated.keys.toSet(), base.keys.toSet(), reason: locale);
        for (final key in base.keys.where(
          (key) => key.startsWith('@') && !key.startsWith('@@'),
        )) {
          final expected = base[key] as Map<String, dynamic>;
          final actual = translated[key] as Map<String, dynamic>;
          expect(
            actual['placeholders'],
            expected['placeholders'],
            reason: '$locale $key',
          );
        }
      }
    },
  );
}
