import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/features/dashboard/widgets/signal_picker_sheet.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'SignalPickerSheet filters by search query and category and returns selection',
    (tester) async {
      String? pickedSignal;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  pickedSignal = await showSingleSignalPickerSheet(
                    context: context,
                    selectedSignalId: 'engine_rpm',
                  );
                },
                child: const Text('Pick signal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pick signal'));
      await tester.pumpAndSettle();

      // Category chip filtering.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Thermal'));
      await tester.pumpAndSettle();
      expect(find.text('Coolant temperature'), findsOneWidget);
      expect(find.text('Control module voltage'), findsNothing);

      // Switch back to All and search by keyword.
      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('signal-picker-search')),
        'battery_voltage',
      );
      await tester.pumpAndSettle();
      expect(find.text('Control module voltage'), findsOneWidget);
      expect(find.text('Coolant temperature'), findsNothing);

      await tester.tap(find.text('Control module voltage'));
      await tester.pumpAndSettle();
      expect(pickedSignal, 'battery_voltage');
    },
  );
}
