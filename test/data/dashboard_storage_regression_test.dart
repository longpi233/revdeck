import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/dashboard_preset_repository.dart';
import 'package:obd_dashboard/data/profiles/drift_dashboard_preset_repository.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final key in ['dashboard.library.v3', 'dashboard.preset.v2']) {
    test('retains corrupt preferences at $key without writing demo', () async {
      const raw = '{not valid JSON';
      SharedPreferences.setMockInitialValues({key: raw});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalDashboardPresetRepository(preferences: prefs);
      await expectLater(repo.loadLibrary(), throwsFormatException);
      expect(prefs.getString(key), raw);
      if (key == 'dashboard.preset.v2') {
        expect(prefs.containsKey('dashboard.library.v3'), isFalse);
      }
    });
  }

  test(
    'saved projects and active selection survive database close and reopen',
    () async {
      final dir = await Directory.systemTemp.createTemp('obd-reopen-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/test.sqlite');
      final db = AppDatabase.forTesting(NativeDatabase(file));
      final legacy = CountingLegacy(LocalDashboardPresetRepository());
      final base = DashboardPreset.demo();
      final second = base.copyWith(id: 'second', name: '重命名后的项目');
      await DriftDashboardPresetRepository(db, legacy: legacy).saveLibrary(
        DashboardPresetLibrary(
          presets: [base, second],
          activePresetId: second.id,
        ),
      );
      await db.close();
      final reopened = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(reopened.close);
      final loaded = await DriftDashboardPresetRepository(
        reopened,
        legacy: legacy,
      ).loadLibrary();
      expect(loaded.presets, hasLength(2));
      expect(loaded.activePresetId, 'second');
      expect(loaded.activePreset.name, '重命名后的项目');
      expect(legacy.loads, 0);
    },
  );

  test('missing session cannot leave orphaned telemetry rows', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await expectLater(
      db.appendTelemetrySamples('missing', [
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1000,
          unit: 'rpm',
          timestamp: DateTime(2026, 9, 5),
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
      ]),
      throwsA(anything),
    );
    expect(await db.select(db.telemetrySamples).get(), isEmpty);
  });

  test('migrates legacy once and retains its original bytes', () async {
    final demo = DashboardPreset.demo();
    final raw = demo.toJsonString();
    SharedPreferences.setMockInitialValues({'dashboard.preset.v2': raw});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final legacy = CountingLegacy(
      LocalDashboardPresetRepository(preferences: prefs),
    );
    final repo = DriftDashboardPresetRepository(db, legacy: legacy);
    await repo.loadLibrary();
    expect(legacy.loads, 1);
    expect(prefs.getString('dashboard.preset.v2'), raw);
    final renamed = demo.copyWith(name: 'Saved in SQLite');
    await repo.saveLibrary(
      DashboardPresetLibrary(presets: [renamed], activePresetId: demo.id),
    );
    final loaded = await DriftDashboardPresetRepository(
      db,
      legacy: legacy,
    ).loadLibrary();
    expect(loaded.activePreset.name, 'Saved in SQLite');
    expect(legacy.loads, 1);
  });

  test(
    'invalid database row is preserved, never replaced by legacy data',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final legacy = CountingLegacy(LocalDashboardPresetRepository());
      final repo = DriftDashboardPresetRepository(db, legacy: legacy);
      await db.customStatement(
        "INSERT INTO dashboard_libraries VALUES ('main', 'broken', 0)",
      );
      await expectLater(repo.loadLibrary(), throwsFormatException);
      expect(legacy.loads, 0);
      final row = await db.select(db.dashboardLibraries).getSingle();
      expect(row.payloadJson, 'broken');
    },
  );

  test('database v1 upgrades to v3 and preserves drive sessions', () async {
    final dir = await Directory.systemTemp.createTemp('obd-migration-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/test.sqlite');
    final original = AppDatabase.forTesting(NativeDatabase(file));
    final id = await original.createDriveSession(DateTime(2026, 9, 5));
    // Restore the v1 schema before testing its upgrade.
    await original.customStatement('DROP TABLE dashboard_libraries');
    await original.customStatement(
      'ALTER TABLE drive_sessions DROP COLUMN source_label',
    );
    await original.customStatement(
      'ALTER TABLE drive_sessions DROP COLUMN adapter_name',
    );
    await original.customStatement('PRAGMA user_version = 1');
    await original.close();
    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect((await upgraded.listDriveSessions()).single.id, id);
    expect((await upgraded.listDriveSessions()).single.sourceLabel, isNull);
    expect(await upgraded.select(upgraded.dashboardLibraries).get(), isEmpty);
    final demo = DashboardPreset.demo();
    final repo = DriftDashboardPresetRepository(
      upgraded,
      legacy: LocalDashboardPresetRepository(),
    );
    await repo.saveLibrary(
      DashboardPresetLibrary(presets: [demo], activePresetId: demo.id),
    );
    expect(
      jsonDecode(
        (await upgraded.select(upgraded.dashboardLibraries).getSingle())
            .payloadJson,
      )['activePresetId'],
      demo.id,
    );
  });

  test('sample inserts roll back if session counter update fails', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime(2026, 9, 5);
    final id = await db.createDriveSession(now);
    await db.customStatement(
      "CREATE TRIGGER fail_counter BEFORE UPDATE ON drive_sessions BEGIN SELECT RAISE(FAIL, 'counter rejected'); END",
    );
    await expectLater(
      db.appendTelemetrySamples(id, [
        TelemetrySample(
          signalId: 'engine_rpm',
          value: 1000,
          unit: 'rpm',
          timestamp: now,
          source: SignalSource.simulator,
          quality: SignalQuality.good,
          sequence: 1,
        ),
      ]),
      throwsA(anything),
    );
    expect(await db.select(db.telemetrySamples).get(), isEmpty);
    expect((await db.listDriveSessions()).single.sampleCount, 0);
  });
}

class CountingLegacy implements DashboardPresetRepository {
  CountingLegacy(this.delegate);
  final DashboardPresetRepository delegate;
  int loads = 0;
  @override
  Future<DashboardPresetLibrary> loadLibrary() {
    loads++;
    return delegate.loadLibrary();
  }

  @override
  Future<void> saveLibrary(DashboardPresetLibrary library) =>
      delegate.saveLibrary(library);
  @override
  Future<void> clearSaved() => delegate.clearSaved();
}
