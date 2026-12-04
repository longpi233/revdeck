import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:obd_dashboard/app/localization/locale_controller.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeController = ref.watch(localeControllerProvider);
    final preferences = ref.watch(appPreferencesControllerProvider);
    final l10n = AppLocalizations.of(context);
    final locale = localeController.manualLocale;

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
                if (localeController.error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    l10n.localeSaveFailed,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<LocaleMode>(
                  initialValue: localeController.mode,
                  decoration: InputDecoration(labelText: l10n.currentLanguage),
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
                      ref.read(localeControllerProvider).useSystemLocale();
                    } else if (mode == LocaleMode.manual) {
                      ref.read(localeControllerProvider).useLocale(locale);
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
                  onChanged: localeController.mode == LocaleMode.manual
                      ? (selected) {
                          if (selected != null) {
                            ref
                                .read(localeControllerProvider)
                                .useLocale(selected);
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
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.themeMode,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text(l10n.themeDark),
                      icon: const Icon(Icons.dark_mode_outlined),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text(l10n.themeLight),
                      icon: const Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text(l10n.themeSystem),
                      icon: const Icon(Icons.brightness_auto_outlined),
                    ),
                  ],
                  selected: <ThemeMode>{preferences.themeMode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      preferences.setThemeMode(selection.first);
                    }
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.auto_awesome_outlined),
                  title: Text(l10n.dynamicMonetColor),
                  subtitle: Text(l10n.dynamicMonetColorDescription),
                  value: preferences.useDynamicColor,
                  onChanged: preferences.setUseDynamicColor,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.themeColorPreset,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppThemePreset.values
                      .map((preset) {
                        final selected =
                            !preferences.useDynamicColor &&
                            preferences.themePreset == preset;
                        final label = _presetLabel(l10n, preset);
                        return Semantics(
                          button: true,
                          selected: selected,
                          label: label,
                          child: Tooltip(
                            message: label,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                if (preferences.useDynamicColor) {
                                  preferences.setUseDynamicColor(false);
                                }
                                preferences.setThemePreset(preset);
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: preset.seedColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? Theme.of(context).colorScheme.onSurface
                                        : Theme.of(
                                            context,
                                          ).colorScheme.outlineVariant,
                                    width: selected ? 2.5 : 1,
                                  ),
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: const Icon(Icons.directions_car_filled_outlined),
            title: Text(l10n.vehicleProfiles),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              context.push('/profiles');
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.directions_car_outlined),
            title: Text(l10n.drivingMode),
            subtitle: Text(l10n.drivingModeDescription),
            value: preferences.drivingModeLocked,
            onChanged: preferences.setDrivingModeLocked,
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
  }

  String _presetLabel(AppLocalizations l10n, AppThemePreset preset) {
    return switch (preset) {
      AppThemePreset.cobalt => l10n.themePresetCobalt,
      AppThemePreset.emerald => l10n.themePresetEmerald,
      AppThemePreset.amberSport => l10n.themePresetAmberSport,
      AppThemePreset.crimsonTrack => l10n.themePresetCrimsonTrack,
      AppThemePreset.violet => l10n.themePresetViolet,
      AppThemePreset.cyan => l10n.themePresetCyan,
    };
  }
}
