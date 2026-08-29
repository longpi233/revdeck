import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/app_router.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class ObdDashboardApp extends ConsumerWidget {
  const ObdDashboardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeController = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      locale: localeController.effectiveLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeResolutionCallback: (locale, supportedLocales) {
        if (locale == null) return null;
        for (final candidate in supportedLocales) {
          if (candidate.languageCode == locale.languageCode &&
              (candidate.scriptCode == null ||
                  candidate.scriptCode == locale.scriptCode)) {
            return candidate;
          }
        }
        return supportedLocales.isEmpty ? null : supportedLocales.first;
      },
      routerConfig: appRouter,
    );
  }
}
