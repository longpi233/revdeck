import 'package:flutter/services.dart';

/// Android-first text file picker for dashboard imports and drive log exports.
///
/// The picker intentionally returns text rather than a path so the feature
/// layer never needs storage permissions or direct file access. The native
/// side uses ACTION_OPEN_DOCUMENT and enforces the same 2 MiB input budget as
/// the dashboard JSON parser.
abstract interface class DashboardTextFilePicker {
  Future<String?> pickTextFile();

  /// Returns true after writing the file, and null if the user cancels.
  /// Unsupported platforms surface [MissingPluginException].
  Future<bool?> saveTextFile({
    required String suggestedName,
    required String mimeType,
    required String content,
  });
}

class MethodChannelDashboardTextFilePicker implements DashboardTextFilePicker {
  MethodChannelDashboardTextFilePicker({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('obd_dashboard/files');

  final MethodChannel _channel;

  @override
  Future<String?> pickTextFile() async {
    try {
      return await _channel.invokeMethod<String>('pickTextFile');
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool?> saveTextFile({
    required String suggestedName,
    required String mimeType,
    required String content,
  }) => _channel.invokeMethod<bool>('saveTextFile', {
    'suggestedName': suggestedName,
    'mimeType': mimeType,
    'content': content,
  });
}
