import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/preferences/app_preferences_controller.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:obd_dashboard/features/settings/settings_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'supports theme presets, Monet dynamic color, and returns without stuck focus highlight',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      const themeChannel = MethodChannel('obd_dashboard/theme');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(themeChannel, (call) async {
        if (call.method == 'getDynamicSeedColor') return 0xFF00AA88;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(themeChannel, null));

      final prefs = AppPreferencesController();
      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (_, _) => const Scaffold(body: SettingsPage()),
          ),
          GoRoute(
            path: '/profiles',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => GoRouter.of(context).pop(),
                child: const Text('Back from profiles'),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appPreferencesControllerProvider.overrideWith((_) => prefs)],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch preset color.
      Semantics findSwatchSemantics(String label) => tester.widget<Semantics>(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == label,
        ),
      );

      prefs.setThemePreset(AppThemePreset.emerald);
      await tester.pumpAndSettle();
      expect(prefs.effectiveSeedColor, AppThemePreset.emerald.seedColor);
      expect(find.bySemanticsLabel('Cobalt blue'), findsOneWidget);
      expect(find.bySemanticsLabel('Emerald green'), findsOneWidget);
      final emeraldSemantics = findSwatchSemantics('Emerald green');
      expect(emeraldSemantics.properties.button, isTrue);
      expect(emeraldSemantics.properties.selected, isTrue);

      // Enable Monet dynamic color -> resolves platform color and clears preset selection.
      await tester.tap(find.text('Dynamic Monet color'));
      await tester.pumpAndSettle();
      expect(prefs.useDynamicColor, isTrue);
      expect(prefs.effectiveSeedColor, const Color(0xFF00AA88));
      expect(findSwatchSemantics('Emerald green').properties.selected, isFalse);

      // Navigate to Vehicle profiles and return; primaryFocus must not remain stuck on tile.
      await tester.scrollUntilVisible(find.text('Vehicle profiles'), 120);
      await tester.tap(find.text('Vehicle profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Back from profiles'), findsOneWidget);

      await tester.tap(find.text('Back from profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Vehicle profiles'), findsOneWidget);
      final focusNode = Focus.maybeOf(
        tester.element(find.text('Vehicle profiles')),
      );
      expect(focusNode?.hasFocus ?? false, isFalse);
      final tile = tester.widget<ListTile>(
        find.ancestor(
          of: find.text('Vehicle profiles'),
          matching: find.byType(ListTile),
        ),
      );
      expect(tile.shape, isA<RoundedRectangleBorder>());
    },
  );
}
