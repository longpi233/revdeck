import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/database/app_database.dart';
import 'package:obd_dashboard/data/profiles/drift_vehicle_profile_repository.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/domain/obd/obd_telemetry_source.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile.dart'
    show ProfileCompatibility, ProfileCompatibilityMatch;
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';
import 'package:obd_dashboard/domain/telemetry/telemetry_models.dart';
import 'package:obd_dashboard/features/profiles/state/vehicle_profile_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../support/profile_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const bundled = 'demo.generic-obd';
  const custom = 'test.custom';
  late AppDatabase database;
  late DriftVehicleProfileRepository repository;
  late VehicleProfileController controller;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DriftVehicleProfileRepository(database);
    controller = VehicleProfileController(repository);
  });

  tearDown(() async {
    controller.dispose();
    await database.close();
  });

  test(
    'persists original JSON, metadata and one audit event on schema v3',
    () async {
      await controller.loadProfiles();
      expect(controller.profiles.single.bundled, isTrue);
      final json = ' \n${profileJson()}\n ';
      await controller.importProfileJson(json);
      expect(controller.activeProfile?.id, bundled);

      final rows = await database.select(database.vehicleProfiles).get();
      expect(database.schemaVersion, 3);
      expect(rows.single.payloadJson, json);
      expect(rows.single.importedAt, isNotNull);
      expect(rows.single.schemaVersion, 1);
      final entries = await database.listAuditEvents(action: 'profile_import');
      expect(entries.single.message, 'validated');
      expect(jsonDecode(entries.single.metadataJson!), {
        'profileId': custom,
        'schemaVersion': 1,
        'version': '1.2.3',
        'signalCount': 1,
        'validation': 'passed',
      });
      final restored = VehicleProfileController(
        DriftVehicleProfileRepository(database),
      );
      addTearDown(restored.dispose);
      await restored.loadProfiles();
      expect(await restored.exportProfileJson(custom), json);
    },
  );

  test(
    'rejects invalid, duplicate and bundled imports with no audit entry',
    () async {
      await controller.loadProfiles();
      await expectLater(
        controller.importProfileJson('{}'),
        throwsA(isA<ProfileValidationException>()),
      );
      await expectLater(
        controller.importProfileJson(profileJson(id: bundled)),
        throwsA(isA<VehicleProfileConflictException>()),
      );
      await controller.importProfileJson(profileJson());
      await expectLater(
        controller.importProfileJson(profileJson()),
        throwsA(isA<VehicleProfileConflictException>()),
      );
      expect(await repository.listProfileIds(), [bundled, custom]);
      expect(
        await database.listAuditEvents(action: 'profile_import'),
        hasLength(1),
      );
    },
  );

  test('rolls back the import when the audit insert fails', () async {
    await controller.loadProfiles();
    await database.customStatement("""
      CREATE TRIGGER fail_import_audit
      BEFORE INSERT ON audit_events WHEN NEW.event_type = 'profile_import'
      BEGIN SELECT RAISE(ABORT, 'forced audit failure'); END
    """);
    await expectLater(
      controller.importProfileJson(profileJson()),
      throwsException,
    );
    expect(controller.profiles.single.id, bundled);
    expect(await database.select(database.vehicleProfiles).get(), isEmpty);
    expect(await database.listAuditEvents(), isEmpty);
    await database.customStatement('DROP TRIGGER fail_import_audit');
    await controller.importProfileJson(profileJson());
    expect(controller.profiles, hasLength(2));
  });

  test(
    'serializes activation, persists rollback and protects the bundled profile',
    () async {
      await controller.importProfileJson(profileJson());
      await controller.importProfileJson(profileJson(id: 'test.second'));
      await Future.wait([
        controller.activateProfile(custom),
        controller.activateProfile('test.second'),
      ]);
      final restarted = DriftVehicleProfileRepository(database);
      final snapshot = await restarted.loadProfiles();
      expect(snapshot.active.id, 'test.second');
      expect(snapshot.previous?.id, custom);
      await controller.rollbackProfile();
      expect(controller.activeProfile?.id, custom);
      await controller.deleteProfile(custom);
      expect(controller.activeProfile?.id, bundled);
      expect((await restarted.loadProfiles()).active.id, bundled);
      expect(controller.previousProfileId, isNull);
      await expectLater(
        controller.deleteProfile(bundled),
        throwsA(isA<VehicleProfileConflictException>()),
      );
      await expectLater(
        controller.activateProfile(custom),
        throwsA(isA<VehicleProfileConflictException>()),
      );
      expect(controller.activeProfile?.id, bundled);
    },
  );

  test(
    'rolls back an active deletion if updating the selection fails',
    () async {
      await controller.importProfileJson(profileJson());
      await controller.activateProfile(custom);
      await database.customStatement("""
      CREATE TRIGGER fail_selection_update
      BEFORE UPDATE ON vehicle_profiles WHEN OLD.id = '_profile_activation'
      BEGIN SELECT RAISE(ABORT, 'forced activation failure'); END
    """);
      await expectLater(controller.deleteProfile(custom), throwsException);
      expect(controller.activeProfile?.id, custom);
      expect((await repository.loadProfiles()).active.id, custom);
      expect(await repository.listProfileIds(), contains(custom));
    },
  );

  test('skips invalid legacy rows when restoring profiles', () async {
    await database.upsertVehicleProfile(
      id: custom,
      schemaVersion: 1,
      name: 'Legacy',
      payload: profileFixture(signals: [profileSignal(service: '04')]),
    );
    await controller.loadProfiles();
    expect(controller.profiles.single.id, bundled);
    expect(await database.select(database.vehicleProfiles).get(), hasLength(1));
  });

  test(
    'startup retains malformed text and blob rows and restores the bundled profile',
    () async {
      await controller.importProfileJson(profileJson());
      await controller.importProfileJson(profileJson(id: 'test.valid'));
      await controller.activateProfile(custom);
      await database.customStatement(
        "UPDATE vehicle_profiles SET payload_json = x'8080' WHERE id = ?",
        [custom],
      );
      await database.customStatement("""
      INSERT INTO vehicle_profiles VALUES ('test.invalid', 1, 'Invalid', '{broken', 0)
    """);
      await database.customStatement(
        "UPDATE vehicle_profiles SET payload_json = ? WHERE id = '_profile_activation'",
        ['[' * 100000],
      );

      final restarted = VehicleProfileController(
        DriftVehicleProfileRepository(database),
      );
      addTearDown(restarted.dispose);
      await restarted.loadProfiles();
      expect(restarted.activeProfile?.id, bundled);
      expect(restarted.profiles.map((entry) => entry.id), [
        bundled,
        'test.valid',
      ]);
      expect(restarted.loadError, isNull);
      final original = await database
          .customSelect(
            "SELECT id, typeof(payload_json) AS storage_type FROM vehicle_profiles",
          )
          .get();
      expect(
        {
          for (final row in original)
            row.read<String>('id'): row.read<String>('storage_type'),
        },
        {
          custom: 'blob',
          'test.valid': 'text',
          'test.invalid': 'text',
          '_profile_activation': 'text',
        },
      );
      await expectLater(
        restarted.importProfileJson(profileJson()),
        throwsA(isA<VehicleProfileConflictException>()),
      );
    },
  );

  test('assesses confirmed, incompatible and unconfirmed adapter matches', () {
    const can = ElmAdapterInfo(
      adapterBanner: 'ELM327',
      profileId: 'elm327CloneSafe',
      supportsSpacesOff: true,
      protocolNumber: 6,
    );
    expect(
      const ProfileCompatibility(
        protocols: ['iso15765_4_can'],
        adapterFamilies: ['elm327'],
      ).match(can),
      ProfileCompatibilityMatch.matched,
    );
    expect(
      const ProfileCompatibility(protocols: ['iso9141_2']).match(can),
      ProfileCompatibilityMatch.mismatch,
    );
    expect(
      const ProfileCompatibility(vehicleHints: ['Example']).match(can),
      ProfileCompatibilityMatch.suggested,
    );
    expect(
      const ProfileCompatibility().match(null),
      ProfileCompatibilityMatch.suggested,
    );
  });

  test(
    'Riverpod switches the live source profile without replacing the source',
    () async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(database)],
      );
      addTearDown(container.dispose);
      container
          .read(selectedObdDeviceProvider.notifier)
          .state = const TransportDevice(
        id: 'loopback',
        name: 'Loopback',
        type: TransportType.simulator,
      );
      final source =
          container.read(telemetrySourceProvider) as ObdTelemetrySource;
      final profiles = container.read(vehicleProfileControllerProvider);
      await profiles.importProfileJson(
        profileJson(
          signals: [
            profileSignal(
              pid: '0C',
              decoder: {'type': 'formula', 'expression': '42'},
            ),
          ],
        ),
      );
      await source.start();
      final signal = source.samples.firstWhere(
        (sample) => sample.signalId == 'extra_signal' && sample.isUsable,
      );
      await profiles.activateProfile(custom);
      expect((await signal.timeout(const Duration(seconds: 5))).value, 42);
      final retired = source.samples.firstWhere(
        (sample) =>
            sample.signalId == 'extra_signal' &&
            sample.quality == SignalQuality.stale,
      );
      await profiles.rollbackProfile();
      expect((await retired).value, isNull);
      expect(
        identical(container.read(telemetrySourceProvider), source),
        isTrue,
      );
      await source.stop();
    },
  );
}
