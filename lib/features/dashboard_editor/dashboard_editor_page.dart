import 'package:flutter/material.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page.dart';

/// Compatibility route for directly opening the WYSIWYG dashboard editor.
/// Editing now uses the exact same full-screen canvas as the driving runtime.
class DashboardEditorPage extends StatelessWidget {
  const DashboardEditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardRuntimeScreen(
      initialEditMode: true,
      popWhenEditingEnds: true,
    );
  }
}
