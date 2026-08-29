import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/data/profiles/vehicle_profile_import_service.dart';

void main() {
  test('summarizes a valid vehicle profile without enabling writes', () {
    const source = '''
{
  "id": "demo.generic-obd",
  "signals": [{"id": "engine_rpm"}],
  "diagnostics": {"allowClear": false}
}
''';

    final result = VehicleProfileImportService().validateAndSummarize(source);

    expect(result.id, 'demo.generic-obd');
    expect(result.signalCount, 1);
    expect(result.diagnosticsEnabled, isFalse);
  });

  test('rejects an invalid profile shape', () {
    expect(
      () => VehicleProfileImportService().validateAndSummarize('{"id": "bad"}'),
      throwsFormatException,
    );
  });
}
