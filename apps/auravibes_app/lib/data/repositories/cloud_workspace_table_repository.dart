import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table_constraints.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_resource_mapper.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_resource_store.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:uuid/v7.dart';

class const CloudWorkspaceTableRepository(
  final CloudWorkspaceResourceStore _store,
) implements WorkspaceTableRepository {
  @override
  Future<List<WorkspaceTable>> list({String? parentId}) async {
    return (await _rows(
        _store,
        .table,
      )).map(_table).where((table) => table.parentId == parentId).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<WorkspaceTable> table(String id) async {
    final row = await _findRow(_store, .table, id);
    if (row == null) {
      throw const WorkspaceTableException(denied: true);
    }

    return _table(row);
  }

  @override
  Future<WorkspaceTable> create({
    required String name,
    required String labelName,
    String? parentId,
    String? aiConversationId,
  }) async {
    _rejectAiAttribution(aiConversationId);
    final id = const UuidV7().generate();
    final columnId = const UuidV7().generate();
    await _store.create(
      kind: .table,
      id: id,
      data: {
        'name': name,
        'parentId': parentId,
        'labelColumnId': columnId,
        'schemaRevision': 1,
        'columns': [
          {'id': columnId, 'name': labelName, 'type': 'text'},
        ],
      },
    );

    return await table(id);
  }

  @override
  Future<WorkspaceTable> updateMetadata({
    required WorkspaceTable table,
    required String name,
    required String? parentId,
    String? aiConversationId,
  }) async {
    _rejectAiAttribution(aiConversationId);
    await _store.update(
      kind: .table,
      id: table.id,
      revision: table.revision,
      data: {
        ...await _currentData(_store, table.id),
        'name': name,
        'parentId': parentId,
      },
    );

    return await this.table(table.id);
  }

  @override
  Future<WorkspaceTable> renameLabel({
    required WorkspaceTable table,
    required String name,
  }) => saveColumn(
    table: table,
    column: table.columns
        .firstWhere((column) => column.id == table.labelColumnId)
        .renamed(name),
  );

  @override
  Future<WorkspaceTable> saveColumn({
    required WorkspaceTable table,
    required WorkspaceColumn column,
    String? aiConversationId,
  }) async {
    _rejectAiAttribution(aiConversationId);
    final columns = table.withColumn(column);
    final current = await _currentData(_store, table.id);
    await _store.update(
      kind: .table,
      id: table.id,
      revision: table.revision,
      data: {
        ..._schemaUpdate(table, columns),
        'memberAccess': current['memberAccess'],
      },
    );

    return await this.table(table.id);
  }

  @override
  Future<List<WorkspaceRecord>> records(String tableId) async {
    final _ = await table(tableId);

    return (await _rows(
      _store,
      .tableRecord,
    )).map(_record).where((record) => record.tableId == tableId).toList();
  }

  @override
  Future<WorkspaceRecord> record(String tableId, String id) async {
    final _ = await table(tableId);
    final row = await _findRow(_store, .tableRecord, id);
    if (row == null) {
      throw const WorkspaceTableException(denied: true);
    }
    final record = _record(row);
    if (record.tableId != tableId) {
      throw const WorkspaceTableException(denied: true);
    }

    return record;
  }

  @override
  Future<WorkspaceRecord> createRecord({
    required WorkspaceTable table,
    required Map<String, Object?> values,
    String? aiConversationId,
  }) async {
    _rejectAiAttribution(aiConversationId);
    final id = const UuidV7().generate();
    await _store.create(
      kind: .tableRecord,
      id: id,
      data: {
        'tableId': table.id,
        'schemaRevision': table.schemaRevision,
        'values': values,
      },
    );

    return await record(table.id, id);
  }

  @override
  Future<WorkspaceRecord> updateRecord({
    required WorkspaceTable table,
    required WorkspaceRecord record,
    required Map<String, Object?> values,
    String? aiConversationId,
  }) async {
    _rejectAiAttribution(aiConversationId);
    await _store.update(
      kind: .tableRecord,
      id: record.id,
      revision: record.revision,
      data: {
        'tableId': table.id,
        'schemaRevision': table.schemaRevision,
        'values': values,
      },
    );

    return await this.record(table.id, record.id);
  }
}

void _rejectAiAttribution(String? conversationId) {
  if (conversationId != null) {
    throw const WorkspaceTableException(denied: true);
  }
}

Future<List<WorkspaceResource>> _rows(
  CloudWorkspaceResourceStore store,
  WorkspaceResourceKind kind,
) async {
  final rows = <WorkspaceResource>[];
  final seen = <String>{};
  String? cursor;
  do {
    final page = await _page(store, kind, cursor);
    rows.addAll(_active(page.resources));
    cursor = _nextCursor(page, seen);
  } while (cursor != null);

  return rows;
}

Future<WorkspaceResource?> _findRow(
  CloudWorkspaceResourceStore store,
  WorkspaceResourceKind kind,
  String id,
) async {
  final seen = <String>{};
  String? cursor;
  do {
    final page = await _page(store, kind, cursor);
    for (final row in _active(page.resources)) {
      if (row.resourceId == id) return row;
    }
    cursor = _nextCursor(page, seen);
  } while (cursor != null);

  return null;
}

String? _nextCursor(WorkspaceResourcePage page, Set<String> seen) {
  final cursor = page.nextResourceId;
  if (cursor != null && !seen.add(cursor)) {
    throw const WorkspaceTableException();
  }

  return cursor;
}

WorkspaceTable _table(WorkspaceResource row) =>
    _tableFromData(row, CloudResourceMapper.decode(row));
WorkspaceTable _tableFromData(
  WorkspaceResource row,
  Map<String, dynamic> data,
) => WorkspaceTable(
  id: row.resourceId,
  name: data['name'] as String,
  labelColumnId: data['labelColumnId'] as String,
  columns: _decodeColumns(data),
  revision: row.revision,
  schemaRevision: data['schemaRevision'] as int,
  parentId: data['parentId'] as String?,
  canManage: data['canManageTable'] == true,
  canEditRecords: data['canEditRecords'] == true,
  supportsSharing: true,
);

WorkspaceRecord _record(WorkspaceResource row) {
  final data = CloudResourceMapper.decode(row);

  return WorkspaceRecord(
    id: row.resourceId,
    tableId: data['tableId'] as String,
    values: (data['values'] as Map<String, dynamic>).cast<String, Object?>(),
    revision: row.revision,
    restrictedReferenceColumns: _restrictedColumns(data),
  );
}

Map<String, Object?> _schemaUpdate(
  WorkspaceTable table,
  List<WorkspaceColumn> columns,
) => {
  'name': table.name,
  'parentId': table.parentId,
  'labelColumnId': table.labelColumnId,
  'schemaRevision': WorkspaceTableConstraints.schemaRevision(table, columns),
  'columns': columns.map((column) => column.toJson()).toList(),
};
Iterable<WorkspaceResource> _active(List<WorkspaceResource> rows) =>
    rows.where((row) => row.deletedAt == null);
Future<WorkspaceResourcePage> _page(
  CloudWorkspaceResourceStore store,
  WorkspaceResourceKind kind,
  String? cursor,
) async => (await store.read(
  pages: [
    WorkspaceResourcePageRequest(
      resourceKind: kind,
      afterResourceId: cursor,
      limit: 100,
    ),
  ],
)).pages.single;
List<WorkspaceColumn> _columns(List<dynamic> values) =>
    values.cast<Map<String, dynamic>>().map(WorkspaceColumn.fromJson).toList();

List<WorkspaceColumn> _decodeColumns(Map<String, Object?> data) =>
    _columns(data['columns']! as List<dynamic>);

Future<Map<String, dynamic>> _currentData(
  CloudWorkspaceResourceStore store,
  String id,
) async {
  final row = await _findRow(store, .table, id);
  if (row == null) throw StateError('No element');

  return CloudResourceMapper.decode(row)..removeWhere(
    (key, _) => key == 'canManageTable' || key == 'canEditRecords',
  );
}

List<String> _restrictedColumns(Map<String, dynamic> data) =>
    (data['restrictedReferenceColumns'] as List<dynamic>? ?? const [])
        .cast<String>();
