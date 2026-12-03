import 'package:obd_dashboard/domain/diagnostics/diagnostic_models.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_response_frames.dart';

enum ObdDtcMode {
  stored('03', 0x43),
  pending('07', 0x47),
  permanent('0A', 0x4A);

  const ObdDtcMode(this.command, this.responseService);

  final String command;
  final int responseService;
}

abstract final class ObdDtcDecoder {
  /// Decodes a cleaned ELM reply or throws [FormatException] for a bad frame.
  /// [can] can disambiguate zero-padded single-frame replies when known.
  static List<DtcRecord> decode(
    ObdDtcMode mode,
    String rawText, {
    DateTime? readAt,
    bool? can,
  }) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim().toUpperCase())
        .where((line) => line.isNotEmpty && line != mode.command)
        .toList();
    if (lines.length == 1 && lines.single == 'NO DATA') return const [];
    if (lines.isEmpty) throw const FormatException('Missing DTC response');
    final negative = RegExp('^7F[ \\t]*${mode.command}[ \\t]*[0-9A-F]{2}\$');
    return decodeFrames(
      mode,
      parseElmResponseFrames(lines.where((line) => !negative.hasMatch(line))),
      readAt: readAt,
      can: can,
    );
  }

  static List<DtcRecord> decodeFrames(
    ObdDtcMode mode,
    Iterable<ElmResponseFrame> frames, {
    DateTime? readAt,
    bool? can,
  }) {
    final timestamp = readAt ?? DateTime.now();
    final records = <String, DtcRecord>{};
    var hasFrame = false;
    for (final frame in frames) {
      hasFrame = true;
      final bytes = frame.bytes;
      if (bytes.length < 2 || bytes.first != mode.responseService) {
        throw const FormatException('Unexpected DTC response service');
      }
      final counted = frame.segmented || (can ?? bytes.length.isEven);
      final start = counted ? 2 : 1;
      final end = counted ? start + bytes[1] * 2 : bytes.length;
      if (end > bytes.length ||
          (counted && bytes.skip(end).any((byte) => byte != 0)) ||
          (!counted && (bytes.length > 7 || (end - start).isOdd))) {
        throw const FormatException('Invalid DTC response length');
      }
      for (var i = start; i < end; i += 2) {
        final word = (bytes[i] << 8) | bytes[i + 1];
        if (word == 0) continue;
        final family = 'PCBU'[word >> 14];
        final digits = (word & 0x3FFF).toRadixString(16).padLeft(4, '0');
        final code = '$family${digits.toUpperCase()}';
        records.putIfAbsent(
          code,
          () => DtcRecord(code: code, status: mode.name, readAt: timestamp),
        );
      }
    }
    if (!hasFrame) throw const FormatException('Missing DTC response');
    return List.unmodifiable(records.values);
  }
}
