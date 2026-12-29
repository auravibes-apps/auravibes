import 'dart:collection';

import 'package:auravibes_app/features/workspaces/models/workspace_column_validation.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:collection/collection.dart';

abstract final class WorkspaceTableConstraints {
  static const _equality = DeepCollectionEquality.unordered();

  static Map<String, Object?> defaults(
    List<WorkspaceColumn> columns,
    Map<String, Object?> values,
  ) => {
    for (final column in columns)
      if (column.defaultValue != null) column.id: column.defaultValue,
    ...values,
  };

  static int schemaRevision(
    WorkspaceTable table,
    List<WorkspaceColumn> columns,
  ) =>
      table.schemaRevision +
      (const DeepCollectionEquality().equals(
            _columnData(table.columns),
            _columnData(columns),
          )
          ? 0
          : 1);

  static void records(
    List<WorkspaceColumn> columns,
    Iterable<WorkspaceRecord> records,
  ) {
    final seen = <String, Set<Object?>>{};
    final unique = columns.where((column) => column.isUnique);
    final validate = WorkspaceColumnValidation.batchValidator(columns);
    for (final record in records) {
      validate(record.values);
      _remember(unique, record.values, seen);
    }
  }

  static List<WorkspaceRecord> violations(
    List<WorkspaceColumn> columns,
    List<WorkspaceRecord> records,
  ) {
    final invalid = <WorkspaceRecord>{
      for (final record in records)
        if (!WorkspaceColumnValidation.accepts(columns, record.values)) record,
    };
    for (final column in columns) {
      if (!column.isUnique) continue;
      _markDuplicates(column, records, invalid);
    }

    return records.where(invalid.contains).toList();
  }

  static Set<Object?> _valueSet() =>
      HashSet<Object?>(equals: _equality.equals, hashCode: _equality.hash);

  static void _remember(
    Iterable<WorkspaceColumn> columns,
    Map<String, Object?> record,
    Map<String, Set<Object?>> seen,
  ) {
    for (final column in columns) {
      final value = record[column.id];
      if (value == null) continue;
      final values = seen.putIfAbsent(column.id, _valueSet);
      if (!values.add(_comparison(column, value))) {
        throw const WorkspaceTableException();
      }
    }
  }

  static Map<Object?, String?> _ownerMap() => HashMap<Object?, String?>(
    equals: _equality.equals,
    hashCode: _equality.hash,
  );

  static Map<Object?, String?> _owners(
    WorkspaceColumn column,
    List<WorkspaceRecord> records,
  ) {
    final owners = _ownerMap();
    for (final record in records) {
      final value = record.values[column.id];
      if (value == null) continue;
      final key = _comparison(column, value);
      // Null marks a value shared by distinct record IDs.
      if (owners.putIfAbsent(key, () => record.id) != record.id) {
        owners[key] = null;
      }
    }

    return owners;
  }

  static void _markDuplicates(
    WorkspaceColumn column,
    List<WorkspaceRecord> records,
    Set<WorkspaceRecord> invalid,
  ) {
    final owners = _owners(column, records);
    for (final record in records) {
      final value = record.values[column.id];
      if (value != null && owners[_comparison(column, value)] == null) {
        final _ = invalid.add(record);
      }
    }
  }
}

Object? _comparison(WorkspaceColumn column, Object value) {
  if (column.type == .timestamp && value is String) {
    return DateTime.tryParse(value)?.toUtc().microsecondsSinceEpoch;
  }

  return _canonical(value);
}

Object _canonical(Object value) {
  if (value is Map &&
      value['amount'] is String &&
      value['currency'] is String) {
    return {
      'amount': _decimal(value['amount'] as String),
      'currency': value['currency'],
    };
  }

  return value;
}

String _decimal(String value) {
  final parts = value.split('.');
  final fraction = parts.length == 2
      ? parts.last.replaceFirst(RegExp(r'0+$'), '')
      : '';
  final whole = parts.firstOrNull ?? '';
  final result = fraction.isEmpty ? whole : '$whole.$fraction';

  return RegExp(r'^-?0(?:\.0*)?$').hasMatch(result) ? '0' : result;
}

List<Map<String, Object?>> _columnData(List<WorkspaceColumn> columns) =>
    columns.map((column) => column.toJson()).toList();
