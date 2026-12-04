import 'dart:convert';
import 'dart:typed_data';

import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';
import 'package:obd_dashboard/domain/obd/elm327/obd_pid_decoders.dart';
import 'package:obd_dashboard/domain/obd/safe_formula_evaluator.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

enum ProfileValidationCode {
  size,
  depth,
  nodeCount,
  json,
  schema,
  id,
  version,
  request,
  unit,
  decoder,
  formula,
  range,
  duplicate,
}

class ProfileValidationException extends FormatException {
  const ProfileValidationException(this.code, [this.path = r'$'])
    : super('Invalid vehicle profile');

  final ProfileValidationCode code;
  final String path;
}

class VehicleProfileImportResult {
  const VehicleProfileImportResult({
    required this.id,
    required this.signalCount,
    required this.diagnosticsEnabled,
  });

  final String id;
  final int signalCount;
  final bool diagnosticsEnabled;
}

class VehicleProfileImportService {
  const VehicleProfileImportService();

  static const maxBytes = 2 * 1024 * 1024;
  static const maxDepth = 32;
  static const maxNodes = 50000;
  static const maxSignals = 128;
  static const maxByteIndex = 255;

  static final _id = RegExp(r'^[a-z0-9][a-z0-9._-]{1,63}$');
  static final _version = RegExp(
    r'^(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)'
    r'(?:-(?:0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)'
    r'(?:\.(?:0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?'
    r'(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$',
  );
  static const _units = {
    'rpm': 'rpm',
    'km_h': 'km/h',
    'km/h': 'km/h',
    'mph': 'mph',
    'celsius': '°C',
    '°C': '°C',
    'fahrenheit': '°F',
    '°F': '°F',
    'percent': '%',
    '%': '%',
    'deg': 'deg',
    'V': 'V',
    'A': 'A',
    'kPa': 'kPa',
    'bar': 'bar',
    'psi': 'psi',
    'g/s': 'g/s',
    'mg/stroke': 'mg/stroke',
    'L/h': 'L/h',
    'L/100 km': 'L/100 km',
    'L': 'L',
    's': 's',
    'min': 'min',
    'km': 'km',
    'Nm': 'Nm',
    'kW': 'kW',
    'ratio': 'ratio',
    'count': 'count',
    'none': 'none',
  };
  static final _standard = {
    for (final mapping in ObdPidCatalog.mode01) mapping.signalId: mapping,
  };
  static final _reservedSignals = {
    for (final definition in SignalCatalog.all) definition.id,
  }.difference(_standard.keys.toSet());

  VehicleProfileImportResult validateAndSummarize(String source) {
    final profile = validate(source);
    return VehicleProfileImportResult(
      id: profile.id,
      signalCount: profile.signals.length,
      diagnosticsEnabled: false,
    );
  }

  VehicleProfile validate(String source) {
    if (source.length > maxBytes || utf8.encode(source).length > maxBytes) {
      _fail(ProfileValidationCode.size);
    }
    final text = source.startsWith('\uFEFF') ? source.substring(1) : source;
    final Object? decoded;
    try {
      _checkProfileJsonBudgets(text);
      decoded = jsonDecode(
        text,
        reviver: (_, value) {
          if (value is num && !value.isFinite) {
            _fail(ProfileValidationCode.range);
          }
          return value;
        },
      );
    } on ProfileValidationException {
      rethrow;
    } on FormatException {
      _fail(ProfileValidationCode.json);
    }
    final root = _object(decoded, r'$', const {
      'schemaVersion',
      'id',
      'name',
      'version',
      'publisher',
      'description',
      'compatibility',
      'signals',
      'diagnostics',
      'localizedLabels',
      'layout',
    });
    if (root['schemaVersion'] is! int || root['schemaVersion'] != 1) {
      _fail(ProfileValidationCode.schema, 'schemaVersion');
    }
    final id = _identifier(root['id'], 'id');
    final version = root['version'];
    if (version is! String ||
        version.length > 64 ||
        _version.firstMatch(version)?.end != version.length) {
      _fail(ProfileValidationCode.version, 'version');
    }
    final rawSignals = root['signals'];
    if (rawSignals is! List ||
        rawSignals.isEmpty ||
        rawSignals.length > maxSignals) {
      _fail(ProfileValidationCode.schema, 'signals');
    }
    final signals = <VehicleProfileSignal>[];
    final ids = <String>{};
    for (var i = 0; i < rawSignals.length; i++) {
      final path = 'signals[$i]';
      final signal = _signal(rawSignals[i], path);
      if (!ids.add(signal.id)) {
        _fail(ProfileValidationCode.duplicate, '$path.id');
      }
      signals.add(signal);
    }
    if (root.containsKey('diagnostics')) {
      final diagnostics = _object(root['diagnostics'], 'diagnostics', const {
        'allowClear',
      }, code: ProfileValidationCode.request);
      if (diagnostics['allowClear'] != false) {
        _fail(ProfileValidationCode.request, 'diagnostics.allowClear');
      }
    }
    if (root.containsKey('layout')) _validateLayout(root['layout']);
    return VehicleProfile(
      id: id,
      schemaVersion: 1,
      version: version,
      rawJson: source,
      name: _string(root['name'], 'name'),
      signals: List.unmodifiable(signals),
      compatibility: root.containsKey('compatibility')
          ? _compatibility(root['compatibility'])
          : const ProfileCompatibility(),
      publisher: root.containsKey('publisher')
          ? _string(root['publisher'], 'publisher')
          : null,
      description: root.containsKey('description')
          ? _string(root['description'], 'description', max: 2048)
          : null,
      localizedLabels: _labels(root, r'$'),
    );
  }

  VehicleProfileSignal _signal(Object? value, String path) {
    final signal = _object(value, path, const {
      'id',
      'label',
      'localizedLabels',
      'semanticType',
      'unit',
      'request',
      'decoder',
      'range',
      'updateGroup',
      'precision',
      'thresholds',
    });
    final id = _identifier(signal['id'], '$path.id');
    if (_reservedSignals.contains(id)) {
      _fail(ProfileValidationCode.id, '$path.id');
    }
    final request = _object(signal['request'], '$path.request', const {
      'service',
      'pid',
    }, code: ProfileValidationCode.request);
    final pidByte = request['pid'];
    final standard = _standard[id];
    if (request['service'] != '01' ||
        pidByte is! String ||
        !isMode01SignalPid('01$pidByte') ||
        (standard != null && standard.pid != '01$pidByte')) {
      _fail(ProfileValidationCode.request, '$path.request');
    }
    final unit = _units[signal['unit']];
    if (unit == null || (standard != null && standard.unit != unit)) {
      _fail(ProfileValidationCode.unit, '$path.unit');
    }
    final group = signal.containsKey('updateGroup')
        ? ProfileUpdateGroup.values.asNameMap()[signal['updateGroup']]
        : ProfileUpdateGroup.normal;
    if (group == null) _fail(ProfileValidationCode.schema, '$path.updateGroup');
    if (signal.containsKey('semanticType')) {
      _string(signal['semanticType'], '$path.semanticType');
    }
    if (signal.containsKey('precision')) {
      _integer(
        signal['precision'],
        '$path.precision',
        0,
        8,
        ProfileValidationCode.schema,
      );
    }
    if (signal.containsKey('thresholds')) {
      _thresholds(signal['thresholds'], '$path.thresholds');
    }
    final (decodeNumber, decodeText) = _decoder(
      signal['decoder'],
      '$path.decoder',
    );
    if (standard != null && decodeNumber == null) {
      _fail(ProfileValidationCode.decoder, '$path.decoder');
    }
    double? min;
    double? max;
    if (signal.containsKey('range')) {
      final range = _object(signal['range'], '$path.range', const {
        'min',
        'max',
      }, code: ProfileValidationCode.range);
      if (range.isEmpty || decodeNumber == null) {
        _fail(ProfileValidationCode.range, '$path.range');
      }
      if (range.containsKey('min')) {
        min = _finite(range['min'], '$path.range.min');
      }
      if (range.containsKey('max')) {
        max = _finite(range['max'], '$path.range.max');
      }
      if (min != null && max != null && min >= max) {
        _fail(ProfileValidationCode.range, '$path.range');
      }
    }
    return VehicleProfileSignal(
      id: id,
      label: _string(signal['label'], '$path.label'),
      pid: '01$pidByte',
      unit: unit,
      updateGroup: group,
      decodeNumber: decodeNumber,
      decodeText: decodeText,
      min: min,
      max: max,
      localizedLabels: _labels(signal, path),
    );
  }

  (PidDecoder?, String? Function(Uint8List)?) _decoder(
    Object? value,
    String path,
  ) {
    const bad = ProfileValidationCode.decoder;
    if (value is! Map<String, Object?>) _fail(bad, path);
    void fields(Set<String> names) =>
        _object(value, path, {'type', ...names}, code: bad);
    int index(Object? position, String field) =>
        _integer(position, '$path.$field', 0, maxByteIndex, bad);
    double number(String key) => _finite(value[key], '$path.$key', code: bad);
    switch (value['type']) {
      case 'formula' || 'formula_ast':
        fields({'expression'});
        final expression = value['expression'];
        final formula = expression is String
            ? const SafeFormulaEvaluator().compile(expression)
            : null;
        if (formula == null) {
          _fail(ProfileValidationCode.formula, '$path.expression');
        }
        return (formula.evaluate, null);
      case 'u8' || 'u8_minus' || 'bit_field' || 'scaled_range':
        final type = value['type'];
        fields(switch (type) {
          'u8_minus' => {'byte', 'offset'},
          'bit_field' => {'byte', 'mask', 'shift'},
          'scaled_range' => {'byte', 'min', 'max'},
          _ => {'byte'},
        });
        final byte = index(value['byte'], 'byte');
        double Function(int) decode = (byte) => byte.toDouble();
        if (type == 'u8_minus') {
          final offset = number('offset');
          decode = (byte) => byte - offset;
        } else if (type == 'bit_field') {
          final mask = _integer(value['mask'], '$path.mask', 1, 255, bad);
          final shift = _integer(value['shift'], '$path.shift', 0, 7, bad);
          if ((mask >> shift) == 0 || (mask & ((1 << shift) - 1)) != 0) {
            _fail(bad, '$path.mask');
          }
          decode = (byte) => ((byte & mask) >> shift).toDouble();
        } else if (type == 'scaled_range') {
          final low = number('min');
          final high = number('max');
          if (low >= high) _fail(ProfileValidationCode.range, path);
          decode = (byte) {
            final fraction = byte / 255;
            return low * (1 - fraction) + high * fraction;
          };
        }
        return ((data) => byte < data.length ? decode(data[byte]) : null, null);
      case 'u16_be' || 'u16_le' || 'u16_divide':
        final type = value['type'];
        fields(type == 'u16_divide' ? {'bytes', 'divisor'} : {'bytes'});
        final pair = value['bytes'];
        if (pair is! List || pair.length != 2) _fail(bad, '$path.bytes');
        final a = index(pair[0], 'bytes[0]');
        final b = index(pair[1], 'bytes[1]');
        if (a == b) _fail(bad, '$path.bytes');
        final divisor = type == 'u16_divide' ? number('divisor') : 1.0;
        if (divisor == 0) _fail(bad, '$path.divisor');
        return (
          (data) {
            if (a >= data.length || b >= data.length) return null;
            final high = type == 'u16_le' ? data[b] : data[a];
            final low = type == 'u16_le' ? data[a] : data[b];
            final result = ((high << 8) | low) / divisor;
            return result.isFinite ? result : null;
          },
          null,
        );
      case 'ascii' || 'raw_hex':
        fields({'start', 'length'});
        final start = index(value['start'], 'start');
        final length = _integer(
          value['length'],
          '$path.length',
          1,
          maxByteIndex + 1 - start,
          bad,
        );
        final end = start + length;
        final ascii = value['type'] == 'ascii';
        return (
          null,
          (data) {
            if (end > data.length) return null;
            final bytes = data.sublist(start, end);
            if (ascii) {
              if (bytes.any((byte) => byte < 0x20 || byte > 0x7E)) return null;
              return String.fromCharCodes(bytes);
            }
            return bytes
                .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
                .join()
                .toUpperCase();
          },
        );
      default:
        _fail(bad, '$path.type');
    }
  }

  ProfileCompatibility _compatibility(Object? value) {
    final data = _object(value, 'compatibility', const {
      'protocols',
      'adapterFamilies',
      'vehicleHints',
    });
    List<String> list(String key) {
      if (!data.containsKey(key)) return const [];
      final values = data[key];
      final path = 'compatibility.$key';
      if (values is! List) _fail(ProfileValidationCode.schema, path);
      return List.unmodifiable(values.map((value) => _string(value, path)));
    }

    return ProfileCompatibility(
      protocols: list('protocols'),
      adapterFamilies: list('adapterFamilies'),
      vehicleHints: list('vehicleHints'),
    );
  }

  Map<String, String> _labels(Map<String, Object?> data, String path) {
    if (!data.containsKey('localizedLabels')) return const {};
    final labelsPath = '$path.localizedLabels';
    final labels = _object(data['localizedLabels'], labelsPath, const {
      'en',
      'zh',
      'zh_Hans',
      'zh-Hans',
    });
    final result = <String, String>{};
    for (final entry in labels.entries) {
      final key = entry.key.replaceAll('-', '_');
      if (result.containsKey(key)) {
        _fail(ProfileValidationCode.duplicate, labelsPath);
      }
      result[key] = _string(entry.value, '$labelsPath.$key');
    }
    return Map.unmodifiable(result);
  }

  void _thresholds(Object? values, String path) {
    if (values is! List) _fail(ProfileValidationCode.schema, path);
    for (var i = 0; i < values.length; i++) {
      final itemPath = '$path[$i]';
      final threshold = _object(values[i], itemPath, const {
        'op',
        'value',
        'severity',
      });
      if (!const {'gte', 'gt', 'lt', 'lte', 'eq'}.contains(threshold['op']) ||
          !const {'warning', 'critical'}.contains(threshold['severity'])) {
        _fail(ProfileValidationCode.schema, itemPath);
      }
      _finite(threshold['value'], '$itemPath.value');
    }
  }

  void _validateLayout(Object? value) {
    if (value is! Map<String, Object?>) {
      _fail(ProfileValidationCode.schema, 'layout');
    }
    // Layouts are retained for export and validated by the dashboard schema.
    try {
      final preset = DashboardPreset.fromJson(value);
      if (!const DashboardPresetValidator().validate(preset).isValid) {
        _fail(ProfileValidationCode.schema, 'layout');
      }
    } on TypeError {
      _fail(ProfileValidationCode.schema, 'layout');
    } on ArgumentError {
      _fail(ProfileValidationCode.schema, 'layout');
    } on UnsupportedError {
      _fail(ProfileValidationCode.schema, 'layout');
    } on FormatException {
      _fail(ProfileValidationCode.schema, 'layout');
    }
  }

  Map<String, Object?> _object(
    Object? value,
    String path,
    Set<String> keys, {
    ProfileValidationCode code = ProfileValidationCode.schema,
  }) {
    if (value is! Map<String, Object?> || !value.keys.every(keys.contains)) {
      _fail(code, path);
    }
    return value;
  }

  String _identifier(Object? value, String path) {
    if (value is! String || _id.firstMatch(value)?.end != value.length) {
      _fail(ProfileValidationCode.id, path);
    }
    return value;
  }

  String _string(Object? value, String path, {int max = 256}) {
    if (value is! String || value.length > max || value.trim().isEmpty) {
      _fail(ProfileValidationCode.schema, path);
    }
    return value;
  }

  int _integer(
    Object? value,
    String path,
    int min,
    int max,
    ProfileValidationCode code,
  ) {
    if (value is! int || value < min || value > max) _fail(code, path);
    return value;
  }

  double _finite(
    Object? value,
    String path, {
    ProfileValidationCode code = ProfileValidationCode.range,
  }) {
    if (value is! num || !value.isFinite) _fail(code, path);
    return value.toDouble();
  }
}

Never _fail(ProfileValidationCode code, [String path = r'$']) =>
    throw ProfileValidationException(code, path);

// Cap nesting and allocations before the Dart decoder constructs the JSON
// tree. The decoder still checks the complete grammar.
void _checkProfileJsonBudgets(String text) {
  final stack = <Set<String>?>[];
  var nodes = 0;
  var i = 0;

  void countNode() {
    if (++nodes > VehicleProfileImportService.maxNodes) {
      _fail(ProfileValidationCode.nodeCount);
    }
  }

  while (i < text.length) {
    final char = text.codeUnitAt(i++);
    switch (char) {
      case 0x7B || 0x5B: // { [
        stack.add(char == 0x7B ? <String>{} : null);
        if (stack.length > VehicleProfileImportService.maxDepth) {
          _fail(ProfileValidationCode.depth);
        }
        countNode();
      case 0x7D || 0x5D: // } ]
        if (stack.isEmpty) _fail(ProfileValidationCode.json);
        stack.removeLast();
      case 0x22: // "
        final start = i - 1;
        var closed = false;
        while (i < text.length) {
          final next = text.codeUnitAt(i++);
          if (next == 0x5C) {
            i++;
          } else if (next == 0x22) {
            closed = true;
            break;
          }
        }
        if (!closed) _fail(ProfileValidationCode.json);
        final end = i;
        while (i < text.length && text.codeUnitAt(i) <= 32) {
          i++;
        }
        if (stack.isNotEmpty &&
            stack.last != null &&
            i < text.length &&
            text.codeUnitAt(i) == 0x3A) {
          final key = jsonDecode(text.substring(start, end)) as String;
          if (!stack.last!.add(key)) _fail(ProfileValidationCode.duplicate);
        } else {
          countNode();
        }
      default:
        if (char <= 32 || char == 0x2C || char == 0x3A) continue;
        countNode();
        while (i < text.length) {
          final next = text.codeUnitAt(i);
          if (next <= 32 || ',:{}[]"'.contains(text[i])) break;
          i++;
        }
    }
  }
}
