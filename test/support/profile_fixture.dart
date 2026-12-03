import 'dart:convert';

Map<String, Object?> profileSignal({
  String id = 'extra_signal',
  String pid = '06',
  String service = '01',
  Map<String, Object?> decoder = const {
    'type': 'formula',
    'expression': 'A / 2',
  },
  String group = 'fast',
  String unit = '%',
}) => {
  'id': id,
  'label': 'Extra signal',
  'localizedLabels': {'zh': '额外信号', 'zh-Hans': '扩展信号'},
  'unit': unit,
  'request': {'service': service, 'pid': pid},
  'decoder': decoder,
  'updateGroup': group,
};

Map<String, Object?> profileFixture({
  String id = 'test.custom',
  List<Map<String, Object?>>? signals,
}) => {
  'schemaVersion': 1,
  'id': id,
  'name': 'Test profile',
  'localizedLabels': {'zh': '测试配置'},
  'version': '1.2.3',
  'signals': signals ?? [profileSignal()],
};

String profileJson({
  String id = 'test.custom',
  List<Map<String, Object?>>? signals,
}) => const JsonEncoder.withIndent(
  '  ',
).convert(profileFixture(id: id, signals: signals));
