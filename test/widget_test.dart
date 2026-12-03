import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/app.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_projects_page.dart';
import 'package:obd_dashboard/features/dashboard/presentation/dashboard_runtime_page.dart';

void main() {
  testWidgets('manages and starts a dashboard project', (tester) async {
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
    expect(find.byIcon(Icons.play_arrow), findsWidgets);

    await tester.tap(find.byIcon(Icons.play_arrow).first);
    await tester.pumpAndSettle();

    expect(find.byType(DashboardRuntimeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('app shell switches to navigation rail in landscape without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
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
