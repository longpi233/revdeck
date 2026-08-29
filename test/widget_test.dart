import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/features/dashboard/dashboard_page.dart';

void main() {
  testWidgets('renders the dashboard shell', (tester) async {
    await tester.pumpWidget(
      createAppDependencies(child: const ObdDashboardApp()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
  });
}
