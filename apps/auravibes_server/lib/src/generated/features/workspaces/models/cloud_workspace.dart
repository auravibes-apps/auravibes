/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;

import 'package:serverpod/serverpod.dart' as _is;

abstract class CloudWorkspace
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  CloudWorkspace._({
    this.id,
    required this.name,
    required this.ownerUserId,
    required this.revision,
    required this.sequence,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.erasureRequestedAt,
  });

  factory CloudWorkspace({
    int? id,
    required String name,
    required String ownerUserId,
    required int revision,
    required int sequence,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? deletedAt,
    DateTime? erasureRequestedAt,
  }) = _CloudWorkspaceImpl;

  factory CloudWorkspace.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudWorkspace(
      id: jsonSerialization['id'] as int?,
      name: jsonSerialization['name'] as String,
      ownerUserId: jsonSerialization['ownerUserId'] as String,
      revision: jsonSerialization['revision'] as int,
      sequence: jsonSerialization['sequence'] as int,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
      erasureRequestedAt: jsonSerialization['erasureRequestedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['erasureRequestedAt'],
            ),
    );
  }

  static final t = CloudWorkspaceTable();

  static const db = CloudWorkspaceRepository._();

  @override
  int? id;

  String name;

  String ownerUserId;

  int revision;

  int sequence;

  DateTime createdAt;

  DateTime updatedAt;

  DateTime? deletedAt;

  DateTime? erasureRequestedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [CloudWorkspace]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CloudWorkspace copyWith({
    int? id,
    String? name,
    String? ownerUserId,
    int? revision,
    int? sequence,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? erasureRequestedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudWorkspace',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId,
      'revision': revision,
      'sequence': sequence,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (erasureRequestedAt != null)
        'erasureRequestedAt': erasureRequestedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudWorkspace',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId,
      'revision': revision,
      'sequence': sequence,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (erasureRequestedAt != null)
        'erasureRequestedAt': erasureRequestedAt?.toJson(),
    };
  }

  static CloudWorkspaceInclude include() {
    return CloudWorkspaceInclude._();
  }

  static CloudWorkspaceIncludeList includeList({
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    CloudWorkspaceInclude? include,
  }) {
    return CloudWorkspaceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudWorkspaceImpl extends CloudWorkspace {
  _CloudWorkspaceImpl({
    int? id,
    required String name,
    required String ownerUserId,
    required int revision,
    required int sequence,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? deletedAt,
    DateTime? erasureRequestedAt,
  }) : super._(
         id: id,
         name: name,
         ownerUserId: ownerUserId,
         revision: revision,
         sequence: sequence,
         createdAt: createdAt,
         updatedAt: updatedAt,
         deletedAt: deletedAt,
         erasureRequestedAt: erasureRequestedAt,
       );

  /// Returns a shallow copy of this [CloudWorkspace]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CloudWorkspace copyWith({
    Object? id = _Undefined,
    String? name,
    String? ownerUserId,
    int? revision,
    int? sequence,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? erasureRequestedAt = const _is.$UndefinedDateTime(),
  }) {
    return CloudWorkspace(
      id: id is int? ? id : this.id,
      name: name ?? this.name,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      revision: revision ?? this.revision,
      sequence: sequence ?? this.sequence,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt is _is.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
      erasureRequestedAt: erasureRequestedAt is _is.UndefinedSentinel
          ? this.erasureRequestedAt
          : erasureRequestedAt,
    );
  }
}

class CloudWorkspaceUpdateTable extends _is.UpdateTable<CloudWorkspaceTable> {
  CloudWorkspaceUpdateTable(super.table);

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> ownerUserId(String value) => _is.ColumnValue(
    table.ownerUserId,
    value,
  );

  _is.ColumnValue<int, int> revision(int value) => _is.ColumnValue(
    table.revision,
    value,
  );

  _is.ColumnValue<int, int> sequence(int value) => _is.ColumnValue(
    table.sequence,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> deletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.deletedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> erasureRequestedAt(DateTime? value) =>
      _is.ColumnValue(
        table.erasureRequestedAt,
        value,
      );
}

class CloudWorkspaceTable extends _is.Table<int?> {
  CloudWorkspaceTable({super.tableRelation})
    : super(tableName: 'cloud_workspace') {
    updateTable = CloudWorkspaceUpdateTable(this);
    name = _is.ColumnString(
      'name',
      this,
    );
    ownerUserId = _is.ColumnString(
      'ownerUserId',
      this,
    );
    revision = _is.ColumnInt(
      'revision',
      this,
    );
    sequence = _is.ColumnInt(
      'sequence',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
    deletedAt = _is.ColumnDateTime(
      'deletedAt',
      this,
    );
    erasureRequestedAt = _is.ColumnDateTime(
      'erasureRequestedAt',
      this,
    );
  }

  late final CloudWorkspaceUpdateTable updateTable;

  late final _is.ColumnString name;

  late final _is.ColumnString ownerUserId;

  late final _is.ColumnInt revision;

  late final _is.ColumnInt sequence;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime updatedAt;

  late final _is.ColumnDateTime deletedAt;

  late final _is.ColumnDateTime erasureRequestedAt;

  @override
  List<_is.Column> get columns => [
    id,
    name,
    ownerUserId,
    revision,
    sequence,
    createdAt,
    updatedAt,
    deletedAt,
    erasureRequestedAt,
  ];
}

class CloudWorkspaceInclude extends _is.IncludeObject {
  CloudWorkspaceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => CloudWorkspace.t;
}

class CloudWorkspaceIncludeList extends _is.IncludeList {
  CloudWorkspaceIncludeList._({
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CloudWorkspace.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => CloudWorkspace.t;
}

class CloudWorkspaceRepository {
  const CloudWorkspaceRepository._();

  /// Returns a list of [CloudWorkspace]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<CloudWorkspace>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CloudWorkspace>(
      where: where?.call(CloudWorkspace.t),
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CloudWorkspace]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `CloudWorkspace.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<CloudWorkspace>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CloudWorkspace>(
      where: where?.call(CloudWorkspace.t),
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CloudWorkspace] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<CloudWorkspace?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    int? offset,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CloudWorkspace>(
      where: where?.call(CloudWorkspace.t),
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CloudWorkspace] by its [id] or null if no such row exists.
  Future<CloudWorkspace?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CloudWorkspace>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CloudWorkspace]s in the list and returns the inserted rows.
  ///
  /// The returned [CloudWorkspace]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> insert(
    _is.DatabaseSession session,
    List<CloudWorkspace> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CloudWorkspace>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CloudWorkspace] and returns the inserted row.
  ///
  /// The returned [CloudWorkspace] will have its `id` field set.
  Future<CloudWorkspace> insertRow(
    _is.DatabaseSession session,
    CloudWorkspace row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CloudWorkspace>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CloudWorkspace]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [CloudWorkspace]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> upsert(
    _is.DatabaseSession session,
    List<CloudWorkspace> rows, {
    required _is.ColumnSelections<CloudWorkspaceTable> conflictColumns,
    _is.ColumnSelections<CloudWorkspaceTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CloudWorkspace>(
      rows,
      conflictColumns: conflictColumns(CloudWorkspace.t),
      updateColumns: updateColumns?.call(CloudWorkspace.t),
      updateWhere: updateWhere?.call(CloudWorkspace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CloudWorkspace] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [CloudWorkspace] will have its `id` field set.
  Future<CloudWorkspace?> upsertRow(
    _is.DatabaseSession session,
    CloudWorkspace row, {
    required _is.ColumnSelections<CloudWorkspaceTable> conflictColumns,
    _is.ColumnSelections<CloudWorkspaceTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CloudWorkspace>(
      row,
      conflictColumns: conflictColumns(CloudWorkspace.t),
      updateColumns: updateColumns?.call(CloudWorkspace.t),
      updateWhere: updateWhere?.call(CloudWorkspace.t),
      transaction: transaction,
    );
  }

  /// Updates all [CloudWorkspace]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> update(
    _is.DatabaseSession session,
    List<CloudWorkspace> rows, {
    _is.ColumnSelections<CloudWorkspaceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CloudWorkspace>(
      rows,
      columns: columns?.call(CloudWorkspace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CloudWorkspace]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CloudWorkspace> updateRow(
    _is.DatabaseSession session,
    CloudWorkspace row, {
    _is.ColumnSelections<CloudWorkspaceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CloudWorkspace>(
      row,
      columns: columns?.call(CloudWorkspace.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CloudWorkspace] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CloudWorkspace?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<CloudWorkspaceUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CloudWorkspace>(
      id,
      columnValues: columnValues(CloudWorkspace.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CloudWorkspace]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CloudWorkspaceUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<CloudWorkspaceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CloudWorkspace>(
      columnValues: columnValues(CloudWorkspace.t.updateTable),
      where: where(CloudWorkspace.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CloudWorkspace]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> delete(
    _is.DatabaseSession session,
    List<CloudWorkspace> rows, {
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CloudWorkspace>(
      rows,
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CloudWorkspace].
  Future<CloudWorkspace> deleteRow(
    _is.DatabaseSession session,
    CloudWorkspace row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CloudWorkspace>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudWorkspace>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudWorkspaceTable> where,
    _is.OrderByBuilder<CloudWorkspaceTable>? orderBy,
    _is.OrderByListBuilder<CloudWorkspaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CloudWorkspace>(
      where: where(CloudWorkspace.t),
      orderBy: orderBy?.call(CloudWorkspace.t),
      orderByList: orderByList?.call(CloudWorkspace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudWorkspaceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CloudWorkspace>(
      where: where?.call(CloudWorkspace.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CloudWorkspace] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudWorkspaceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CloudWorkspace>(
      where: where(CloudWorkspace.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
