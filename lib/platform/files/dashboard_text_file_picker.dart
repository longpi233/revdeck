import 'package:flutter/services.dart';

/// Android-first text file picker used for dashboard JSON imports.
///
/// The picker intentionally returns text rather than a path so the feature
/// layer never needs storage permissions or direct file access. The native
/// side uses ACTION_OPEN_DOCUMENT and enforces the same 2 MiB input budget as
/// the dashboard JSON parser.
abstract interface class DashboardTextFilePicker {
  Future<String?> pickTextFile();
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
}
