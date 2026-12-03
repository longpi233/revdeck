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

  testWidgets('trip summary persists the custom name and show-name toggle', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const item = DashboardItem(
      id: 'trip',
      type: 'trip_summary',
      rect: DashboardRect(x: 0, y: 0, w: 32, h: 12),
      bindings: <String, String>{},
      settings: <String, dynamic>{},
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

    final form = find.byKey(
      const ValueKey<String>('dashboard-item-editor-form'),
    );
    final nameField = find.widgetWithText(TextField, 'Custom display name');
    for (
      var attempt = 0;
      attempt < 5 && nameField.evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(form, const Offset(0, -160));
      await tester.pumpAndSettle();
    }
    expect(nameField, findsOneWidget);
    await tester.enterText(nameField, 'My trip');

    final showNameToggle = find.widgetWithText(SwitchListTile, 'Show name');
    for (
      var attempt = 0;
      attempt < 5 && showNameToggle.evaluate().isEmpty;
      attempt++
    ) {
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

    final saved = editor.activePage.items.single;
    expect(saved.settings['label'], 'My trip');
    expect(saved.settings['showName'], isFalse);
  });

  testWidgets(
    'composite slot editing expands inline and persists slot changes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const item = DashboardItem(
        id: 'cluster',
        type: 'composite_gauge',
        rect: DashboardRect(x: 0, y: 0, w: 64, h: 34),
        bindings: <String, String>{},
        settings: <String, dynamic>{'template': 'classic_quad'},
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

      final form = find.byKey(
        const ValueKey<String>('dashboard-item-editor-form'),
      );
      final slotHandle = find.byIcon(Icons.tune).first;
      for (
        var attempt = 0;
        attempt < 5 && slotHandle.evaluate().isEmpty;
        attempt++
      ) {
        await tester.drag(form, const Offset(0, -160));
        await tester.pumpAndSettle();
      }
      // Expand the first slot inline — no nested modal route is involved.
      await tester.tap(slotHandle);
      await tester.pumpAndSettle();

      final slotLabelField = find.widgetWithText(TextField, 'Slot label');
      for (
        var attempt = 0;
        attempt < 5 && slotLabelField.evaluate().isEmpty;
        attempt++
      ) {
        await tester.drag(form, const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      expect(slotLabelField, findsOneWidget);
      await tester.enterText(slotLabelField, 'Tach');
      await tester.pumpAndSettle();

      final warningField = find.widgetWithText(
        TextFormField,
        'Warning threshold',
      );
      for (
        var attempt = 0;
        attempt < 5 && warningField.evaluate().isEmpty;
        attempt++
      ) {
        await tester.drag(form, const Offset(0, -140));
        await tester.pumpAndSettle();
      }
      expect(warningField, findsOneWidget);
      await tester.enterText(warningField, '4800');
      await tester.pumpAndSettle();

      final transparentBtn = find.byTooltip('Toggle transparent preview');
      expect(transparentBtn, findsOneWidget);
      await tester.tap(transparentBtn);
      await tester.pumpAndSettle();

      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save dashboard'));
      await tester.pumpAndSettle();

      final saved = editor.activePage.items.single;
      final slots = saved.settings['slots'] as Map<dynamic, dynamic>?;
      expect(slots, isNotNull);
      final rpm = slots!['rpm'] as Map<dynamic, dynamic>;
      expect(rpm['label'], 'Tach');
      expect(rpm['warningAt'], 4800);
    },
  );

  testWidgets(
    'inspector previews changes live and cancel/close reverts both data and layout edits uniformly',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(560, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const item = DashboardItem(
        id: 'gauge-live',
        type: 'numeric_value',
        rect: DashboardRect(x: 4, y: 4, w: 20, h: 10),
        bindings: <String, String>{'value': 'vehicle_speed'},
        settings: <String, dynamic>{
          'label': 'Original',
          'min': 0,
          'max': 240,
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

      // Open #1 and edit both Data (label) and Layout (X) -> verify live update & cancel rollback.
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();

      final labelField = find.widgetWithText(TextField, 'Custom display name');
      await tester.enterText(labelField, 'LiveDraft');
      await tester.pumpAndSettle();
      expect(editor.activePage.items.single.settings['label'], 'LiveDraft');

      await tester.tap(find.text('Layout'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Column (X) +1'));
      await tester.pumpAndSettle();
      expect(editor.activePage.items.single.rect.x, 5);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(editor.activePage.items.single.settings['label'], 'Original');
      expect(editor.activePage.items.single.rect.x, 4);

      // Open #2, make changes, Save -> commits atomically as one undo step.
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Custom display name'),
        'Committed',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Layout'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Column (X) +1'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save dashboard'));
      await tester.pumpAndSettle();
      expect(editor.activePage.items.single.settings['label'], 'Committed');
      expect(editor.activePage.items.single.rect.x, 5);

      editor.undo();
      expect(editor.activePage.items.single.settings['label'], 'Original');
      expect(editor.activePage.items.single.rect.x, 4);
    },
  );
}
