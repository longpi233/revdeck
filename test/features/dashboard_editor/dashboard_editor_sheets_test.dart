import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/features/dashboard_editor/dashboard_editor_sheets.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  for (final maximum in ['10000', '-1']) {
    testWidgets(
      'validates vertical bar maximum $maximum on a narrow screen without errors',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        Future<DashboardItemEditResult?>? editResult;
        const item = DashboardItem(
          id: 'vertical-rpm',
          type: 'vertical_bar',
          rect: DashboardRect(x: 0, y: 0, w: 12, h: 28),
          bindings: <String, String>{'value': 'engine_rpm'},
          settings: <String, dynamic>{
            'min': 0,
            'max': 8000,
            'precision': 0,
            'showName': true,
            'showValue': true,
            'showUnit': true,
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () {
                    editResult = showDashboardItemEditor(context, item);
                  },
                  child: const Text('Open editor'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open editor'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final form = find.byKey(
          const ValueKey<String>('dashboard-item-editor-form'),
        );
        final maximumField = find.byKey(
          const ValueKey<String>('dashboard-item-max-field'),
        );
        expect(form, findsOneWidget);
        for (
          var attempt = 0;
          attempt < 5 && maximumField.evaluate().isEmpty;
          attempt++
        ) {
          await tester.drag(form, const Offset(0, -220));
          await tester.pumpAndSettle();
        }
        expect(maximumField, findsOneWidget);
        await tester.enterText(maximumField, maximum);
        await tester.pump();
        expect(tester.takeException(), isNull);

        tester.testTextInput.hide();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save dashboard'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        if (maximum == '-1') {
          expect(
            find.byKey(const ValueKey<String>('dashboard-settings-error')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('dashboard-item-editor-form')),
            findsOneWidget,
          );
          // Dismiss through the route, allowing the controller-owning State to dispose.
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('dashboard-settings-error')),
            ),
          ).pop();
          await tester.pumpAndSettle();
          expect(await editResult, isNull);
          expect(tester.takeException(), isNull);
          return;
        }
        final result = await editResult;
        expect(result?.action, DashboardItemEditAction.save);
        expect(result?.item?.settings['max'], 10000);
      },
    );
  }
}
