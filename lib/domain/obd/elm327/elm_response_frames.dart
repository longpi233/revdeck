import 'dart:typed_data';

final _hexBytes = RegExp(r'^(?:[0-9A-F]{2})+(?:[ \t]+(?:[0-9A-F]{2})+)*$');
final _byteCount = RegExp(r'^[0-9A-F]{3}$');
final _segment = RegExp(r'^([0-9A-F]):[ \t]*(.+)$');

/// One application-layer response with ELM headers off. Numbered CAN
/// segments belong to a single message, whereas plain lines are independent.
class ElmResponseFrame {
  const ElmResponseFrame(this.bytes, {this.segmented = false});

  final Uint8List bytes;
  final bool segmented;
}

List<ElmResponseFrame> parseElmResponseFrames(Iterable<String> rawLines) {
  final frames = <ElmResponseFrame>[];
  List<int>? segments;
  int? declaredLength;
  var nextSegment = 0;

  void finishSegments() {
    final bytes = segments;
    if (bytes == null ||
        (declaredLength != null && bytes.length != declaredLength)) {
      throw const FormatException('Incomplete ELM multi-frame response');
    }
    frames.add(ElmResponseFrame(Uint8List.fromList(bytes), segmented: true));
    segments = null;
    declaredLength = null;
    nextSegment = 0;
  }

  for (final rawLine in rawLines) {
    final line = rawLine.trim().toUpperCase();
    if (line.isEmpty) continue;
    if (_byteCount.hasMatch(line)) {
      if (segments != null) finishSegments();
      if (declaredLength != null) {
        throw const FormatException('Unexpected ELM byte count');
      }
      declaredLength = int.parse(line, radix: 16);
      continue;
    }

    final segment = _segment.firstMatch(line);
    if (segment == null) {
      if (segments != null) finishSegments();
      if (declaredLength != null) {
        throw const FormatException('Missing ELM numbered segments');
      }
      frames.add(ElmResponseFrame(Uint8List.fromList(_bytes(line))));
      continue;
    }

    final index = int.parse(segment[1]!, radix: 16);
    if (index == 0 && nextSegment != 0 && declaredLength == null) {
      finishSegments();
    }
    if (index != nextSegment) {
      throw const FormatException('Out-of-order ELM segment');
    }
    final buffer = segments ??= <int>[];
    buffer.addAll(_bytes(segment[2]!));
    nextSegment = (nextSegment + 1) & 0xF;
    final length = declaredLength;
    if (length != null && buffer.length >= length) finishSegments();
  }
  if (segments != null || declaredLength != null) finishSegments();
  return frames;
}

List<int> _bytes(String line) {
  if (!_hexBytes.hasMatch(line)) {
    throw const FormatException('Invalid headerless ELM response');
  }
  final hex = line.replaceAll(RegExp(r'[ \t]+'), '');
  return [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
}
