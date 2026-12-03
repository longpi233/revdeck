import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/providers.dart';
import 'package:obd_dashboard/data/profiles/drift_vehicle_profile_repository.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';
import 'package:obd_dashboard/domain/obd/vehicle_profile_repository.dart';
import 'package:obd_dashboard/features/profiles/vehicle_profiles_page.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';
import 'package:obd_dashboard/platform/files/dashboard_text_file_picker.dart';

import '../../support/profile_fixture.dart';

void main() {
  late _FilePicker picker;
  late ProviderContainer container;
  late String rawBundled;
  const hans = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');

  setUp(() async {
    rawBundled = await rootBundle.loadString(
      DriftVehicleProfileRepository.bundledAsset,
    );
    picker = _FilePicker();
  });

  Future<void> mount(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    container = ProviderContainer(
      overrides: [
        vehicleProfileRepositoryProvider.overrideWithValue(
          _ProfileStore(rawBundled),
        ),
        dashboardTextFilePickerProvider.overrideWithValue(picker),
      ],
    );
    addTearDown(container.dispose);
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const VehicleProfilesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'English SAF import, activation, original export and confirmed deletion',
    (tester) async {
      picker.input = profileJson();
      await mount(tester);
      expect(find.text('Vehicle profiles'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      final bundled = find.text('Generic OBD-II demo');
      await tap(tester, bundled);
      expect(find.text('Engine RPM'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
      await tap(tester, bundled);

      await tap(tester, find.text('Pick JSON file'));
      expect(find.text('1 signal'), findsOneWidget);
      await tap(tester, find.text('Test profile'));
      expect(find.text('Extra signal'), findsOneWidget);
      await tap(tester, find.text('Activate'));
      expect(find.text('Restore previous profile'), findsOneWidget);
      await tap(tester, find.text('Save JSON'));
      expect(picker.saved, ('test.custom.obdprofile.json', picker.input!));

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tap(tester, find.text('Copy JSON'));
      expect(copied, picker.input);

      await tap(tester, find.text('Delete'));
      expect(find.text('Delete vehicle profile?'), findsOneWidget);
      await tap(tester, find.text('Cancel'));
      expect(find.text('Test profile'), findsOneWidget);
      await tap(tester, find.text('Delete'));
      await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
      expect(find.text('Test profile'), findsNothing);
      expect(
        container.read(vehicleProfileControllerProvider).activeProfile?.id,
        'demo.generic-obd',
      );
    },
  );

  testWidgets('Simplified Chinese localizes labels and validation errors', (
    tester,
  ) async {
    await mount(tester, locale: hans);
    expect(find.text('车辆配置'), findsOneWidget);
    await tap(tester, find.text('通用 OBD-II 示例'));
    expect(find.text('发动机转速'), findsOneWidget);
    await tap(tester, find.text('粘贴 JSON'));
    await tester.enterText(
      find.byType(TextField),
      profileJson(signals: [profileSignal(service: '04')]),
    );
    await tap(tester, find.text('导入配置'));
    expect(find.textContaining('仅允许只读 Mode 01'), findsOneWidget);
    expect(find.text('测试配置'), findsNothing);
  });

  testWidgets(
    'Chinese paste imports the profile and resolves the script label',
    (tester) async {
      await mount(tester, locale: hans);
      await tap(tester, find.text('粘贴 JSON'));
      await tester.enterText(find.byType(TextField), profileJson());
      await tap(tester, find.text('导入配置'));
      await tap(tester, find.text('测试配置'));
      expect(find.text('扩展信号'), findsOneWidget);
    },
  );
}

class _ProfileStore implements VehicleProfileStore {
  _ProfileStore(String json)
    : bundled = InstalledVehicleProfile(
        profile: _validator.validate(json),
        bundled: true,
      );

  static const _validator = VehicleProfileImportService();
  final InstalledVehicleProfile bundled;
  InstalledVehicleProfile? imported;
  bool customActive = false;

  @override
  Future<VehicleProfilesSnapshot> loadProfiles() async =>
      VehicleProfilesSnapshot(
        profiles: [bundled, ?imported],
        active: customActive ? imported! : bundled,
        previous: customActive ? bundled : null,
      );

  @override
  Future<VehicleProfilesSnapshot> importProfileJson(String json) async {
    imported = InstalledVehicleProfile(
      profile: _validator.validate(json),
      bundled: false,
    );
    return loadProfiles();
  }

  @override
  Future<VehicleProfilesSnapshot> activateProfile(String id) async {
    customActive = id == imported?.id;
    return loadProfiles();
  }

  @override
  Future<VehicleProfilesSnapshot> rollbackProfile() =>
      activateProfile(bundled.id);

  @override
  Future<VehicleProfilesSnapshot> deleteProfile(String id) async {
    if (id == imported?.id) {
      imported = null;
      customActive = false;
    }
    return loadProfiles();
  }

  @override
  Future<void> importJson(String json) async {
    await importProfileJson(json);
  }

  @override
  Future<List<String>> listProfileIds() async =>
      (await loadProfiles()).profiles.map((entry) => entry.id).toList();
}

class _FilePicker implements DashboardTextFilePicker {
  String? input;
  (String, String)? saved;

  @override
  Future<String?> pickTextFile() async => input;

  @override
  Future<bool?> saveTextFile({
    required String suggestedName,
    required String mimeType,
    required String content,
  }) async {
    saved = (suggestedName, content);
    return true;
  }
}
