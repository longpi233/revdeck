import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('migrates the legacy single preset into a project library', () async {
    final legacy = DashboardPreset.demo();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'dashboard.preset.v2': legacy.toJsonString(),
    });
    final repository = LocalDashboardPresetRepository();

    final library = await repository.loadLibrary();
    final preferences = await SharedPreferences.getInstance();

    expect(library.presets, hasLength(1));
    expect(library.activePresetId, legacy.id);
    expect(preferences.getString('dashboard.library.v3'), isNotNull);
  });

  test(
    'round-trips multiple dashboard projects and the active project',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repository = LocalDashboardPresetRepository();
      final first = DashboardPreset.demo();
      final second = first.copyWith(id: 'second', name: 'Second');

      await repository.saveLibrary(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[first, second],
          activePresetId: second.id,
        ),
      );
      final restored = await repository.loadLibrary();

      expect(restored.presets, hasLength(2));
      expect(restored.activePresetId, second.id);
      expect(restored.activePreset.name, 'Second');
    },
  );
}
