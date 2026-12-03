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
    this.payloadFrames,
  });

  final String requestId;
  final Uint8List payload;
  final String rawText;
  final Duration latency;
  final ResponseQuality quality;

  /// Positive ECU responses kept separate when an exchange returns several.
  /// Mode 01 frames contain PID data. DTC frames include the response service.
  final List<Uint8List>? payloadFrames;
}

/// The protocol engine is a domain boundary. A later Kotlin/Rust implementation
/// can satisfy this contract without changing dashboard widgets.
abstract interface class ObdProtocolEngine {
  Future<void> initialize();
  Future<ObdResponse> execute(ObdRequest request);
  Future<void> close();
}

/// Dedicated diagnostic operation kept outside generic request execution.
abstract interface class ObdDtcClearEngine {
  Future<ObdResponse> clearDiagnosticCodes({
    required void Function() beforeSend,
    Duration timeout = const Duration(seconds: 2),
  });
}

/// Optional lifecycle extension for engines that push transport termination
/// immediately rather than waiting for the next polling exchange.
abstract interface class ObdProtocolTermination {
  /// Completes with the fatal error or close reason once the underlying
  /// transport or engine terminates. Never completes with an uncaught error.
  Future<Object> get terminated;
}
