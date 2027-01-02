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

abstract class CloudProviderConsentState
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  CloudProviderConsentState._({
    this.id,
    required this.workspaceId,
    required this.userId,
    required this.version,
  });

  factory CloudProviderConsentState({
    int? id,
    required int workspaceId,
    required String userId,
    required int version,
  }) = _CloudProviderConsentStateImpl;

  factory CloudProviderConsentState.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return CloudProviderConsentState(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      userId: jsonSerialization['userId'] as String,
      version: jsonSerialization['version'] as int,
    );
  }

  static final t = CloudProviderConsentStateTable();

  static const db = CloudProviderConsentStateRepository._();

  @override
  int? id;

  int workspaceId;

  String userId;

  int version;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [CloudProviderConsentState]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CloudProviderConsentState copyWith({
    int? id,
    int? workspaceId,
    String? userId,
    int? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudProviderConsentState',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudProviderConsentState',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'version': version,
    };
  }

  static CloudProviderConsentStateInclude include() {
    return CloudProviderConsentStateInclude._();
  }

  static CloudProviderConsentStateIncludeList includeList({
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    CloudProviderConsentStateInclude? include,
  }) {
    return CloudProviderConsentStateIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudProviderConsentStateImpl extends CloudProviderConsentState {
  _CloudProviderConsentStateImpl({
    int? id,
    required int workspaceId,
    required String userId,
    required int version,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         userId: userId,
         version: version,
       );

  /// Returns a shallow copy of this [CloudProviderConsentState]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CloudProviderConsentState copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? userId,
    int? version,
  }) {
    return CloudProviderConsentState(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      version: version ?? this.version,
    );
  }
}

class CloudProviderConsentStateUpdateTable
    extends _is.UpdateTable<CloudProviderConsentStateTable> {
  CloudProviderConsentStateUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<String, String> userId(String value) => _is.ColumnValue(
    table.userId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );
}

class CloudProviderConsentStateTable extends _is.Table<int?> {
  CloudProviderConsentStateTable({super.tableRelation})
    : super(tableName: 'cloud_provider_consent_state') {
    updateTable = CloudProviderConsentStateUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    userId = _is.ColumnString(
      'userId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
  }

  late final CloudProviderConsentStateUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnString userId;

  late final _is.ColumnInt version;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    userId,
    version,
  ];
}

class CloudProviderConsentStateInclude extends _is.IncludeObject {
  CloudProviderConsentStateInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => CloudProviderConsentState.t;
}

class CloudProviderConsentStateIncludeList extends _is.IncludeList {
  CloudProviderConsentStateIncludeList._({
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CloudProviderConsentState.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => CloudProviderConsentState.t;
}

class CloudProviderConsentStateRepository {
  const CloudProviderConsentStateRepository._();

  /// Returns a list of [CloudProviderConsentState]s matching the given query parameters.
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
  Future<List<CloudProviderConsentState>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CloudProviderConsentState>(
      where: where?.call(CloudProviderConsentState.t),
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CloudProviderConsentState]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CloudProviderConsentState.t`.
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
  _ida.Stream<List<CloudProviderConsentState>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CloudProviderConsentState>(
      where: where?.call(CloudProviderConsentState.t),
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CloudProviderConsentState] matching the given query parameters.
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
  Future<CloudProviderConsentState?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    int? offset,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CloudProviderConsentState>(
      where: where?.call(CloudProviderConsentState.t),
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CloudProviderConsentState] by its [id] or null if no such row exists.
  Future<CloudProviderConsentState?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CloudProviderConsentState>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CloudProviderConsentState]s in the list and returns the inserted rows.
  ///
  /// The returned [CloudProviderConsentState]s will have their `id` fields set.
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
  Future<List<CloudProviderConsentState>> insert(
    _is.DatabaseSession session,
    List<CloudProviderConsentState> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CloudProviderConsentState>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CloudProviderConsentState] and returns the inserted row.
  ///
  /// The returned [CloudProviderConsentState] will have its `id` field set.
  Future<CloudProviderConsentState> insertRow(
    _is.DatabaseSession session,
    CloudProviderConsentState row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CloudProviderConsentState>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CloudProviderConsentState]s in the list and returns the resulting rows.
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
  /// The returned [CloudProviderConsentState]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderConsentState>> upsert(
    _is.DatabaseSession session,
    List<CloudProviderConsentState> rows, {
    required _is.ColumnSelections<CloudProviderConsentStateTable>
    conflictColumns,
    _is.ColumnSelections<CloudProviderConsentStateTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CloudProviderConsentState>(
      rows,
      conflictColumns: conflictColumns(CloudProviderConsentState.t),
      updateColumns: updateColumns?.call(CloudProviderConsentState.t),
      updateWhere: updateWhere?.call(CloudProviderConsentState.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CloudProviderConsentState] and returns the resulting row.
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
  /// The returned [CloudProviderConsentState] will have its `id` field set.
  Future<CloudProviderConsentState?> upsertRow(
    _is.DatabaseSession session,
    CloudProviderConsentState row, {
    required _is.ColumnSelections<CloudProviderConsentStateTable>
    conflictColumns,
    _is.ColumnSelections<CloudProviderConsentStateTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CloudProviderConsentState>(
      row,
      conflictColumns: conflictColumns(CloudProviderConsentState.t),
      updateColumns: updateColumns?.call(CloudProviderConsentState.t),
      updateWhere: updateWhere?.call(CloudProviderConsentState.t),
      transaction: transaction,
    );
  }

  /// Updates all [CloudProviderConsentState]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderConsentState>> update(
    _is.DatabaseSession session,
    List<CloudProviderConsentState> rows, {
    _is.ColumnSelections<CloudProviderConsentStateTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CloudProviderConsentState>(
      rows,
      columns: columns?.call(CloudProviderConsentState.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CloudProviderConsentState]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CloudProviderConsentState> updateRow(
    _is.DatabaseSession session,
    CloudProviderConsentState row, {
    _is.ColumnSelections<CloudProviderConsentStateTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CloudProviderConsentState>(
      row,
      columns: columns?.call(CloudProviderConsentState.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CloudProviderConsentState] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CloudProviderConsentState?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<CloudProviderConsentStateUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CloudProviderConsentState>(
      id,
      columnValues: columnValues(CloudProviderConsentState.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CloudProviderConsentState]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderConsentState>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CloudProviderConsentStateUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<CloudProviderConsentStateTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CloudProviderConsentState>(
      columnValues: columnValues(CloudProviderConsentState.t.updateTable),
      where: where(CloudProviderConsentState.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CloudProviderConsentState]s in the list and returns the deleted rows.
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
  Future<List<CloudProviderConsentState>> delete(
    _is.DatabaseSession session,
    List<CloudProviderConsentState> rows, {
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CloudProviderConsentState>(
      rows,
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CloudProviderConsentState].
  Future<CloudProviderConsentState> deleteRow(
    _is.DatabaseSession session,
    CloudProviderConsentState row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CloudProviderConsentState>(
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
  Future<List<CloudProviderConsentState>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudProviderConsentStateTable> where,
    _is.OrderByBuilder<CloudProviderConsentStateTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderConsentStateTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CloudProviderConsentState>(
      where: where(CloudProviderConsentState.t),
      orderBy: orderBy?.call(CloudProviderConsentState.t),
      orderByList: orderByList?.call(CloudProviderConsentState.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderConsentStateTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CloudProviderConsentState>(
      where: where?.call(CloudProviderConsentState.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CloudProviderConsentState] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudProviderConsentStateTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CloudProviderConsentState>(
      where: where(CloudProviderConsentState.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
