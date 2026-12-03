import 'dart:typed_data';

import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';

enum ProfileUpdateGroup { fast, normal, slow, manual }

enum ProfileCompatibilityMatch { matched, suggested, mismatch }

class ProfileCompatibility {
  const ProfileCompatibility({
    this.protocols = const [],
    this.adapterFamilies = const [],
    this.vehicleHints = const [],
  });

  final List<String> protocols;
  final List<String> adapterFamilies;
  final List<String> vehicleHints;

  ProfileCompatibilityMatch match(ElmAdapterInfo? adapter) {
    if (adapter == null) return ProfileCompatibilityMatch.suggested;
    final protocol = switch (adapter.protocolNumber) {
      1 => 'sae_j1850_pwm',
      2 => 'sae_j1850_vpw',
      3 => 'iso9141_2',
      4 || 5 => 'iso14230_4',
      6 || 7 || 8 || 9 => 'iso15765_4_can',
      _ => adapter.usesCan == true ? 'iso15765_4_can' : null,
    };
    final family = switch (adapter.profileId) {
      'elm327Standard' || 'elm327CloneSafe' => 'elm327',
      'obdGateVgate' => 'obdgate_vgate',
      'stnObdLink' => 'stn_obdlink',
      _ => null,
    };
    final anyProtocol = protocols.isEmpty || protocols.contains('auto');
    final anyFamily =
        adapterFamilies.isEmpty || adapterFamilies.contains('compatible');
    if ((!anyProtocol && protocol != null && !protocols.contains(protocol)) ||
        (!anyFamily && family != null && !adapterFamilies.contains(family))) {
      return ProfileCompatibilityMatch.mismatch;
    }
    if ((!anyProtocol && protocol == null) ||
        (!anyFamily && family == null) ||
        vehicleHints.isNotEmpty) {
      return ProfileCompatibilityMatch.suggested;
    }
    return ProfileCompatibilityMatch.matched;
  }
}

class VehicleProfile {
  const VehicleProfile({
    required this.id,
    required this.schemaVersion,
    required this.name,
    required this.version,
    required this.rawJson,
    required this.signals,
    required this.compatibility,
    this.publisher,
    this.description,
    this.localizedLabels = const {},
  });

  final String id;
  final int schemaVersion;
  final String name;
  final String version;
  final String rawJson;
  final String? publisher;
  final String? description;
  final List<VehicleProfileSignal> signals;
  final ProfileCompatibility compatibility;
  final Map<String, String> localizedLabels;

  String localizedName(String locale) =>
      _localized(localizedLabels, locale) ?? name;
}

class VehicleProfileSignal {
  const VehicleProfileSignal({
    required this.id,
    required this.label,
    required this.pid,
    required this.unit,
    required this.updateGroup,
    this.decodeNumber,
    this.decodeText,
    this.min,
    this.max,
    this.localizedLabels = const {},
  }) : assert((decodeNumber == null) != (decodeText == null));

  final String id;
  final String label;
  final String pid;
  final String unit;
  final ProfileUpdateGroup updateGroup;
  final PidDecoder? decodeNumber;
  final String? Function(Uint8List)? decodeText;
  final double? min;
  final double? max;
  final Map<String, String> localizedLabels;

  String localizedLabel(String locale) =>
      _localized(localizedLabels, locale) ?? label;
}

final mode01SignalPid = RegExp(r'^01[0-9A-F]{2}$');

bool isMode01SignalPid(String pid) {
  if (pid.length != 4 || !mode01SignalPid.hasMatch(pid)) return false;
  final number = int.parse(pid.substring(2), radix: 16);
  // Every 0x20 boundary is reserved for a supported-PID bitmap.
  return number % 0x20 != 0;
}

String? _localized(Map<String, String> labels, String locale) {
  final parts = locale.replaceAll('-', '_').split('_');
  for (var length = parts.length; length > 0; length--) {
    final label = labels[parts.take(length).join('_')];
    if (label != null) return label;
  }
  return null;
}
