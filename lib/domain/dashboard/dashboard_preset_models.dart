import 'dart:convert';

import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';

/// Runtime sizing strategy for the square-cell dashboard grid.
enum DashboardSizingMode { adaptiveTargetDensity, fixedLogicalCell }

extension DashboardSizingModeCodec on DashboardSizingMode {
  String get wireName => switch (this) {
    DashboardSizingMode.adaptiveTargetDensity => 'adaptive_target_density',
    DashboardSizingMode.fixedLogicalCell => 'fixed_logical_cell',
  };

  static DashboardSizingMode fromWireName(Object? value) {
    return switch (value) {
      'fixed_logical_cell' => DashboardSizingMode.fixedLogicalCell,
      _ => DashboardSizingMode.adaptiveTargetDensity,
    };
  }
}

class DashboardDesignSpace {
  const DashboardDesignSpace({this.columns = 80, this.rows = 40});

  final int columns;
  final int rows;

  DashboardDesignSpace copyWith({int? columns, int? rows}) {
    return DashboardDesignSpace(
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'columns': columns,
    'rows': rows,
  };

  factory DashboardDesignSpace.fromJson(Map<String, dynamic>? json) {
    return DashboardDesignSpace(
      columns: (json?['columns'] as num?)?.toInt() ?? 80,
      rows: (json?['rows'] as num?)?.toInt() ?? 40,
    );
  }
}

class DashboardGridPolicy {
  const DashboardGridPolicy({
    this.sizingMode = DashboardSizingMode.adaptiveTargetDensity,
    this.targetShortAxisCells = 80,
    this.cellSizeDp = 8,
    this.minCellSizeDp = 4,
    this.maxCellSizeDp = 24,
    this.cellShape = 'square',
    this.centering = 'symmetric_clip',
    this.gap = 0,
    this.designSpace = const DashboardDesignSpace(),
  });

  final DashboardSizingMode sizingMode;
  final int targetShortAxisCells;
  final double cellSizeDp;
  final double minCellSizeDp;
  final double maxCellSizeDp;
  final String cellShape;
  final String centering;
  final double gap;
  final DashboardDesignSpace designSpace;

  DashboardGridPolicy copyWith({
    DashboardSizingMode? sizingMode,
    int? targetShortAxisCells,
    double? cellSizeDp,
    double? minCellSizeDp,
    double? maxCellSizeDp,
    String? cellShape,
    String? centering,
    double? gap,
    DashboardDesignSpace? designSpace,
  }) {
    return DashboardGridPolicy(
      sizingMode: sizingMode ?? this.sizingMode,
      targetShortAxisCells: targetShortAxisCells ?? this.targetShortAxisCells,
      cellSizeDp: cellSizeDp ?? this.cellSizeDp,
      minCellSizeDp: minCellSizeDp ?? this.minCellSizeDp,
      maxCellSizeDp: maxCellSizeDp ?? this.maxCellSizeDp,
      cellShape: cellShape ?? this.cellShape,
      centering: centering ?? this.centering,
      gap: gap ?? this.gap,
      designSpace: designSpace ?? this.designSpace,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'sizingMode': sizingMode.wireName,
    'targetShortAxisCells': targetShortAxisCells,
    'cellSizeDp': cellSizeDp,
    'minCellSizeDp': minCellSizeDp,
    'maxCellSizeDp': maxCellSizeDp,
    'cellShape': cellShape,
    'centering': centering,
    'gap': gap,
    'designSpace': designSpace.toJson(),
  };

  factory DashboardGridPolicy.fromJson(Map<String, dynamic>? json) {
    final source = json ?? const <String, dynamic>{};
    return DashboardGridPolicy(
      sizingMode: DashboardSizingModeCodec.fromWireName(source['sizingMode']),
      targetShortAxisCells:
          (source['targetShortAxisCells'] as num?)?.toInt() ?? 80,
      cellSizeDp: (source['cellSizeDp'] as num?)?.toDouble() ?? 8,
      minCellSizeDp: (source['minCellSizeDp'] as num?)?.toDouble() ?? 4,
      maxCellSizeDp: (source['maxCellSizeDp'] as num?)?.toDouble() ?? 24,
      cellShape: source['cellShape'] as String? ?? 'square',
      centering: source['centering'] as String? ?? 'symmetric_clip',
      gap: (source['gap'] as num?)?.toDouble() ?? 0,
      designSpace: DashboardDesignSpace.fromJson(
        source['designSpace'] as Map<String, dynamic>?,
      ),
    );
  }
}

class DashboardTheme {
  const DashboardTheme({
    this.id = 'dark-fluent-m3',
    this.background = '#080B10',
  });

  final String id;
  final String background;

  DashboardTheme copyWith({String? id, String? background}) {
    return DashboardTheme(
      id: id ?? this.id,
      background: background ?? this.background,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'background': background,
  };

  factory DashboardTheme.fromJson(Object? json) {
    if (json is String) return DashboardTheme(id: json);
    if (json is Map<String, dynamic>) {
      return DashboardTheme(
        id: json['id'] as String? ?? 'dark-fluent-m3',
        background: json['background'] as String? ?? '#080B10',
      );
    }
    return const DashboardTheme();
  }
}

class DashboardPage {
  const DashboardPage({
    required this.id,
    required this.name,
    required this.order,
    this.items = const <DashboardItem>[],
  });

  final String id;
  final String name;
  final int order;
  final List<DashboardItem> items;

  DashboardPage copyWith({
    String? id,
    String? name,
    int? order,
    List<DashboardItem>? items,
  }) {
    return DashboardPage(
      id: id ?? this.id,
      name: name ?? this.name,
      order: order ?? this.order,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'order': order,
    'items': items.map((item) => item.toJson()).toList(),
  };

  factory DashboardPage.fromJson(Map<String, dynamic> json) {
    return DashboardPage(
      id: json['id'] as String,
      name: json['name'] as String? ?? json['id'] as String,
      order: (json['order'] as num?)?.toInt() ?? 0,
      items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (item) => DashboardItem.fromJson(
              _normalizeItemJson(item as Map<String, dynamic>),
            ),
          )
          .toList(growable: false),
    );
  }
}

int _scaleLegacyCoord(double value) {
  final scaled = value * 100;
  if (!scaled.isFinite || scaled.abs() > 1e9) {
    throw const FormatException('Invalid legacy rect coordinate');
  }
  return scaled.round();
}

Map<String, dynamic> _normalizeItemJson(Map<String, dynamic> source) {
  final item = <String, dynamic>{...source};
  final rect = source['rect'];
  if (rect is Map<String, dynamic> && rect['x'] == null) {
    final left = (rect['left'] as num?)?.toDouble() ?? 0;
    final top = (rect['top'] as num?)?.toDouble() ?? 0;
    final width = (rect['width'] as num?)?.toDouble() ?? 1;
    final height = (rect['height'] as num?)?.toDouble() ?? 1;
    item['rect'] = <String, dynamic>{
      'x': _scaleLegacyCoord(left),
      'y': _scaleLegacyCoord(top),
      'w': _scaleLegacyCoord(width),
      'h': _scaleLegacyCoord(height),
    };
  }
  final children = source['children'];
  if (children is List<dynamic>) {
    item['children'] = children
        .whereType<Map<String, dynamic>>()
        .map(_normalizeItemJson)
        .toList(growable: false);
  }
  return item;
}

class DashboardDeck {
  const DashboardDeck({required this.pages, required this.activePageId});

  final List<DashboardPage> pages;
  final String activePageId;

  DashboardPage get activePage {
    return pages.firstWhere(
      (page) => page.id == activePageId,
      orElse: () => pages.first,
    );
  }

  DashboardDeck copyWith({List<DashboardPage>? pages, String? activePageId}) {
    final nextPages = pages ?? this.pages;
    final nextActive = activePageId ?? this.activePageId;
    return DashboardDeck(pages: nextPages, activePageId: nextActive);
  }
}

class DashboardPreset {
  const DashboardPreset({
    required this.schemaVersion,
    required this.type,
    required this.id,
    required this.name,
    required this.source,
    required this.grid,
    required this.theme,
    required this.deck,
  });

  final int schemaVersion;
  final String type;
  final String id;
  final String name;
  final String source;
  final DashboardGridPolicy grid;
  final DashboardTheme theme;
  final DashboardDeck deck;

  List<DashboardPage> get pages => deck.pages;
  String get activePageId => deck.activePageId;
  DashboardPage get activePage => deck.activePage;

  DashboardPreset copyWith({
    int? schemaVersion,
    String? type,
    String? id,
    String? name,
    String? source,
    DashboardGridPolicy? grid,
    DashboardTheme? theme,
    DashboardDeck? deck,
  }) {
    return DashboardPreset(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      type: type ?? this.type,
      id: id ?? this.id,
      name: name ?? this.name,
      source: source ?? this.source,
      grid: grid ?? this.grid,
      theme: theme ?? this.theme,
      deck: deck ?? this.deck,
    );
  }

  DashboardPreset copyWithPages(
    List<DashboardPage> pages, {
    String? activePageId,
  }) {
    return copyWith(
      deck: deck.copyWith(pages: pages, activePageId: activePageId),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': schemaVersion,
    'type': type,
    'id': id,
    'name': name,
    'source': source,
    'grid': grid.toJson(),
    'theme': theme.toJson(),
    'activePageId': activePageId,
    'pages': pages.map((page) => page.toJson()).toList(),
  };

  String toJsonString() => jsonEncode(toJson());

  /// Deep-clones the preset via canonical JSON encoding so queued saves or
  /// editor baselines are completely isolated from mutable caller maps.
  DashboardPreset deepClone() => DashboardPreset.fromJson(
    jsonDecode(toJsonString()) as Map<String, dynamic>,
  );

  /// Compares persistent dashboard content while ignoring transient navigation
  /// (`activePageId`) and provenance (`source`) metadata.
  bool contentEquals(DashboardPreset other) {
    Map<String, dynamic> strip(DashboardPreset value) => value.toJson()
      ..remove('activePageId')
      ..remove('source');
    return jsonEncode(strip(this)) == jsonEncode(strip(other));
  }

  static DashboardPreset blank({required String id, required String name}) {
    const page = DashboardPage(id: 'main', name: 'Main', order: 0);
    return DashboardPreset(
      schemaVersion: 2,
      type: 'dashboard_preset',
      id: id,
      name: name.trim().isEmpty ? 'Dashboard' : name.trim(),
      source: 'user',
      grid: const DashboardGridPolicy(),
      theme: const DashboardTheme(),
      deck: const DashboardDeck(
        pages: <DashboardPage>[page],
        activePageId: 'main',
      ),
    );
  }

  static DashboardPreset sportCluster({
    required String id,
    required String name,
  }) {
    return DashboardPreset(
      schemaVersion: 2,
      type: 'dashboard_preset',
      id: id,
      name: name.trim().isEmpty ? 'Sport cluster' : name.trim(),
      source: 'user',
      grid: const DashboardGridPolicy(
        designSpace: DashboardDesignSpace(columns: 80, rows: 40),
      ),
      theme: const DashboardTheme(id: 'dark-fluent-m3', background: '#070A10'),
      deck: const DashboardDeck(
        activePageId: 'cluster',
        pages: <DashboardPage>[
          DashboardPage(
            id: 'cluster',
            name: 'Sport',
            order: 0,
            items: <DashboardItem>[
              DashboardItem(
                id: 'sport-cluster',
                type: 'composite_gauge',
                rect: DashboardRect(x: 4, y: 2, w: 68, h: 34),
                zIndex: 1,
                bindings: <String, String>{
                  'rpm': 'engine_rpm',
                  'speed': 'vehicle_speed',
                  'coolant': 'coolant_temperature',
                  'load': 'engine_load',
                  'value': 'vehicle_speed',
                },
                settings: <String, dynamic>{
                  'template': 'track_digital',
                  'min': 0,
                  'max': 240,
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  factory DashboardPreset.fromJsonString(String source) {
    if (utf8.encode(source).length > 2 * 1024 * 1024) {
      throw const FormatException('Dashboard JSON exceeds 2 MiB');
    }
    final decoded = jsonDecode(source);
    _checkJsonBudget(decoded);
    return DashboardPreset.fromJson(decoded as Map<String, dynamic>);
  }

  factory DashboardPreset.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as num?)?.toInt() ?? 1;
    _checkJsonBudget(json);
    if (version != 1 && version != 2) {
      throw const FormatException('Unsupported dashboard schema version');
    }
    if (version == 1) {
      return DashboardPreset.migrateV1(DashboardLayout.fromJson(json));
    }

    final pages = (json['pages'] as List<dynamic>? ?? const <dynamic>[])
        .map((page) => DashboardPage.fromJson(page as Map<String, dynamic>))
        .toList(growable: false);
    if (pages.isEmpty) throw const FormatException('Preset has no pages');
    final safePages = pages;
    final activePageId = json['activePageId'] as String? ?? safePages.first.id;
    return DashboardPreset(
      schemaVersion: version,
      type: json['type'] as String? ?? 'dashboard_preset',
      id: json['id'] as String? ?? 'default-driving',
      name: json['name'] as String? ?? 'Driving',
      source: json['source'] as String? ?? 'bundled',
      grid: DashboardGridPolicy.fromJson(json['grid'] as Map<String, dynamic>?),
      theme: DashboardTheme.fromJson(json['theme']),
      deck: DashboardDeck(pages: safePages, activePageId: activePageId),
    );
  }

  static DashboardPreset migrateV1(DashboardLayout layout) {
    final maxBottom = layout.items.fold<int>(
      0,
      (maxValue, item) => (item.rect.y + item.rect.h) > maxValue
          ? item.rect.y + item.rect.h
          : maxValue,
    );
    final rows = maxBottom < 40 ? 40 : maxBottom;
    final items = <DashboardItem>[];
    for (var index = 0; index < layout.items.length; index++) {
      final item = layout.items[index];
      items.add(
        item.copyWith(
          type: item.type == 'linear_bar' ? 'horizontal_bar' : item.type,
          zIndex: index,
        ),
      );
    }
    final page = DashboardPage(
      id: 'main',
      name: layout.name,
      order: 0,
      items: items,
    );
    return DashboardPreset(
      schemaVersion: 2,
      type: 'dashboard_preset',
      id: layout.id,
      name: layout.name,
      source: 'migrated',
      grid: DashboardGridPolicy(
        designSpace: DashboardDesignSpace(
          columns: layout.canvas.columns,
          rows: rows,
        ),
      ),
      theme: const DashboardTheme(),
      deck: DashboardDeck(pages: <DashboardPage>[page], activePageId: 'main'),
    );
  }

  static DashboardPreset demo() {
    return DashboardPreset(
      schemaVersion: 2,
      type: 'dashboard_preset',
      id: 'default-driving',
      name: 'Default driving',
      source: 'bundled',
      grid: const DashboardGridPolicy(
        designSpace: DashboardDesignSpace(columns: 80, rows: 40),
      ),
      theme: const DashboardTheme(),
      deck: DashboardDeck(
        activePageId: 'main',
        pages: <DashboardPage>[
          DashboardPage(
            id: 'main',
            name: 'Main',
            order: 0,
            items: <DashboardItem>[
              DashboardItem(
                id: 'speed',
                type: 'numeric_value',
                rect: DashboardRect(x: 2, y: 2, w: 20, h: 12),
                zIndex: 1,
                bindings: <String, String>{'value': 'vehicle_speed'},
                settings: <String, dynamic>{
                  'labelKey': 'vehicleSpeed',
                  'precision': 0,
                  'min': 0,
                  'max': 240,
                },
              ),
              DashboardItem(
                id: 'rpm',
                type: 'arc_gauge',
                rect: DashboardRect(x: 24, y: 2, w: 34, h: 30),
                zIndex: 2,
                bindings: <String, String>{'value': 'engine_rpm'},
                settings: <String, dynamic>{
                  'labelKey': 'engineRpm',
                  'precision': 0,
                  'min': 0,
                  'max': 8000,
                  'redline': 6500,
                },
              ),
              DashboardItem(
                id: 'coolant',
                type: 'horizontal_bar',
                rect: DashboardRect(x: 2, y: 16, w: 24, h: 8),
                zIndex: 3,
                bindings: <String, String>{'value': 'coolant_temperature'},
                settings: <String, dynamic>{
                  'labelKey': 'coolantTemperature',
                  'precision': 0,
                  'min': -40,
                  'max': 130,
                },
              ),
              DashboardItem(
                id: 'load',
                type: 'vertical_bar',
                rect: DashboardRect(x: 60, y: 2, w: 12, h: 30),
                zIndex: 4,
                bindings: <String, String>{'value': 'engine_load'},
                settings: <String, dynamic>{
                  'labelKey': 'engineLoad',
                  'precision': 0,
                  'min': 0,
                  'max': 100,
                },
              ),
              DashboardItem(
                id: 'navigation',
                type: 'navigation_summary',
                rect: DashboardRect(x: 2, y: 26, w: 36, h: 10),
                zIndex: 5,
                bindings: <String, String>{'source': 'navigation'},
                settings: <String, dynamic>{'showRouteSteps': true},
              ),
              DashboardItem(
                id: 'trip',
                type: 'trip_summary',
                rect: DashboardRect(x: 40, y: 26, w: 32, h: 10),
                zIndex: 6,
                bindings: <String, String>{'source': 'recording'},
                settings: <String, dynamic>{'showSampleCount': true},
              ),
            ],
          ),
          const DashboardPage(id: 'diagnostics', name: 'Diagnostics', order: 1),
        ],
      ),
    );
  }
}

// Bound traversal before recursive component normalization. Unknown component
// payloads are kept intact, but cannot consume unbounded nesting or nodes.
void _checkJsonBudget(Object? root) {
  var nodes = 0;
  void visit(Object? node, int depth) {
    if (++nodes > 100000 || depth > 40) {
      throw const FormatException('Dashboard JSON complexity limit exceeded');
    }
    if (node is Map) {
      for (final value in node.values) {
        visit(value, depth + 1);
      }
    } else if (node is List) {
      for (final value in node) {
        visit(value, depth + 1);
      }
    }
  }

  visit(root, 0);
}
