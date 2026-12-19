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

abstract class ProviderAdmission
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ProviderAdmission._({
    this.id,
    required this.jobId,
    required this.workspaceId,
    required this.providerId,
    required this.leaseToken,
    required this.createdAt,
  });

  factory ProviderAdmission({
    int? id,
    required int jobId,
    required int workspaceId,
    required String providerId,
    required String leaseToken,
    required DateTime createdAt,
  }) = _ProviderAdmissionImpl;

  factory ProviderAdmission.fromJson(Map<String, dynamic> jsonSerialization) {
    return ProviderAdmission(
      id: jsonSerialization['id'] as int?,
      jobId: jsonSerialization['jobId'] as int,
      workspaceId: jsonSerialization['workspaceId'] as int,
      providerId: jsonSerialization['providerId'] as String,
      leaseToken: jsonSerialization['leaseToken'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = ProviderAdmissionTable();

  static const db = ProviderAdmissionRepository._();

  @override
  int? id;

  int jobId;

  int workspaceId;

  String providerId;

  String leaseToken;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ProviderAdmission]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ProviderAdmission copyWith({
    int? id,
    int? jobId,
    int? workspaceId,
    String? providerId,
    String? leaseToken,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ProviderAdmission',
      if (id != null) 'id': id,
      'jobId': jobId,
      'workspaceId': workspaceId,
      'providerId': providerId,
      'leaseToken': leaseToken,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ProviderAdmission',
      if (id != null) 'id': id,
      'jobId': jobId,
      'workspaceId': workspaceId,
      'providerId': providerId,
      'leaseToken': leaseToken,
      'createdAt': createdAt.toJson(),
    };
  }

  static ProviderAdmissionInclude include() {
    return ProviderAdmissionInclude._();
  }

  static ProviderAdmissionIncludeList includeList({
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    ProviderAdmissionInclude? include,
  }) {
    return ProviderAdmissionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ProviderAdmissionImpl extends ProviderAdmission {
  _ProviderAdmissionImpl({
    int? id,
    required int jobId,
    required int workspaceId,
    required String providerId,
    required String leaseToken,
    required DateTime createdAt,
  }) : super._(
         id: id,
         jobId: jobId,
         workspaceId: workspaceId,
         providerId: providerId,
         leaseToken: leaseToken,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ProviderAdmission]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ProviderAdmission copyWith({
    Object? id = _Undefined,
    int? jobId,
    int? workspaceId,
    String? providerId,
    String? leaseToken,
    DateTime? createdAt,
  }) {
    return ProviderAdmission(
      id: id is int? ? id : this.id,
      jobId: jobId ?? this.jobId,
      workspaceId: workspaceId ?? this.workspaceId,
      providerId: providerId ?? this.providerId,
      leaseToken: leaseToken ?? this.leaseToken,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ProviderAdmissionUpdateTable
    extends _is.UpdateTable<ProviderAdmissionTable> {
  ProviderAdmissionUpdateTable(super.table);

  _is.ColumnValue<int, int> jobId(int value) => _is.ColumnValue(
    table.jobId,
    value,
  );

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<String, String> providerId(String value) => _is.ColumnValue(
    table.providerId,
    value,
  );

  _is.ColumnValue<String, String> leaseToken(String value) => _is.ColumnValue(
    table.leaseToken,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ProviderAdmissionTable extends _is.Table<int?> {
  ProviderAdmissionTable({super.tableRelation})
    : super(tableName: 'provider_admission') {
    updateTable = ProviderAdmissionUpdateTable(this);
    jobId = _is.ColumnInt(
      'jobId',
      this,
    );
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    providerId = _is.ColumnString(
      'providerId',
      this,
    );
    leaseToken = _is.ColumnString(
      'leaseToken',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final ProviderAdmissionUpdateTable updateTable;

  late final _is.ColumnInt jobId;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnString providerId;

  late final _is.ColumnString leaseToken;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    jobId,
    workspaceId,
    providerId,
    leaseToken,
    createdAt,
  ];
}

class ProviderAdmissionInclude extends _is.IncludeObject {
  ProviderAdmissionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ProviderAdmission.t;
}

class ProviderAdmissionIncludeList extends _is.IncludeList {
  ProviderAdmissionIncludeList._({
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ProviderAdmission.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ProviderAdmission.t;
}

class ProviderAdmissionRepository {
  const ProviderAdmissionRepository._();

  /// Returns a list of [ProviderAdmission]s matching the given query parameters.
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
  Future<List<ProviderAdmission>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ProviderAdmission>(
      where: where?.call(ProviderAdmission.t),
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ProviderAdmission]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ProviderAdmission.t`.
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
  _ida.Stream<List<ProviderAdmission>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ProviderAdmission>(
      where: where?.call(ProviderAdmission.t),
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ProviderAdmission] matching the given query parameters.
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
  Future<ProviderAdmission?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    int? offset,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ProviderAdmission>(
      where: where?.call(ProviderAdmission.t),
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ProviderAdmission] by its [id] or null if no such row exists.
  Future<ProviderAdmission?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ProviderAdmission>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ProviderAdmission]s in the list and returns the inserted rows.
  ///
  /// The returned [ProviderAdmission]s will have their `id` fields set.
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
  Future<List<ProviderAdmission>> insert(
    _is.DatabaseSession session,
    List<ProviderAdmission> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ProviderAdmission>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ProviderAdmission] and returns the inserted row.
  ///
  /// The returned [ProviderAdmission] will have its `id` field set.
  Future<ProviderAdmission> insertRow(
    _is.DatabaseSession session,
    ProviderAdmission row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ProviderAdmission>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ProviderAdmission]s in the list and returns the resulting rows.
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
  /// The returned [ProviderAdmission]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ProviderAdmission>> upsert(
    _is.DatabaseSession session,
    List<ProviderAdmission> rows, {
    required _is.ColumnSelections<ProviderAdmissionTable> conflictColumns,
    _is.ColumnSelections<ProviderAdmissionTable>? updateColumns,
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ProviderAdmission>(
      rows,
      conflictColumns: conflictColumns(ProviderAdmission.t),
      updateColumns: updateColumns?.call(ProviderAdmission.t),
      updateWhere: updateWhere?.call(ProviderAdmission.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ProviderAdmission] and returns the resulting row.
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
  /// The returned [ProviderAdmission] will have its `id` field set.
  Future<ProviderAdmission?> upsertRow(
    _is.DatabaseSession session,
    ProviderAdmission row, {
    required _is.ColumnSelections<ProviderAdmissionTable> conflictColumns,
    _is.ColumnSelections<ProviderAdmissionTable>? updateColumns,
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ProviderAdmission>(
      row,
      conflictColumns: conflictColumns(ProviderAdmission.t),
      updateColumns: updateColumns?.call(ProviderAdmission.t),
      updateWhere: updateWhere?.call(ProviderAdmission.t),
      transaction: transaction,
    );
  }

  /// Updates all [ProviderAdmission]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ProviderAdmission>> update(
    _is.DatabaseSession session,
    List<ProviderAdmission> rows, {
    _is.ColumnSelections<ProviderAdmissionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ProviderAdmission>(
      rows,
      columns: columns?.call(ProviderAdmission.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ProviderAdmission]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ProviderAdmission> updateRow(
    _is.DatabaseSession session,
    ProviderAdmission row, {
    _is.ColumnSelections<ProviderAdmissionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ProviderAdmission>(
      row,
      columns: columns?.call(ProviderAdmission.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ProviderAdmission] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ProviderAdmission?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ProviderAdmissionUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ProviderAdmission>(
      id,
      columnValues: columnValues(ProviderAdmission.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ProviderAdmission]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ProviderAdmission>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ProviderAdmissionUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ProviderAdmissionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ProviderAdmission>(
      columnValues: columnValues(ProviderAdmission.t.updateTable),
      where: where(ProviderAdmission.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ProviderAdmission]s in the list and returns the deleted rows.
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
  Future<List<ProviderAdmission>> delete(
    _is.DatabaseSession session,
    List<ProviderAdmission> rows, {
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ProviderAdmission>(
      rows,
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ProviderAdmission].
  Future<ProviderAdmission> deleteRow(
    _is.DatabaseSession session,
    ProviderAdmission row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ProviderAdmission>(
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
  Future<List<ProviderAdmission>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ProviderAdmissionTable> where,
    _is.OrderByBuilder<ProviderAdmissionTable>? orderBy,
    _is.OrderByListBuilder<ProviderAdmissionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ProviderAdmission>(
      where: where(ProviderAdmission.t),
      orderBy: orderBy?.call(ProviderAdmission.t),
      orderByList: orderByList?.call(ProviderAdmission.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ProviderAdmissionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ProviderAdmission>(
      where: where?.call(ProviderAdmission.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ProviderAdmission] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ProviderAdmissionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ProviderAdmission>(
      where: where(ProviderAdmission.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
