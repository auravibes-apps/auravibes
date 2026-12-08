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

abstract class RecentModelSelection
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  RecentModelSelection._({
    this.id,
    required this.workspaceId,
    required this.userId,
    required this.selectionId,
    required this.selectedAt,
  });

  factory RecentModelSelection({
    int? id,
    required int workspaceId,
    required String userId,
    required String selectionId,
    required DateTime selectedAt,
  }) = _RecentModelSelectionImpl;

  factory RecentModelSelection.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RecentModelSelection(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      userId: jsonSerialization['userId'] as String,
      selectionId: jsonSerialization['selectionId'] as String,
      selectedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['selectedAt'],
      ),
    );
  }

  static final t = RecentModelSelectionTable();

  static const db = RecentModelSelectionRepository._();

  @override
  int? id;

  int workspaceId;

  String userId;

  String selectionId;

  DateTime selectedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [RecentModelSelection]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RecentModelSelection copyWith({
    int? id,
    int? workspaceId,
    String? userId,
    String? selectionId,
    DateTime? selectedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RecentModelSelection',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'selectionId': selectionId,
      'selectedAt': selectedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RecentModelSelection',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'selectionId': selectionId,
      'selectedAt': selectedAt.toJson(),
    };
  }

  static RecentModelSelectionInclude include() {
    return RecentModelSelectionInclude._();
  }

  static RecentModelSelectionIncludeList includeList({
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    RecentModelSelectionInclude? include,
  }) {
    return RecentModelSelectionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RecentModelSelectionImpl extends RecentModelSelection {
  _RecentModelSelectionImpl({
    int? id,
    required int workspaceId,
    required String userId,
    required String selectionId,
    required DateTime selectedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         userId: userId,
         selectionId: selectionId,
         selectedAt: selectedAt,
       );

  /// Returns a shallow copy of this [RecentModelSelection]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RecentModelSelection copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? userId,
    String? selectionId,
    DateTime? selectedAt,
  }) {
    return RecentModelSelection(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      selectionId: selectionId ?? this.selectionId,
      selectedAt: selectedAt ?? this.selectedAt,
    );
  }
}

class RecentModelSelectionUpdateTable
    extends _is.UpdateTable<RecentModelSelectionTable> {
  RecentModelSelectionUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<String, String> userId(String value) => _is.ColumnValue(
    table.userId,
    value,
  );

  _is.ColumnValue<String, String> selectionId(String value) => _is.ColumnValue(
    table.selectionId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> selectedAt(DateTime value) =>
      _is.ColumnValue(
        table.selectedAt,
        value,
      );
}

class RecentModelSelectionTable extends _is.Table<int?> {
  RecentModelSelectionTable({super.tableRelation})
    : super(tableName: 'recent_model_selection') {
    updateTable = RecentModelSelectionUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    userId = _is.ColumnString(
      'userId',
      this,
    );
    selectionId = _is.ColumnString(
      'selectionId',
      this,
    );
    selectedAt = _is.ColumnDateTime(
      'selectedAt',
      this,
    );
  }

  late final RecentModelSelectionUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnString userId;

  late final _is.ColumnString selectionId;

  late final _is.ColumnDateTime selectedAt;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    userId,
    selectionId,
    selectedAt,
  ];
}

class RecentModelSelectionInclude extends _is.IncludeObject {
  RecentModelSelectionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => RecentModelSelection.t;
}

class RecentModelSelectionIncludeList extends _is.IncludeList {
  RecentModelSelectionIncludeList._({
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(RecentModelSelection.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => RecentModelSelection.t;
}

class RecentModelSelectionRepository {
  const RecentModelSelectionRepository._();

  /// Returns a list of [RecentModelSelection]s matching the given query parameters.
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
  Future<List<RecentModelSelection>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<RecentModelSelection>(
      where: where?.call(RecentModelSelection.t),
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [RecentModelSelection]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `RecentModelSelection.t`.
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
  _ida.Stream<List<RecentModelSelection>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<RecentModelSelection>(
      where: where?.call(RecentModelSelection.t),
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [RecentModelSelection] matching the given query parameters.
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
  Future<RecentModelSelection?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    int? offset,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<RecentModelSelection>(
      where: where?.call(RecentModelSelection.t),
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [RecentModelSelection] by its [id] or null if no such row exists.
  Future<RecentModelSelection?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<RecentModelSelection>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [RecentModelSelection]s in the list and returns the inserted rows.
  ///
  /// The returned [RecentModelSelection]s will have their `id` fields set.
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
  Future<List<RecentModelSelection>> insert(
    _is.DatabaseSession session,
    List<RecentModelSelection> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<RecentModelSelection>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [RecentModelSelection] and returns the inserted row.
  ///
  /// The returned [RecentModelSelection] will have its `id` field set.
  Future<RecentModelSelection> insertRow(
    _is.DatabaseSession session,
    RecentModelSelection row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<RecentModelSelection>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [RecentModelSelection]s in the list and returns the resulting rows.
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
  /// The returned [RecentModelSelection]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecentModelSelection>> upsert(
    _is.DatabaseSession session,
    List<RecentModelSelection> rows, {
    required _is.ColumnSelections<RecentModelSelectionTable> conflictColumns,
    _is.ColumnSelections<RecentModelSelectionTable>? updateColumns,
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<RecentModelSelection>(
      rows,
      conflictColumns: conflictColumns(RecentModelSelection.t),
      updateColumns: updateColumns?.call(RecentModelSelection.t),
      updateWhere: updateWhere?.call(RecentModelSelection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [RecentModelSelection] and returns the resulting row.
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
  /// The returned [RecentModelSelection] will have its `id` field set.
  Future<RecentModelSelection?> upsertRow(
    _is.DatabaseSession session,
    RecentModelSelection row, {
    required _is.ColumnSelections<RecentModelSelectionTable> conflictColumns,
    _is.ColumnSelections<RecentModelSelectionTable>? updateColumns,
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<RecentModelSelection>(
      row,
      conflictColumns: conflictColumns(RecentModelSelection.t),
      updateColumns: updateColumns?.call(RecentModelSelection.t),
      updateWhere: updateWhere?.call(RecentModelSelection.t),
      transaction: transaction,
    );
  }

  /// Updates all [RecentModelSelection]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecentModelSelection>> update(
    _is.DatabaseSession session,
    List<RecentModelSelection> rows, {
    _is.ColumnSelections<RecentModelSelectionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<RecentModelSelection>(
      rows,
      columns: columns?.call(RecentModelSelection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [RecentModelSelection]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<RecentModelSelection> updateRow(
    _is.DatabaseSession session,
    RecentModelSelection row, {
    _is.ColumnSelections<RecentModelSelectionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<RecentModelSelection>(
      row,
      columns: columns?.call(RecentModelSelection.t),
      transaction: transaction,
    );
  }

  /// Updates a single [RecentModelSelection] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<RecentModelSelection?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<RecentModelSelectionUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<RecentModelSelection>(
      id,
      columnValues: columnValues(RecentModelSelection.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [RecentModelSelection]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecentModelSelection>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<RecentModelSelectionUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<RecentModelSelectionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<RecentModelSelection>(
      columnValues: columnValues(RecentModelSelection.t.updateTable),
      where: where(RecentModelSelection.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [RecentModelSelection]s in the list and returns the deleted rows.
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
  Future<List<RecentModelSelection>> delete(
    _is.DatabaseSession session,
    List<RecentModelSelection> rows, {
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<RecentModelSelection>(
      rows,
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [RecentModelSelection].
  Future<RecentModelSelection> deleteRow(
    _is.DatabaseSession session,
    RecentModelSelection row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<RecentModelSelection>(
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
  Future<List<RecentModelSelection>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RecentModelSelectionTable> where,
    _is.OrderByBuilder<RecentModelSelectionTable>? orderBy,
    _is.OrderByListBuilder<RecentModelSelectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<RecentModelSelection>(
      where: where(RecentModelSelection.t),
      orderBy: orderBy?.call(RecentModelSelection.t),
      orderByList: orderByList?.call(RecentModelSelection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecentModelSelectionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<RecentModelSelection>(
      where: where?.call(RecentModelSelection.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [RecentModelSelection] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RecentModelSelectionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<RecentModelSelection>(
      where: where(RecentModelSelection.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
