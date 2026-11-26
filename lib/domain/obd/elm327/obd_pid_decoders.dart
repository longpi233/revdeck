import 'dart:typed_data';

/// Data-driven decoder seam (AndrOBD-style idea, own implementation): each
/// Mode 01 PID maps to a signal id plus a pure byte→value function so more
/// PIDs are added without touching the polling engine.
typedef PidDecoder = double? Function(Uint8List data);

class PidMapping {
  const PidMapping({
    required this.pid,
    required this.signalId,
    required this.unit,
    required this.decode,
  });

  final String pid; // e.g. '010C'
  final String signalId; // matches SignalCatalog ids
  final String unit;
  final PidDecoder decode;
}

abstract final class ObdPidCatalog {
  static final List<PidMapping> mode01 = <PidMapping>[
    PidMapping(
      pid: '010C',
      signalId: 'engine_rpm',
      unit: 'rpm',
      decode: (data) =>
          data.length >= 2 ? (((data[0] << 8) | data[1]) / 4.0) : null,
    ),
    PidMapping(
      pid: '010D',
      signalId: 'vehicle_speed',
      unit: 'km/h',
      decode: (data) => data.isNotEmpty ? data[0].toDouble() : null,
    ),
    PidMapping(
      pid: '0105',
      signalId: 'coolant_temperature',
      unit: '°C',
      decode: (data) => data.isNotEmpty ? data[0] - 40.0 : null,
    ),
    PidMapping(
      pid: '0104',
      signalId: 'engine_load',
      unit: '%',
      decode: (data) => data.isNotEmpty ? data[0] * 100.0 / 255.0 : null,
    ),
    PidMapping(
      pid: '010F',
      signalId: 'intake_air_temperature',
      unit: '°C',
      decode: (data) => data.isNotEmpty ? data[0] - 40.0 : null,
    ),
  ];

  static PidMapping? byPid(String pid) {
    for (final mapping in mode01) {
      if (mapping.pid == pid) return mapping;
    }
    return null;
  }

  /// Parses `ATRV` replies such as `13.2V` or `12.8`.
  static double? parseBatteryVoltage(String rawText) {
    final match = RegExp(
      r'^(\d+(?:\.\d+)?)\s*V?$',
      caseSensitive: false,
    ).firstMatch(rawText.trim());
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }
}
