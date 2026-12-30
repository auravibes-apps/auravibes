import 'dart:convert';

import 'package:auravibes_app/features/workspaces/models/workspace_csv_input.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_reference_value.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/usecases/workspace_csv_records.dart';
import 'package:csv/csv.dart';

class const ExportWorkspaceCsvUsecase(
  final WorkspaceCsvRepository _repository,
) {
  Future<String> call(String tableId) => stream(tableId).join();

  Stream<String> stream(String tableId) => csv.encoder.bind(_rows(tableId));

  Stream<List<String>> _rows(String tableId) async* {
    final table = await _repository.table(tableId);
    yield _headers(table);
    await for (final record in WorkspaceCsvRecords(_repository)(tableId)) {
      yield await _row(table, record);
    }
  }

  Future<List<String>> _row(
    WorkspaceTable table,
    WorkspaceRecord record,
  ) async {
    final row = <String>[_text(record.id)];
    for (final column in table.columns) {
      final value = _authorizedValue(record, column.id);
      row.add(_cell(column, value));
      if (column.type == .reference) {
        row.add(await _labels(column, value));
      }
    }

    return row;
  }

  Future<String> _labels(WorkspaceColumn column, Object? value) async {
    final ids = WorkspaceReferenceValue.ids(value);
    if (ids.isEmpty) return '';
    final target = await _labelTable(column.targetTableId, ids);
    if (target == null) return '';
    final labels = await _Labels(_repository, target, ids).read();

    return column.referenceMultiple ? jsonEncode(labels) : _text(labels.single);
  }

  Future<WorkspaceTable?> _labelTable(String? id, List<String> ids) async {
    if (id == null) throw const WorkspaceTableException();
    try {
      return await _repository.table(id);
    } on WorkspaceTableException catch (error) {
      if (error.conflict) rethrow;
      for (final recordId in ids) {
        if (!await _repository.readableDeletedReference(id, recordId)) rethrow;
      }

      return null;
    }
  }
}

String _cell(WorkspaceColumn column, Object? value) {
  if (value == null) return '';
  if (column.type == .reference && !column.referenceMultiple) {
    return _text(value as String);
  }

  return value is String ? _text(value) : jsonEncode(value);
}

List<String> _headers(WorkspaceTable table) => [
  'Record ID',
  for (final column in table.columns) ...[
    _text('${column.name} [${column.id}]'),
    if (column.type == .reference)
      _text('${column.name} labels [${column.id}]'),
  ],
];

String _text(String value) =>
    value.isEmpty ||
        value.startsWith('"') ||
        RegExp(r'^\s*[=+@-]').hasMatch(value)
    ? jsonEncode(value)
    : value;

Object? _authorizedValue(WorkspaceRecord record, String id) =>
    record.restrictedReferenceColumns.contains(id) ? null : record.values[id];

// Keep the bound ID list within one normal CSV page.
const _maxLookupIds = 100;

class _Labels(
  final WorkspaceCsvRepository repository,
  final WorkspaceTable table,
  final List<String> ids,
) {
  final found = <String, String>{};
  bool get _canLookup =>
      ids.length <= _maxLookupIds &&
      table.columns.any(
        (column) => column.id == table.labelColumnId && column.type == .text,
      );

  Future<List<String>> read() async {
    await for (final record in _records()) {
      _remember(record);
      if (found.length == ids.length) break;
    }

    return ids.map((id) => found[id] ?? '').toList();
  }

  Stream<WorkspaceRecord> _records() async* {
    if (repository case final WorkspaceCsvRecordLookup lookup when _canLookup) {
      yield* Stream.fromIterable(await lookup.recordsById(table.id, ids));

      return;
    }
    yield* WorkspaceCsvRecords(repository)(table.id);
  }

  void _remember(WorkspaceRecord record) {
    if (!ids.contains(record.id)) return;
    found[record.id] = record.values[table.labelColumnId] as String? ?? '';
  }
}
