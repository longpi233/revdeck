import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';

class BundledAssetLoader {
  Future<DashboardLayout> loadDefaultLayout() async {
    final source = await rootBundle.loadString(
      'assets/dashboard_templates/default-driving.json',
    );
    return DashboardLayout.fromJsonString(source);
  }

  Future<Map<String, Object?>> loadDemoProfile() async {
    final source = await rootBundle.loadString(
      'assets/profiles/demo.generic-obd.obdprofile.json',
    );
    return jsonDecode(source) as Map<String, Object?>;
  }
}
