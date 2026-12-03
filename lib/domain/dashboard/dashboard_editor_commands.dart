import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_models.dart';
import 'package:obd_dashboard/domain/dashboard/dashboard_preset_models.dart';
import 'package:obd_dashboard/domain/dashboard/grid_policy_resolver.dart';

enum LayerMoveDirection { toFront, forward, backward, toBack }

/// Deterministic, immutable commands processed by [DashboardEditorReducer].
/// Separating commands from Flutter widgets enables predictable undo/redo,
/// unit testing, draft isolation, and future import/diff tooling.
@immutable
sealed class DashboardCommand {
  const DashboardCommand();

  /// Whether this command modifies persistent document state and should be
  /// recorded on the undo stack. Navigation-only commands return `false`.
  bool get isUndoable => true;
}

final class AddItemCommand extends DashboardCommand {
  const AddItemCommand({
    required this.type,
    this.itemId,
    this.rect,
    this.exactPlacement = false,
    this.bindings,
    this.settings,
    this.style,
    this.templateId,
    this.metrics,
  });

  final String type;
  final String? itemId;
  final DashboardRect? rect;
  final bool exactPlacement;
  final Map<String, String>? bindings;
  final Map<String, dynamic>? settings;
  final Map<String, dynamic>? style;
  final String? templateId;
  final GridRuntimeMetrics? metrics;
}

final class RemoveItemCommand extends DashboardCommand {
  const RemoveItemCommand(this.itemId);

  final String itemId;
}

final class MoveItemCommand extends DashboardCommand {
  const MoveItemCommand({required this.itemId, required this.rect});

  final String itemId;
  final DashboardRect rect;
}

final class ResizeItemCommand extends DashboardCommand {
  const ResizeItemCommand({required this.itemId, required this.rect});

  final String itemId;
  final DashboardRect rect;
}

final class NudgeItemCommand extends DashboardCommand {
  const NudgeItemCommand({
    required this.itemId,
    required this.dx,
    required this.dy,
    this.metrics,
  });

  final String itemId;
  final int dx;
  final int dy;
  final GridRuntimeMetrics? metrics;
}

final class CenterItemCommand extends DashboardCommand {
  const CenterItemCommand({
    required this.itemId,
    required this.metrics,
    this.horizontal = false,
    this.vertical = false,
  });

  final String itemId;
  final GridRuntimeMetrics metrics;
  final bool horizontal;
  final bool vertical;
}

final class DuplicateItemCommand extends DashboardCommand {
  const DuplicateItemCommand(this.itemId, {this.newItemId, this.metrics});

  final String itemId;
  final String? newItemId;
  final GridRuntimeMetrics? metrics;
}

final class ReplaceItemCommand extends DashboardCommand {
  const ReplaceItemCommand(this.item);

  final DashboardItem item;
}

final class UpdateItemCommand extends DashboardCommand {
  const UpdateItemCommand({
    required this.itemId,
    this.type,
    this.rect,
    this.bindings,
    this.settings,
    this.style,
    this.locked,
  });

  final String itemId;
  final String? type;
  final DashboardRect? rect;
  final Map<String, String>? bindings;
  final Map<String, dynamic>? settings;
  final Map<String, dynamic>? style;
  final bool? locked;
}

final class ToggleItemLockCommand extends DashboardCommand {
  const ToggleItemLockCommand(this.itemId);

  final String itemId;
}

final class ReorderItemLayerCommand extends DashboardCommand {
  const ReorderItemLayerCommand({
    required this.itemId,
    required this.direction,
  });

  final String itemId;
  final LayerMoveDirection direction;
}

final class SelectPageCommand extends DashboardCommand {
  const SelectPageCommand(this.pageId);

  final String pageId;

  @override
  bool get isUndoable => false;
}

final class AddPageCommand extends DashboardCommand {
  const AddPageCommand({this.name, this.pageId});

  final String? name;
  final String? pageId;
}

final class RenamePageCommand extends DashboardCommand {
  const RenamePageCommand({required this.pageId, required this.name});

  final String pageId;
  final String name;
}

final class DuplicatePageCommand extends DashboardCommand {
  const DuplicatePageCommand({
    required this.pageId,
    this.newPageId,
    this.newName,
  });

  final String pageId;
  final String? newPageId;
  final String? newName;
}

final class RemovePageCommand extends DashboardCommand {
  const RemovePageCommand(this.pageId);

  final String pageId;
}

final class ReorderPagesCommand extends DashboardCommand {
  const ReorderPagesCommand({required this.oldIndex, required this.newIndex});

  final int oldIndex;
  final int newIndex;
}

final class UpdateGridPolicyCommand extends DashboardCommand {
  const UpdateGridPolicyCommand(this.policy);

  final DashboardGridPolicy policy;
}

final class UpdateDashboardThemeCommand extends DashboardCommand {
  const UpdateDashboardThemeCommand(this.theme);

  final DashboardTheme theme;
}
