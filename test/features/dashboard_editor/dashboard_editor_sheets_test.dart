import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard_editor/panels/item_inspector_panel.dart';
import 'package:obd_dashboard/features/dashboard_editor/state/dashboard_editor_controller.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

void main() {
  for (final maximum in ['10000', '-1']) {
    testWidgets(
      'validates vertical bar maximum $maximum on a narrow screen without errors',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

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
        final preset = DashboardPreset.demo().copyWithPages(<DashboardPage>[
          const DashboardPage(
            id: 'main',
            name: 'Main',
            order: 0,
            items: <DashboardItem>[item],
          ),
        ], activePageId: 'main');
        final editor = DashboardEditorController(
          initialPreset: preset,
          onPersist: (_) async => true,
        );
        addTearDown(editor.dispose);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () {
                    showItemInspectorSheet(
                      context: context,
                      editor: editor,
                      item: item,
                    );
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

        // Switch to Display tab where numeric range fields live.
        await tester.tap(find.text('Display'));
        await tester.pumpAndSettle();

        final maximumField = find.byKey(
          const ValueKey<String>('dashboard-item-max-field'),
        );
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
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('dashboard-settings-error')),
            ),
          ).pop();
          await tester.pumpAndSettle();
          expect(editor.activePage.items.single.settings['max'], 8000);
          expect(tester.takeException(), isNull);
          return;
        }
        expect(editor.activePage.items.single.settings['max'], 10000);
      },
    );
  }
}
