import 'package:auravibes_app/features/workspaces/models/workspace_reference_value.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_view.dart';
import 'package:auravibes_app/features/workspaces/usecases/browse_workspace_references_usecase.dart';
import 'package:auravibes_app/features/workspaces/usecases/organize_workspace_tables_usecase.dart';

/// Resolves displayed links through current grants; never renders stable IDs.
class const WorkspaceViewProjection(
  final OrganizeWorkspaceTablesUsecase tables,
  final BrowseWorkspaceReferencesUsecase references,
) {
  Future<List<WorkspaceRecord>> records(
    WorkspaceView view,
    List<WorkspaceRecord> rows,
  ) async {
    final table = await tables.table(view.tableId);
    final columns = _columns(view, table);
    final result = <WorkspaceRecord>[];
    final labels = _PageLabels(tables, references);
    for (final row in rows) {
      result.add(await _record(columns, row, labels));
    }

    return result;
  }

  List<WorkspaceColumn> _columns(WorkspaceView view, WorkspaceTable table) =>
      table.columns
          .where(
            (column) =>
                column.type == .reference &&
                view.bindings.containsValue(column.id),
          )
          .toList();
  Future<WorkspaceRecord> _record(
    List<WorkspaceColumn> columns,
    WorkspaceRecord row,
    _PageLabels labels,
  ) async {
    final values = {...row.values};
    for (final column in columns) {
      values[column.id] = await labels.resolve(row, column);
    }

    return _withValues(row, values);
  }

  WorkspaceRecord _withValues(
    WorkspaceRecord row,
    Map<String, Object?> values,
  ) => WorkspaceRecord(
    id: row.id,
    tableId: row.tableId,
    values: values,
    revision: row.revision,
    restrictedReferenceColumns: row.restrictedReferenceColumns,
  );
}

class _PageLabels(
  final OrganizeWorkspaceTablesUsecase tables,
  final BrowseWorkspaceReferencesUsecase references,
) {
  final _labelsById = <({String tableId, String id}), String>{};
  final _labelColumns = <String, String>{};

  Future<String?> resolve(WorkspaceRecord row, WorkspaceColumn column) async {
    if (row.restrictedReferenceColumns.contains(column.id)) return null;
    try {
      final value = row.values[column.id];
      final tableId = column.targetTableId;
      if (references.reusePageLabels && tableId != null && value is String) {
        return await _single(tableId, value);
      }

      return await _labels(column, value);
    } on Object {
      return null;
    }
  }

  Future<String> _single(String tableId, String id) async {
    final key = (tableId: tableId, id: id);
    final existing = _labelsById[key];
    if (existing != null) return existing;
    final label = await _readSingle(tableId, id);
    _labelsById[key] = label;

    return label;
  }

  Future<String> _readSingle(String tableId, String id) async {
    final labelId =
        _labelColumns[tableId] ?? (await tables.table(tableId)).labelColumnId;
    final label = await _label(tableId, labelId, id);
    _labelColumns[tableId] = labelId;

    return label;
  }

  Future<String> _labels(WorkspaceColumn column, Object? value) async {
    final tableId = column.targetTableId;
    if (tableId == null) throw const WorkspaceTableException();
    final target = await tables.table(tableId);
    final labels = <String>[];
    for (final id in WorkspaceReferenceValue.ids(value)) {
      labels.add(await _label(target.id, target.labelColumnId, id));
    }

    return labels.join(', ');
  }

  Future<String> _label(String tableId, String labelId, String id) async {
    final row = await references.record(tableId, id);

    return row.values[labelId]?.toString() ?? '';
  }
}
