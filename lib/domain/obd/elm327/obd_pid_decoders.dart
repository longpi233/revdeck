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
    PidMapping(
      pid: '010B',
      signalId: 'intake_manifold_pressure',
      unit: 'kPa',
      decode: (data) => data.isNotEmpty ? data[0].toDouble() : null,
    ),
    PidMapping(
      pid: '010E',
      signalId: 'timing_advance',
      unit: 'deg',
      decode: (data) => data.isNotEmpty ? data[0] / 2.0 - 64.0 : null,
    ),
    PidMapping(
      pid: '0110',
      signalId: 'maf_air_flow',
      unit: 'g/s',
      decode: (data) =>
          data.length >= 2 ? ((data[0] << 8) | data[1]) / 100.0 : null,
    ),
    PidMapping(
      pid: '0111',
      signalId: 'throttle_position',
      unit: '%',
      decode: (data) => data.isNotEmpty ? data[0] * 100.0 / 255.0 : null,
    ),
    PidMapping(
      pid: '012F',
      signalId: 'fuel_tank_level',
      unit: '%',
      decode: (data) => data.isNotEmpty ? data[0] * 100.0 / 255.0 : null,
    ),
    PidMapping(
      pid: '0142',
      signalId: 'control_module_voltage',
      unit: 'V',
      decode: (data) =>
          data.length >= 2 ? ((data[0] << 8) | data[1]) / 1000.0 : null,
    ),
    PidMapping(
      pid: '015C',
      signalId: 'engine_oil_temperature',
      unit: '°C',
      decode: (data) => data.isNotEmpty ? data[0] - 40.0 : null,
    ),
    PidMapping(
      pid: '0106',
      signalId: 'short_term_fuel_trim_b1',
      unit: '%',
      decode: (data) =>
          data.isNotEmpty ? (data[0] - 128) * 100.0 / 128.0 : null,
    ),
    PidMapping(
      pid: '0107',
      signalId: 'long_term_fuel_trim_b1',
      unit: '%',
      decode: (data) =>
          data.isNotEmpty ? (data[0] - 128) * 100.0 / 128.0 : null,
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
