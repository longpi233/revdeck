import 'package:flutter/material.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class DashboardEditorPage extends StatelessWidget {
  const DashboardEditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dashboardEditor)),
      body: Center(child: Text(l10n.dashboardEditorScaffoldBody)),
    );
  }
}
