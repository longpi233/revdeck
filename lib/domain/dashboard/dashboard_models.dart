import 'dart:convert';

class DashboardRect {
  const DashboardRect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final int x;
  final int y;
  final int w;
  final int h;

  factory DashboardRect.fromJson(Map<String, Object?> json) => DashboardRect(
    x: json['x'] as int,
    y: json['y'] as int,
    w: json['w'] as int,
    h: json['h'] as int,
  );
}

class DashboardItem {
  const DashboardItem({
    required this.id,
    required this.type,
    required this.rect,
    required this.bindings,
    required this.settings,
  });

  final String id;
  final String type;
  final DashboardRect rect;
  final Map<String, String> bindings;
  final Map<String, Object?> settings;
}

class DashboardLayout {
  const DashboardLayout({
    required this.schemaVersion,
    required this.id,
    required this.name,
    required this.columns,
    required this.rowHeight,
    required this.gap,
    required this.items,
  });

  final int schemaVersion;
  final String id;
  final String name;
  final int columns;
  final int rowHeight;
  final int gap;
  final List<DashboardItem> items;

  factory DashboardLayout.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    final canvas = json['canvas']! as Map<String, Object?>;
    final rawItems = json['items']! as List<Object?>;
    return DashboardLayout(
      schemaVersion: json['schemaVersion']! as int,
      id: json['id']! as String,
      name: json['name']! as String,
      columns: canvas['columns']! as int,
      rowHeight: canvas['rowHeight']! as int,
      gap: canvas['gap']! as int,
      items: rawItems
          .map((raw) {
            final item = raw! as Map<String, Object?>;
            return DashboardItem(
              id: item['id']! as String,
              type: item['type']! as String,
              rect: DashboardRect.fromJson(
                item['rect']! as Map<String, Object?>,
              ),
              bindings: Map<String, String>.from(item['bindings']! as Map),
              settings: Map<String, Object?>.from(item['settings']! as Map),
            );
          })
          .toList(growable: false),
    );
  }
}

enum DashboardWidgetType {
  numericValue,
  arcGauge,
  linearBar,
  sparkline,
  statusBadge,
  tripSummary,
  dtcSummary,
  navigationSummary,
  textLabel,
  spacer,
}
