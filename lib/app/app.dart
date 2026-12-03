import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/app_router.dart';
import 'package:obd_dashboard/app/localization/locale_resolution.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class ObdDashboardApp extends ConsumerStatefulWidget {
  const ObdDashboardApp({super.key});

  @override
  ConsumerState<ObdDashboardApp> createState() => _ObdDashboardAppState();
}

class _ObdDashboardAppState extends ConsumerState<ObdDashboardApp> {
  late final GoRouter _router = createAppRouter(
    preferences: ref.read(appPreferencesControllerProvider),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localeController = ref.watch(localeControllerProvider);
    final preferences = ref.watch(appPreferencesControllerProvider);

    final seedColor = preferences.effectiveSeedColor;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(seedColor: seedColor),
      darkTheme: AppTheme.dark(seedColor: seedColor),
      themeMode: preferences.themeMode,
      locale: localeController.effectiveLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeResolutionCallback: resolveSupportedLocale,
      routerConfig: _router,
    );
  }
}
