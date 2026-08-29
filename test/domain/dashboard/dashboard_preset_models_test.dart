import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';

void main() {
  test('migrates the v1 layout into a v2 preset with a design space', () {
    const json = <String, dynamic>{
      'schemaVersion': 1,
      'id': 'legacy',
      'name': 'Legacy driving',
      'canvas': <String, dynamic>{'columns': 12, 'rowHeight': 72, 'gap': 12},
      'items': <dynamic>[
        <String, dynamic>{
          'id': 'bar',
          'type': 'linear_bar',
          'rect': <String, dynamic>{'x': 0, 'y': 0, 'w': 4, 'h': 3},
        },
      ],
    };

    final preset = DashboardPreset.fromJson(json);

    expect(preset.schemaVersion, 2);
    expect(preset.source, 'migrated');
    expect(preset.grid.designSpace.columns, 12);
    expect(preset.grid.designSpace.rows, 40);
    expect(preset.activePage.items.single.type, 'horizontal_bar');
    expect(preset.toJson()['grid'], isA<Map<String, dynamic>>());
  });

  test('round-trips a v2 preset without runtime grid snapshots', () {
    final preset = DashboardPreset.demo();
    final restored = DashboardPreset.fromJsonString(preset.toJsonString());

    expect(restored.id, preset.id);
    expect(restored.pages.length, preset.pages.length);
    expect(restored.grid.targetShortAxisCells, 80);
    expect(restored.toJson()['grid'], isNot(contains('columns')));
    expect(restored.toJson()['grid'], isNot(contains('rows')));
  });
}
