import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('renders the full-screen WYSIWYG dashboard editor', (
    tester,
  ) async {
    await tester.pumpWidget(
      createAppDependencies(
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DashboardEditorPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(DashboardEditorPage), findsOneWidget);
    expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
    expect(find.byTooltip('Add widget'), findsOneWidget);
    expect(find.byTooltip('Restore'), findsOneWidget);
  });
}
