import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('renders the interactive dashboard editor', (tester) async {
    await tester.pumpWidget(
      createAppDependencies(
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DashboardEditorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DashboardEditorPage), findsOneWidget);
    expect(find.text('Grid overlay'), findsOneWidget);
    expect(find.text('Add widget'), findsOneWidget);
  });
}
