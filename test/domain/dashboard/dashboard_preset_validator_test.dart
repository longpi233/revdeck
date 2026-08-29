import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_validator.dart';

void main() {
  test('rejects non-square and invalid grid policies', () {
    final preset = DashboardPreset.demo().copyWith(
      grid: DashboardPreset.demo().grid.copyWith(
        cellShape: 'rectangle',
        centering: 'fit',
        gap: -1,
      ),
    );

    final result = const DashboardPresetValidator().validate(preset);

    expect(result.isValid, isFalse);
    expect(result.errors, contains('grid.cellShape must be square'));
    expect(result.errors, contains('grid.centering must be symmetric_clip'));
    expect(result.errors, contains('grid.gap cannot be negative'));
  });

  test(
    'reports runtime overflow as a warning instead of rewriting coordinates',
    () {
      final result = const DashboardPresetValidator().validate(
        DashboardPreset.demo(),
        runtimeColumns: 20,
        runtimeRows: 10,
      );

      expect(result.isValid, isTrue);
      expect(result.warnings, isNotEmpty);
      expect(
        result.warnings.any((warning) => warning.contains('runtime')),
        isTrue,
      );
    },
  );

  test('rejects duplicate page and item ids', () {
    final page = DashboardPage(
      id: 'same',
      name: 'Same',
      order: 0,
      items: const <DashboardItem>[
        DashboardItem(
          id: 'same-item',
          type: 'numeric_value',
          rect: DashboardRect(x: 0, y: 0, w: 1, h: 1),
        ),
        DashboardItem(
          id: 'same-item',
          type: 'numeric_value',
          rect: DashboardRect(x: 1, y: 0, w: 1, h: 1),
        ),
      ],
    );
    final preset = DashboardPreset.demo().copyWithPages(<DashboardPage>[
      page,
      page.copyWith(order: 1),
    ], activePageId: 'same');

    final result = const DashboardPresetValidator().validate(preset);

    expect(result.isValid, isFalse);
    expect(
      result.errors.any((error) => error.contains('duplicate page id')),
      isTrue,
    );
    expect(
      result.errors.any((error) => error.contains('duplicate item id')),
      isTrue,
    );
  });
}
