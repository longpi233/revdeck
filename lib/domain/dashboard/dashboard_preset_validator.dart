import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';

class DashboardPresetValidationResult {
  const DashboardPresetValidationResult(this.errors, this.warnings);

  final List<String> errors;
  final List<String> warnings;

  bool get isValid => errors.isEmpty;
}

class DashboardPresetValidator {
  const DashboardPresetValidator();

  DashboardPresetValidationResult validate(
    DashboardPreset preset, {
    int? runtimeColumns,
    int? runtimeRows,
  }) {
    final errors = <String>[];
    final warnings = <String>[];
    final seenPageIds = <String>{};

    if (preset.schemaVersion < 2) {
      errors.add('schemaVersion must be at least 2');
    }
    if (preset.grid.cellShape != 'square') {
      errors.add('grid.cellShape must be square');
    }
    if (preset.grid.centering != 'symmetric_clip') {
      errors.add('grid.centering must be symmetric_clip');
    }
    if (preset.grid.targetShortAxisCells < 1) {
      errors.add('grid.targetShortAxisCells must be positive');
    }
    if (preset.grid.minCellSizeDp <= 0 ||
        preset.grid.maxCellSizeDp < preset.grid.minCellSizeDp) {
      errors.add('grid cell size bounds are invalid');
    }
    if (preset.grid.gap < 0) {
      errors.add('grid.gap cannot be negative');
    }
    if (preset.grid.designSpace.columns < 1 ||
        preset.grid.designSpace.rows < 1) {
      errors.add('grid.designSpace must be positive');
    }
    if (preset.pages.isEmpty) {
      errors.add('preset must contain at least one page');
    }

    for (final page in preset.pages) {
      if (!seenPageIds.add(page.id)) {
        errors.add('duplicate page id: ${page.id}');
      }
      final seenItemIds = <String>{};
      for (final item in page.items) {
        if (!seenItemIds.add(item.id)) {
          errors.add('duplicate item id: ${page.id}/${item.id}');
        }
        final rect = item.rect;
        if (rect.x < 0 || rect.y < 0 || rect.w <= 0 || rect.h <= 0) {
          errors.add('invalid rect: ${page.id}/${item.id}');
        }
        if (runtimeColumns != null && rect.x + rect.w > runtimeColumns) {
          warnings.add('item exceeds runtime columns: ${page.id}/${item.id}');
        }
        if (runtimeRows != null && rect.y + rect.h > runtimeRows) {
          warnings.add('item exceeds runtime rows: ${page.id}/${item.id}');
        }
        if (item.type.isEmpty) {
          errors.add('item type cannot be empty: ${page.id}/${item.id}');
        }
        if (item.type == 'composite_gauge' || item.type == 'container') {
          if (item.children.length > 32) {
            warnings.add('composite has many children: ${page.id}/${item.id}');
          }
          for (final child in item.children) {
            if (child.rect.x < 0 ||
                child.rect.y < 0 ||
                child.rect.w <= 0 ||
                child.rect.h <= 0) {
              errors.add(
                'invalid composite child rect: ${page.id}/${item.id}/${child.id}',
              );
            }
          }
        }
      }
    }

    if (!preset.pages.any((page) => page.id == preset.activePageId)) {
      errors.add('activePageId does not reference a page');
    }
    return DashboardPresetValidationResult(errors, warnings);
  }
}
