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

abstract class ConversationLabel
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ConversationLabel._({
    this.id,
    required this.workspaceId,
    required this.stableId,
    required this.name,
    required this.normalizedName,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ConversationLabel({
    int? id,
    required int workspaceId,
    required String stableId,
    required String name,
    required String normalizedName,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ConversationLabelImpl;

  factory ConversationLabel.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationLabel(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      stableId: jsonSerialization['stableId'] as String,
      name: jsonSerialization['name'] as String,
      normalizedName: jsonSerialization['normalizedName'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = ConversationLabelTable();

  static const db = ConversationLabelRepository._();

  @override
  int? id;

  int workspaceId;

  String stableId;

  String name;

  String normalizedName;

  DateTime createdAt;

  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ConversationLabel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ConversationLabel copyWith({
    int? id,
    int? workspaceId,
    String? stableId,
    String? name,
    String? normalizedName,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationLabel',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'stableId': stableId,
      'name': name,
      'normalizedName': normalizedName,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationLabel',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'stableId': stableId,
      'name': name,
      'normalizedName': normalizedName,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  static ConversationLabelInclude include() {
    return ConversationLabelInclude._();
  }

  static ConversationLabelIncludeList includeList({
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    ConversationLabelInclude? include,
  }) {
    return ConversationLabelIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationLabelImpl extends ConversationLabel {
  _ConversationLabelImpl({
    int? id,
    required int workspaceId,
    required String stableId,
    required String name,
    required String normalizedName,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         stableId: stableId,
         name: name,
         normalizedName: normalizedName,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [ConversationLabel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ConversationLabel copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? stableId,
    String? name,
    String? normalizedName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConversationLabel(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      stableId: stableId ?? this.stableId,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ConversationLabelUpdateTable
    extends _is.UpdateTable<ConversationLabelTable> {
  ConversationLabelUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<String, String> stableId(String value) => _is.ColumnValue(
    table.stableId,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> normalizedName(String value) =>
      _is.ColumnValue(
        table.normalizedName,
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
}

class ConversationLabelTable extends _is.Table<int?> {
  ConversationLabelTable({super.tableRelation})
    : super(tableName: 'conversation_label') {
    updateTable = ConversationLabelUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    stableId = _is.ColumnString(
      'stableId',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    normalizedName = _is.ColumnString(
      'normalizedName',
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
  }

  late final ConversationLabelUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnString stableId;

  late final _is.ColumnString name;

  late final _is.ColumnString normalizedName;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    stableId,
    name,
    normalizedName,
    createdAt,
    updatedAt,
  ];
}

class ConversationLabelInclude extends _is.IncludeObject {
  ConversationLabelInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ConversationLabel.t;
}

class ConversationLabelIncludeList extends _is.IncludeList {
  ConversationLabelIncludeList._({
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ConversationLabel.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ConversationLabel.t;
}

class ConversationLabelRepository {
  const ConversationLabelRepository._();

  /// Returns a list of [ConversationLabel]s matching the given query parameters.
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
  Future<List<ConversationLabel>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ConversationLabel>(
      where: where?.call(ConversationLabel.t),
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ConversationLabel]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ConversationLabel.t`.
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
  _ida.Stream<List<ConversationLabel>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ConversationLabel>(
      where: where?.call(ConversationLabel.t),
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ConversationLabel] matching the given query parameters.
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
  Future<ConversationLabel?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    int? offset,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ConversationLabel>(
      where: where?.call(ConversationLabel.t),
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ConversationLabel] by its [id] or null if no such row exists.
  Future<ConversationLabel?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ConversationLabel>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ConversationLabel]s in the list and returns the inserted rows.
  ///
  /// The returned [ConversationLabel]s will have their `id` fields set.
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
  Future<List<ConversationLabel>> insert(
    _is.DatabaseSession session,
    List<ConversationLabel> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ConversationLabel>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ConversationLabel] and returns the inserted row.
  ///
  /// The returned [ConversationLabel] will have its `id` field set.
  Future<ConversationLabel> insertRow(
    _is.DatabaseSession session,
    ConversationLabel row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ConversationLabel>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ConversationLabel]s in the list and returns the resulting rows.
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
  /// The returned [ConversationLabel]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationLabel>> upsert(
    _is.DatabaseSession session,
    List<ConversationLabel> rows, {
    required _is.ColumnSelections<ConversationLabelTable> conflictColumns,
    _is.ColumnSelections<ConversationLabelTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationLabelTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ConversationLabel>(
      rows,
      conflictColumns: conflictColumns(ConversationLabel.t),
      updateColumns: updateColumns?.call(ConversationLabel.t),
      updateWhere: updateWhere?.call(ConversationLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ConversationLabel] and returns the resulting row.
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
  /// The returned [ConversationLabel] will have its `id` field set.
  Future<ConversationLabel?> upsertRow(
    _is.DatabaseSession session,
    ConversationLabel row, {
    required _is.ColumnSelections<ConversationLabelTable> conflictColumns,
    _is.ColumnSelections<ConversationLabelTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationLabelTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ConversationLabel>(
      row,
      conflictColumns: conflictColumns(ConversationLabel.t),
      updateColumns: updateColumns?.call(ConversationLabel.t),
      updateWhere: updateWhere?.call(ConversationLabel.t),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationLabel]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationLabel>> update(
    _is.DatabaseSession session,
    List<ConversationLabel> rows, {
    _is.ColumnSelections<ConversationLabelTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ConversationLabel>(
      rows,
      columns: columns?.call(ConversationLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ConversationLabel]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ConversationLabel> updateRow(
    _is.DatabaseSession session,
    ConversationLabel row, {
    _is.ColumnSelections<ConversationLabelTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ConversationLabel>(
      row,
      columns: columns?.call(ConversationLabel.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ConversationLabel] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ConversationLabel?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ConversationLabelUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ConversationLabel>(
      id,
      columnValues: columnValues(ConversationLabel.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationLabel]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationLabel>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ConversationLabelUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ConversationLabelTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ConversationLabel>(
      columnValues: columnValues(ConversationLabel.t.updateTable),
      where: where(ConversationLabel.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ConversationLabel]s in the list and returns the deleted rows.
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
  Future<List<ConversationLabel>> delete(
    _is.DatabaseSession session,
    List<ConversationLabel> rows, {
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ConversationLabel>(
      rows,
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ConversationLabel].
  Future<ConversationLabel> deleteRow(
    _is.DatabaseSession session,
    ConversationLabel row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ConversationLabel>(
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
  Future<List<ConversationLabel>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationLabelTable> where,
    _is.OrderByBuilder<ConversationLabelTable>? orderBy,
    _is.OrderByListBuilder<ConversationLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ConversationLabel>(
      where: where(ConversationLabel.t),
      orderBy: orderBy?.call(ConversationLabel.t),
      orderByList: orderByList?.call(ConversationLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationLabelTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ConversationLabel>(
      where: where?.call(ConversationLabel.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ConversationLabel] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationLabelTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ConversationLabel>(
      where: where(ConversationLabel.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
