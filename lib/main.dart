import 'package:flutter/material.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(createAppDependencies(child: const ObdDashboardApp()));
}
