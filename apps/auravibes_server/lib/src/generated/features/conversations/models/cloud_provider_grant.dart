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

abstract class CloudProviderGrant
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  CloudProviderGrant._({
    this.id,
    required this.workspaceId,
    required this.userId,
    required this.routeRevision,
    required this.scopeRevision,
    required this.recipient,
    required this.createdAt,
    this.revokedAt,
  });

  factory CloudProviderGrant({
    int? id,
    required int workspaceId,
    required String userId,
    required String routeRevision,
    required String scopeRevision,
    required String recipient,
    required DateTime createdAt,
    DateTime? revokedAt,
  }) = _CloudProviderGrantImpl;

  factory CloudProviderGrant.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudProviderGrant(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      userId: jsonSerialization['userId'] as String,
      routeRevision: jsonSerialization['routeRevision'] as String,
      scopeRevision: jsonSerialization['scopeRevision'] as String,
      recipient: jsonSerialization['recipient'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
    );
  }

  static final t = CloudProviderGrantTable();

  static const db = CloudProviderGrantRepository._();

  @override
  int? id;

  int workspaceId;

  String userId;

  String routeRevision;

  String scopeRevision;

  String recipient;

  DateTime createdAt;

  DateTime? revokedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [CloudProviderGrant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CloudProviderGrant copyWith({
    int? id,
    int? workspaceId,
    String? userId,
    String? routeRevision,
    String? scopeRevision,
    String? recipient,
    DateTime? createdAt,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudProviderGrant',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'recipient': recipient,
      'createdAt': createdAt.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudProviderGrant',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'recipient': recipient,
      'createdAt': createdAt.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  static CloudProviderGrantInclude include() {
    return CloudProviderGrantInclude._();
  }

  static CloudProviderGrantIncludeList includeList({
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    CloudProviderGrantInclude? include,
  }) {
    return CloudProviderGrantIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudProviderGrantImpl extends CloudProviderGrant {
  _CloudProviderGrantImpl({
    int? id,
    required int workspaceId,
    required String userId,
    required String routeRevision,
    required String scopeRevision,
    required String recipient,
    required DateTime createdAt,
    DateTime? revokedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         userId: userId,
         routeRevision: routeRevision,
         scopeRevision: scopeRevision,
         recipient: recipient,
         createdAt: createdAt,
         revokedAt: revokedAt,
       );

  /// Returns a shallow copy of this [CloudProviderGrant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CloudProviderGrant copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? userId,
    String? routeRevision,
    String? scopeRevision,
    String? recipient,
    DateTime? createdAt,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
  }) {
    return CloudProviderGrant(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      routeRevision: routeRevision ?? this.routeRevision,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      recipient: recipient ?? this.recipient,
      createdAt: createdAt ?? this.createdAt,
      revokedAt: revokedAt is _is.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
    );
  }
}

class CloudProviderGrantUpdateTable
    extends _is.UpdateTable<CloudProviderGrantTable> {
  CloudProviderGrantUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<String, String> userId(String value) => _is.ColumnValue(
    table.userId,
    value,
  );

  _is.ColumnValue<String, String> routeRevision(String value) =>
      _is.ColumnValue(
        table.routeRevision,
        value,
      );

  _is.ColumnValue<String, String> scopeRevision(String value) =>
      _is.ColumnValue(
        table.scopeRevision,
        value,
      );

  _is.ColumnValue<String, String> recipient(String value) => _is.ColumnValue(
    table.recipient,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> revokedAt(DateTime? value) =>
      _is.ColumnValue(
        table.revokedAt,
        value,
      );
}

class CloudProviderGrantTable extends _is.Table<int?> {
  CloudProviderGrantTable({super.tableRelation})
    : super(tableName: 'cloud_provider_grant') {
    updateTable = CloudProviderGrantUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    userId = _is.ColumnString(
      'userId',
      this,
    );
    routeRevision = _is.ColumnString(
      'routeRevision',
      this,
    );
    scopeRevision = _is.ColumnString(
      'scopeRevision',
      this,
    );
    recipient = _is.ColumnString(
      'recipient',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    revokedAt = _is.ColumnDateTime(
      'revokedAt',
      this,
    );
  }

  late final CloudProviderGrantUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnString userId;

  late final _is.ColumnString routeRevision;

  late final _is.ColumnString scopeRevision;

  late final _is.ColumnString recipient;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime revokedAt;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    userId,
    routeRevision,
    scopeRevision,
    recipient,
    createdAt,
    revokedAt,
  ];
}

class CloudProviderGrantInclude extends _is.IncludeObject {
  CloudProviderGrantInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => CloudProviderGrant.t;
}

class CloudProviderGrantIncludeList extends _is.IncludeList {
  CloudProviderGrantIncludeList._({
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CloudProviderGrant.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => CloudProviderGrant.t;
}

class CloudProviderGrantRepository {
  const CloudProviderGrantRepository._();

  /// Returns a list of [CloudProviderGrant]s matching the given query parameters.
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
  Future<List<CloudProviderGrant>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CloudProviderGrant>(
      where: where?.call(CloudProviderGrant.t),
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CloudProviderGrant]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CloudProviderGrant.t`.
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
  _ida.Stream<List<CloudProviderGrant>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CloudProviderGrant>(
      where: where?.call(CloudProviderGrant.t),
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CloudProviderGrant] matching the given query parameters.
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
  Future<CloudProviderGrant?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    int? offset,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CloudProviderGrant>(
      where: where?.call(CloudProviderGrant.t),
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CloudProviderGrant] by its [id] or null if no such row exists.
  Future<CloudProviderGrant?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CloudProviderGrant>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CloudProviderGrant]s in the list and returns the inserted rows.
  ///
  /// The returned [CloudProviderGrant]s will have their `id` fields set.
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
  Future<List<CloudProviderGrant>> insert(
    _is.DatabaseSession session,
    List<CloudProviderGrant> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CloudProviderGrant>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CloudProviderGrant] and returns the inserted row.
  ///
  /// The returned [CloudProviderGrant] will have its `id` field set.
  Future<CloudProviderGrant> insertRow(
    _is.DatabaseSession session,
    CloudProviderGrant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CloudProviderGrant>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CloudProviderGrant]s in the list and returns the resulting rows.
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
  /// The returned [CloudProviderGrant]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderGrant>> upsert(
    _is.DatabaseSession session,
    List<CloudProviderGrant> rows, {
    required _is.ColumnSelections<CloudProviderGrantTable> conflictColumns,
    _is.ColumnSelections<CloudProviderGrantTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CloudProviderGrant>(
      rows,
      conflictColumns: conflictColumns(CloudProviderGrant.t),
      updateColumns: updateColumns?.call(CloudProviderGrant.t),
      updateWhere: updateWhere?.call(CloudProviderGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CloudProviderGrant] and returns the resulting row.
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
  /// The returned [CloudProviderGrant] will have its `id` field set.
  Future<CloudProviderGrant?> upsertRow(
    _is.DatabaseSession session,
    CloudProviderGrant row, {
    required _is.ColumnSelections<CloudProviderGrantTable> conflictColumns,
    _is.ColumnSelections<CloudProviderGrantTable>? updateColumns,
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CloudProviderGrant>(
      row,
      conflictColumns: conflictColumns(CloudProviderGrant.t),
      updateColumns: updateColumns?.call(CloudProviderGrant.t),
      updateWhere: updateWhere?.call(CloudProviderGrant.t),
      transaction: transaction,
    );
  }

  /// Updates all [CloudProviderGrant]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderGrant>> update(
    _is.DatabaseSession session,
    List<CloudProviderGrant> rows, {
    _is.ColumnSelections<CloudProviderGrantTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CloudProviderGrant>(
      rows,
      columns: columns?.call(CloudProviderGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CloudProviderGrant]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CloudProviderGrant> updateRow(
    _is.DatabaseSession session,
    CloudProviderGrant row, {
    _is.ColumnSelections<CloudProviderGrantTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CloudProviderGrant>(
      row,
      columns: columns?.call(CloudProviderGrant.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CloudProviderGrant] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CloudProviderGrant?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<CloudProviderGrantUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CloudProviderGrant>(
      id,
      columnValues: columnValues(CloudProviderGrant.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CloudProviderGrant]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CloudProviderGrant>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CloudProviderGrantUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<CloudProviderGrantTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CloudProviderGrant>(
      columnValues: columnValues(CloudProviderGrant.t.updateTable),
      where: where(CloudProviderGrant.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CloudProviderGrant]s in the list and returns the deleted rows.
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
  Future<List<CloudProviderGrant>> delete(
    _is.DatabaseSession session,
    List<CloudProviderGrant> rows, {
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CloudProviderGrant>(
      rows,
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CloudProviderGrant].
  Future<CloudProviderGrant> deleteRow(
    _is.DatabaseSession session,
    CloudProviderGrant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CloudProviderGrant>(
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
  Future<List<CloudProviderGrant>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudProviderGrantTable> where,
    _is.OrderByBuilder<CloudProviderGrantTable>? orderBy,
    _is.OrderByListBuilder<CloudProviderGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CloudProviderGrant>(
      where: where(CloudProviderGrant.t),
      orderBy: orderBy?.call(CloudProviderGrant.t),
      orderByList: orderByList?.call(CloudProviderGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CloudProviderGrantTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CloudProviderGrant>(
      where: where?.call(CloudProviderGrant.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CloudProviderGrant] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CloudProviderGrantTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CloudProviderGrant>(
      where: where(CloudProviderGrant.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
