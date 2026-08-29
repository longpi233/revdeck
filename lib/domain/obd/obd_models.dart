import 'dart:typed_data';

enum ResponseQuality { good, timeout, malformed, unsupported, negative }

class ObdRequest {
  const ObdRequest({
    required this.requestId,
    required this.service,
    this.pid,
    this.rawBytes,
    this.timeout = const Duration(seconds: 2),
    this.priority = 0,
    this.userInitiated = false,
  });

  final String requestId;
  final String service;
  final String? pid;
  final List<int>? rawBytes;
  final Duration timeout;
  final int priority;
  final bool userInitiated;
}

class ObdResponse {
  const ObdResponse({
    required this.requestId,
    required this.payload,
    required this.rawText,
    required this.latency,
    required this.quality,
  });

  final String requestId;
  final Uint8List payload;
  final String rawText;
  final Duration latency;
  final ResponseQuality quality;
}

/// The protocol engine is a domain boundary. A later Kotlin/Rust implementation
/// can satisfy this contract without changing dashboard widgets.
abstract interface class ObdProtocolEngine {
  Future<void> initialize();
  Future<ObdResponse> execute(ObdRequest request);
  Future<void> close();
}
