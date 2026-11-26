import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_projects_page.dart';

void main() {
  testWidgets(
    'renaming a dashboard project does not use a disposed text controller',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DashboardPresetsPage), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename dashboard').last);
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Renamed dashboard');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Renamed dashboard'), findsOneWidget);
      expect(repository.library.presets.single.name, 'Renamed dashboard');
    },
  );

  testWidgets(
    'creating a dashboard project does not use a disposed text controller',
    (tester) async {
      final demo = DashboardPreset.demo();
      final repository = _MemoryDashboardRepository(
        DashboardPresetLibrary(
          presets: <DashboardPreset>[demo],
          activePresetId: demo.id,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dashboardPresetRepositoryProvider.overrideWithValue(repository),
          ],
          child: const ObdDashboardApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('New dashboard'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New project');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('New project'), findsOneWidget);
      expect(
        repository.library.presets.any((p) => p.name == 'New project'),
        isTrue,
      );
    },
  );
}

class _MemoryDashboardRepository implements DashboardPresetRepository {
  _MemoryDashboardRepository(this.library);

  DashboardPresetLibrary library;

  @override
  Future<void> clearSaved() async {}

  @override
  Future<DashboardPresetLibrary> loadLibrary() async => library;

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) async {
    this.library = library;
  }
}
