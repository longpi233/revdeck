import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_commands.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_history.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_editor_reducer.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/canvas/flutter_grid_transform.dart';

void main() {
  var idCounter = 0;
  late DashboardEditorReducer reducer;

  setUp(() {
    idCounter = 0;
    reducer = DashboardEditorReducer(
      idGenerator: (prefix) => '$prefix-${++idCounter}',
    );
  });

  test(
    'applies item add, move, lock, layer reorder, duplicate, and remove',
    () {
      var preset = DashboardPreset.blank(id: 'test', name: 'Test');

      final added = reducer.apply(
        preset,
        const AddItemCommand(type: 'arc_gauge'),
      );
      expect(added.changed, isTrue);
      expect(added.selectedItemId, 'arc-gauge-1');
      preset = added.preset;
      final gauge = preset.activePage.items.single;
      // Default min/max/redline are derived from SignalCatalog.engineRpm.
      expect(gauge.settings['min'], 0);
      expect(gauge.settings['max'], 8000);
      expect(gauge.settings['redline'], 6500);

      final moved = reducer.apply(
        preset,
        const MoveItemCommand(
          itemId: 'arc-gauge-1',
          rect: DashboardRect(x: 12, y: 6, w: 28, h: 28),
        ),
      );
      expect(moved.changed, isTrue);
      preset = moved.preset;
      expect(preset.activePage.items.single.rect.x, 12);

      // Locked items ignore move and resize commands.
      preset = reducer
          .apply(preset, const ToggleItemLockCommand('arc-gauge-1'))
          .preset;
      expect(preset.activePage.items.single.locked, isTrue);
      final ignoredMove = reducer.apply(
        preset,
        const MoveItemCommand(
          itemId: 'arc-gauge-1',
          rect: DashboardRect(x: 0, y: 0, w: 28, h: 28),
        ),
      );
      expect(ignoredMove.changed, isFalse);

      // Unlock, duplicate, and reorder z-index layers.
      preset = reducer
          .apply(preset, const ToggleItemLockCommand('arc-gauge-1'))
          .preset;
      final duplicated = reducer.apply(
        preset,
        const DuplicateItemCommand('arc-gauge-1'),
      );
      expect(duplicated.changed, isTrue);
      preset = duplicated.preset;
      expect(preset.activePage.items, hasLength(2));

      final sentToBack = reducer.apply(
        preset,
        ReorderItemLayerCommand(
          itemId: duplicated.selectedItemId!,
          direction: LayerMoveDirection.toBack,
        ),
      );
      expect(sentToBack.changed, isTrue);
      preset = sentToBack.preset;
      final copyItem = preset.activePage.items.firstWhere(
        (i) => i.id == duplicated.selectedItemId,
      );
      expect(copyItem.zIndex, 0);

      final removed = reducer.apply(
        preset,
        const RemoveItemCommand('arc-gauge-1'),
      );
      expect(removed.changed, isTrue);
      expect(removed.preset.activePage.items, hasLength(1));
    },
  );

  test('manages pages and tracks dirty history accurately', () {
    final base = DashboardPreset.blank(id: 'deck', name: 'Deck');
    var history = DashboardEditorHistory.initial(base);
    expect(history.hasUnsavedChanges, isFalse);

    final addedPage = reducer.apply(
      history.current,
      const AddPageCommand(name: 'Telemetry 2'),
    );
    history = history.record(addedPage.preset);
    expect(history.current.pages, hasLength(2));
    expect(history.hasUnsavedChanges, isTrue);

    // Selecting another page is transient and does not push to undo stack.
    final selectedMain = reducer.apply(
      history.current,
      const SelectPageCommand('main'),
    );
    history = history.replaceTransient(selectedMain.preset);
    expect(history.current.activePageId, 'main');

    // Undo removes the added page and returns to clean baseline.
    history = history.undo();
    expect(history.current.pages, hasLength(1));
    expect(history.hasUnsavedChanges, isFalse);
  });

  test('rejects invalid grid policy updates without mutating preset', () {
    final base = DashboardPreset.demo();
    final badPolicy = base.grid.copyWith(gap: -5);
    final result = reducer.apply(base, UpdateGridPolicyCommand(badPolicy));

    expect(result.isValid, isFalse);
    expect(result.changed, isFalse);
    expect(result.validationErrors, isNotEmpty);
    expect(result.preset.grid.gap, 0);
  });

  test('places new items centered by default and exactly on long-press offset', () {
    final base = DashboardPreset.blank(id: 'pos', name: 'Pos');
    final transform = FlutterGridTransform(base.grid);
    final metrics = transform.resolve(const Size(400, 800));

    final centeredAdd = reducer.apply(
      base,
      AddItemCommand(type: 'numeric_value', metrics: metrics),
    );
    final centeredRect = centeredAdd.preset.activePage.items.single.rect;
    expect(centeredRect.x, greaterThan(4));
    expect(centeredRect.y, greaterThan(4));

    final pressOffset = Offset(metrics.viewport.width * 0.8, metrics.viewport.height * 0.8);
    final targetRect = transform.rectCenteredAtPixel(
      pressOffset,
      width: 20,
      height: 10,
      metrics: metrics,
      minWidth: 6,
      minHeight: 4,
    );
    final exactAdd = reducer.apply(
      base,
      AddItemCommand(
        type: 'numeric_value',
        rect: targetRect,
        exactPlacement: true,
        metrics: metrics,
      ),
    );
    expect(exactAdd.preset.activePage.items.single.rect, targetRect);
    expect(exactAdd.preset.activePage.items.single.rect.x, greaterThan(10));
    expect(exactAdd.preset.activePage.items.single.rect.y, greaterThan(20));
  });
}
