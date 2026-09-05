import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_settings_validator.dart';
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

    if (preset.schemaVersion != 2) {
      errors.add('schemaVersion must be 2');
    }
    if (preset.type != 'dashboard_preset' || preset.id.trim().isEmpty) {
      errors.add('invalid preset identity');
    }
    if (preset.pages.length > 32) errors.add('too many pages (maximum 32)');
    for (final v in [
      preset.grid.cellSizeDp,
      preset.grid.minCellSizeDp,
      preset.grid.maxCellSizeDp,
      preset.grid.gap,
    ]) {
      if (!v.isFinite) errors.add('grid numbers must be finite');
    }
    if (preset.grid.cellSizeDp <= 0) errors.add('cellSizeDp must be positive');
    if (preset.grid.cellShape != 'square') {
      errors.add('grid.cellShape must be square');
    }
    if (preset.grid.centering != 'symmetric_clip') {
      errors.add('grid.centering must be symmetric_clip');
    }
    if (preset.grid.targetShortAxisCells < 1 ||
        preset.grid.targetShortAxisCells > 512) {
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

    var totalItems = 0;
    void validateItem(
      DashboardItem item,
      String path,
      int depth,
      Set<String> ids,
    ) {
      totalItems++;
      if (totalItems > 2048) {
        errors.add('too many items');
        return;
      }
      if (depth > 8) {
        errors.add('maximum composite depth exceeded');
        return;
      }
      if (item.id.trim().isEmpty || !ids.add(item.id)) {
        errors.add('duplicate item id or empty id: $path');
      }
      final rect = item.rect;
      if (rect.x < 0 ||
          rect.y < 0 ||
          rect.w <= 0 ||
          rect.h <= 0 ||
          [rect.x, rect.y, rect.w, rect.h].any((v) => v > 10000)) {
        errors.add('invalid rect: $path');
      }
      if (depth == 0) {
        if (runtimeColumns != null && rect.x + rect.w > runtimeColumns) {
          warnings.add('item exceeds runtime columns: $path');
        }
        if (runtimeRows != null && rect.y + rect.h > runtimeRows) {
          warnings.add('item exceeds runtime rows: $path');
        }
      }
      if (item.type.isEmpty) errors.add('item type cannot be empty: $path');
      errors.addAll(
        const DashboardSettingsValidator()
            .validate(item.settings)
            .map((issue) => '$path/settings/$issue'),
      );
      for (final child in item.children) {
        validateItem(child, '$path/${child.id}', depth + 1, ids);
      }
    }

    for (final page in preset.pages) {
      if (page.id.trim().isEmpty || !seenPageIds.add(page.id)) {
        errors.add('duplicate page id or empty id: ${page.id}');
      }
      final ids = <String>{};
      for (final item in page.items) {
        validateItem(item, '${page.id}/${item.id}', 0, ids);
      }
    }

    if (!preset.pages.any((page) => page.id == preset.activePageId)) {
      errors.add('activePageId does not reference a page');
    }
    return DashboardPresetValidationResult(errors, warnings);
  }
}
