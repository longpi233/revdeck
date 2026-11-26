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

  testWidgets(
    'trip summary persists the custom name and show-name toggle',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<DashboardItemEditResult?>? editResult;
      const item = DashboardItem(
        id: 'trip',
        type: 'trip_summary',
        rect: DashboardRect(x: 0, y: 0, w: 4, h: 2),
        bindings: <String, String>{},
        settings: <String, dynamic>{},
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
      final nameField = find.widgetWithText(TextField, 'Custom display name');
      for (var attempt = 0; attempt < 5 && nameField.evaluate().isEmpty; attempt++) {
        await tester.drag(form, const Offset(0, -160));
        await tester.pumpAndSettle();
      }
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'My trip');

      final showNameToggle = find.widgetWithText(SwitchListTile, 'Show name');
      for (var attempt = 0;
          attempt < 5 && showNameToggle.evaluate().isEmpty;
          attempt++) {
        await tester.drag(form, const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      expect(showNameToggle, findsOneWidget);
      await tester.tap(showNameToggle);
      await tester.pumpAndSettle();

      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save dashboard'));
      await tester.pumpAndSettle();

      final result = await editResult;
      expect(result?.action, DashboardItemEditAction.save);
      expect(result?.item?.settings['label'], 'My trip');
      expect(result?.item?.settings['showName'], isFalse);
    },
  );

  testWidgets(
    'composite slot editing expands inline and persists slot changes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<DashboardItemEditResult?>? editResult;
      const item = DashboardItem(
        id: 'cluster',
        type: 'composite_gauge',
        rect: DashboardRect(x: 0, y: 0, w: 6, h: 3),
        bindings: <String, String>{},
        settings: <String, dynamic>{'template': 'classic_quad'},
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
      final slotHandle = find.byIcon(Icons.tune).first;
      for (var attempt = 0; attempt < 5 && slotHandle.evaluate().isEmpty; attempt++) {
        await tester.drag(form, const Offset(0, -160));
        await tester.pumpAndSettle();
      }
      // Expand the first slot inline — no nested modal route is involved.
      await tester.tap(slotHandle);
      await tester.pumpAndSettle();

      final slotLabelField = find.widgetWithText(TextField, 'Slot label');
      for (var attempt = 0;
          attempt < 5 && slotLabelField.evaluate().isEmpty;
          attempt++) {
        await tester.drag(form, const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      expect(slotLabelField, findsOneWidget);
      await tester.enterText(slotLabelField, 'Tach');
      await tester.pumpAndSettle();

      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save dashboard'));
      await tester.pumpAndSettle();

      final result = await editResult;
      expect(result?.action, DashboardItemEditAction.save);
      final slots = result?.item?.settings['slots'] as Map<dynamic, dynamic>?;
      expect(slots, isNotNull);
      final rpm = slots!['rpm'] as Map<dynamic, dynamic>;
      expect(rpm['label'], 'Tach');
    },
  );
}
