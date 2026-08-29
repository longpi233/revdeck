import 'package:flutter/material.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = AppDependencies.of(context);
    return AnimatedBuilder(
      animation: dependencies.localeController,
      builder: (context, _) {
        final controller = dependencies.localeController;
        final l10n = AppLocalizations.of(context);
        final locale = controller.manualLocale;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.language,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<LocaleMode>(
                      initialValue: controller.mode,
                      decoration: InputDecoration(
                        labelText: l10n.currentLanguage,
                      ),
                      items: <DropdownMenuItem<LocaleMode>>[
                        DropdownMenuItem(
                          value: LocaleMode.system,
                          child: Text(l10n.systemDefault),
                        ),
                        DropdownMenuItem(
                          value: LocaleMode.manual,
                          child: Text(l10n.languageManual),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode == LocaleMode.system) {
                          dependencies.localeController.useSystemLocale();
                        } else if (mode == LocaleMode.manual) {
                          dependencies.localeController.useLocale(locale);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Locale>(
                      initialValue: locale,
                      decoration: InputDecoration(labelText: l10n.language),
                      items: <DropdownMenuItem<Locale>>[
                        DropdownMenuItem(
                          value: const Locale('en'),
                          child: Text(l10n.english),
                        ),
                        DropdownMenuItem(
                          value: const Locale.fromSubtags(
                            languageCode: 'zh',
                            scriptCode: 'Hans',
                          ),
                          child: Text(l10n.simplifiedChinese),
                        ),
                      ],
                      onChanged: controller.mode == LocaleMode.manual
                          ? (selected) {
                              if (selected != null) {
                                dependencies.localeController.useLocale(
                                  selected,
                                );
                              }
                            }
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(l10n.materialFluentTheme),
                subtitle: Text(l10n.materialFluentThemeBody),
              ),
            ),
          ],
        );
      },
    );
  }
}
