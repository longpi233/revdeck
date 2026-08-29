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

  test('normalizes composite children from normalized rectangles', () {
    final preset = DashboardPreset.fromJson(<String, dynamic>{
      'schemaVersion': 2,
      'type': 'dashboard_preset',
      'id': 'composite',
      'name': 'Composite',
      'grid': <String, dynamic>{
        'sizingMode': 'adaptive_target_density',
        'targetShortAxisCells': 80,
        'cellShape': 'square',
        'centering': 'symmetric_clip',
        'designSpace': <String, dynamic>{'columns': 80, 'rows': 40},
      },
      'pages': <dynamic>[
        <String, dynamic>{
          'id': 'main',
          'name': 'Main',
          'items': <dynamic>[
            <String, dynamic>{
              'id': 'composite',
              'type': 'composite_gauge',
              'rect': <String, dynamic>{'x': 0, 'y': 0, 'w': 40, 'h': 20},
              'children': <dynamic>[
                <String, dynamic>{
                  'id': 'inner',
                  'type': 'numeric_value',
                  'rect': <String, dynamic>{
                    'left': 0.25,
                    'top': 0.2,
                    'width': 0.5,
                    'height': 0.3,
                  },
                },
              ],
            },
          ],
        },
      ],
    });

    final child = preset.activePage.items.single.children.single;
    expect(child.rect.x, 25);
    expect(child.rect.y, 20);
    expect(child.rect.w, 50);
    expect(child.rect.h, 30);
  });
}
