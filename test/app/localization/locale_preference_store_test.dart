import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/localization/locale_preference_store.dart';

void main() {
  test(
    'shared preferences store falls back when no platform is registered',
    () async {
      final store = SharedPreferencesLocalePreferenceStore();

      expect(await store.getString('language'), isNull);
      await store.setString('language', 'zh-Hans');
      expect(await store.getString('language'), 'zh-Hans');
    },
  );
}
