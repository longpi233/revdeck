import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';
import 'package:obd_dashboard/features/profiles/state/vehicle_profile_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class VehicleProfilesPage extends ConsumerStatefulWidget {
  const VehicleProfilesPage({super.key});

  @override
  ConsumerState<VehicleProfilesPage> createState() =>
      _VehicleProfilesPageState();
}

class _VehicleProfilesPageState extends ConsumerState<VehicleProfilesPage> {
  bool _working = false;

  VehicleProfileController get _controller =>
      ref.read(vehicleProfileControllerProvider);

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(vehicleProfileControllerProvider);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final ready = ref.watch(
      connectionControllerProvider.select((c) => c.isReady),
    );
    final source = ref.watch(telemetrySourceProvider);
    final obd = ready && source is ObdTelemetrySource ? source : null;
    final enabled = !_working && !controller.busy;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.vehicleProfiles)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: enabled ? () => _run(_pick) : null,
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(l10n.profilePickFile),
              ),
              OutlinedButton.icon(
                onPressed: enabled ? () => _run(_paste) : null,
                icon: const Icon(Icons.content_paste),
                label: Text(l10n.pasteJson),
              ),
              if (controller.previousProfileId != null)
                TextButton.icon(
                  onPressed: enabled
                      ? () => _run(_controller.rollbackProfile)
                      : null,
                  icon: const Icon(Icons.undo),
                  label: Text(l10n.profileRollback),
                ),
            ],
          ),
          if (controller.busy) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.loadError != null) ...[
            const SizedBox(height: 12),
            ListTile(
              title: Text(l10n.profileLoadFailed),
              trailing: TextButton(
                onPressed: enabled
                    ? () => _run(_controller.loadProfiles)
                    : null,
                child: Text(l10n.retryDashboardStorage),
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final entry in controller.profiles)
            _profileCard(
              entry,
              l10n: l10n,
              locale: locale,
              obd: obd,
              active: entry.id == controller.activeProfile?.id,
              enabled: enabled,
            ),
        ],
      ),
    );
  }

  Widget _profileCard(
    InstalledVehicleProfile entry, {
    required AppLocalizations l10n,
    required String locale,
    required ObdTelemetrySource? obd,
    required bool active,
    required bool enabled,
  }) {
    final profile = entry.profile;
    final compatibility = profile.compatibility.match(obd?.adapterInfo);
    final compatibilityLabel = switch (compatibility) {
      ProfileCompatibilityMatch.matched => l10n.profileCompatibilityMatched,
      ProfileCompatibilityMatch.suggested =>
        l10n.profileCompatibilityUnconfirmed,
      ProfileCompatibilityMatch.mismatch => l10n.profileCompatibilityMismatch,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(profile.id),
        title: Text(profile.localizedName(locale)),
        subtitle: Text(l10n.profileSignalCount(profile.signals.length)),
        leading: Icon(
          active ? Icons.check_circle : Icons.directions_car_outlined,
        ),
        trailing: active ? Chip(label: Text(l10n.profileActive)) : null,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Chip(
                label: Text(
                  entry.bundled
                      ? l10n.profileBundled
                      : l10n.profileImportedSource,
                ),
              ),
              Chip(label: Text(profile.version)),
              Chip(label: Text(compatibilityLabel)),
              Chip(label: Text(l10n.profileReadOnly)),
            ],
          ),
          if (profile.publisher case final publisher?) Text(publisher),
          if (profile.description case final description?) Text(description),
          if (profile.compatibility.protocols.isNotEmpty)
            Text(
              l10n.profileProtocols(profile.compatibility.protocols.join(', ')),
            ),
          if (profile.compatibility.adapterFamilies.isNotEmpty)
            Text(
              l10n.profileAdapters(
                profile.compatibility.adapterFamilies.join(', '),
              ),
            ),
          if (profile.compatibility.vehicleHints.isNotEmpty)
            Text(
              l10n.profileVehicleHints(
                profile.compatibility.vehicleHints.join(', '),
              ),
            ),
          const Divider(),
          for (final signal in profile.signals)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(signal.localizedLabel(locale)),
              subtitle: Text(
                [
                  signal.pid,
                  signal.unit,
                  if (signal.updateGroup == ProfileUpdateGroup.manual)
                    l10n.profileManualSignal,
                  if (obd?.supportsProfilePid(signal.pid) case final supported?)
                    supported
                        ? l10n.profileSignalSupported
                        : l10n.profileSignalUnsupported,
                ].join(' · '),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (!active)
                FilledButton(
                  onPressed: enabled
                      ? () => _run(() => _activate(entry, compatibility))
                      : null,
                  child: Text(l10n.profileActivate),
                ),
              TextButton(
                onPressed: enabled
                    ? () => _run(() => _export(entry, save: true))
                    : null,
                child: Text(l10n.profileSaveJson),
              ),
              TextButton(
                onPressed: enabled
                    ? () => _run(() => _export(entry, save: false))
                    : null,
                child: Text(l10n.profileCopyJson),
              ),
              if (!entry.bundled)
                TextButton(
                  onPressed: enabled ? () => _run(() => _delete(entry)) : null,
                  child: Text(l10n.deleteAction),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
    } on ProfileValidationException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _message(_validationError(l10n, error));
    } on VehicleProfileConflictException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _message(switch (error.reason) {
        VehicleProfileConflict.duplicate => l10n.profileDuplicate,
        VehicleProfileConflict.bundled => l10n.profileBundledProtected,
        VehicleProfileConflict.notFound => l10n.profileOperationFailed,
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _message(switch (error.code) {
        'FILE_TOO_LARGE' => l10n.profileTooLarge,
        'INVALID_UTF8' => l10n.profileInvalidJson,
        _ => l10n.filePickerUnavailable,
      });
    } on Object {
      if (mounted) {
        _message(AppLocalizations.of(context).profileOperationFailed);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _pick() async {
    final json = await ref.read(dashboardTextFilePickerProvider).pickTextFile();
    if (mounted && json != null) await _import(json);
  }

  Future<void> _paste() async {
    final json = await showDialog<String>(
      context: context,
      builder: (_) => const _PasteProfileDialog(),
    );
    if (mounted && json != null) await _import(json);
  }

  Future<void> _import(String json) async {
    await _controller.importProfileJson(json);
    if (mounted) _message(AppLocalizations.of(context).profileImported);
  }

  Future<void> _activate(
    InstalledVehicleProfile entry,
    ProfileCompatibilityMatch compatibility,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (compatibility == ProfileCompatibilityMatch.mismatch &&
        !await _confirm(
          title: l10n.profileCompatibilityMismatch,
          body: l10n.profileMismatchWarning,
          action: l10n.profileActivate,
        )) {
      return;
    }
    if (mounted) await _controller.activateProfile(entry.id);
  }

  Future<void> _delete(InstalledVehicleProfile entry) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (await _confirm(
          title: l10n.profileDeleteTitle,
          body: l10n.profileDeleteBody(entry.profile.localizedName(locale)),
          action: l10n.deleteAction,
        ) &&
        mounted) {
      await _controller.deleteProfile(entry.id);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _export(
    InstalledVehicleProfile entry, {
    required bool save,
  }) async {
    final json = await _controller.exportProfileJson(entry.id);
    if (!mounted) return;
    if (save) {
      try {
        final saved = await ref
            .read(dashboardTextFilePickerProvider)
            .saveTextFile(
              suggestedName: '${entry.id}.obdprofile.json',
              mimeType: 'application/json',
              content: json,
            );
        if (mounted && saved == true) {
          _message(AppLocalizations.of(context).profileJsonSaved);
        }
        return;
      } on MissingPluginException {
        // Clipboard export is also available on platforms without SAF.
      }
    }
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) _message(AppLocalizations.of(context).profileJsonCopied);
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));

  String _validationError(
    AppLocalizations l10n,
    ProfileValidationException error,
  ) => switch (error.code) {
    ProfileValidationCode.size => l10n.profileTooLarge,
    ProfileValidationCode.depth ||
    ProfileValidationCode.nodeCount => l10n.profileTooComplex,
    ProfileValidationCode.json => l10n.profileInvalidJson,
    ProfileValidationCode.schema => l10n.profileInvalidField(error.path),
    ProfileValidationCode.id => l10n.profileInvalidId(error.path),
    ProfileValidationCode.version => l10n.profileInvalidVersion,
    ProfileValidationCode.request => l10n.profileInvalidRequest(error.path),
    ProfileValidationCode.unit => l10n.profileInvalidUnit(error.path),
    ProfileValidationCode.decoder => l10n.profileInvalidDecoder(error.path),
    ProfileValidationCode.formula => l10n.profileInvalidFormula(error.path),
    ProfileValidationCode.range => l10n.profileInvalidRange(error.path),
    ProfileValidationCode.duplicate => l10n.profileDuplicateField(error.path),
  };
}

class _PasteProfileDialog extends StatefulWidget {
  const _PasteProfileDialog();

  @override
  State<_PasteProfileDialog> createState() => _PasteProfileDialogState();
}

class _PasteProfileDialogState extends State<_PasteProfileDialog> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.pasteJson),
      content: SizedBox(
        width: 480,
        child: TextField(
          controller: _input,
          decoration: InputDecoration(labelText: l10n.profileJsonInput),
          minLines: 4,
          maxLines: 8,
          autocorrect: false,
          enableSuggestions: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          keyboardType: TextInputType.multiline,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _input.text),
          child: Text(l10n.profileImport),
        ),
      ],
    );
  }
}
