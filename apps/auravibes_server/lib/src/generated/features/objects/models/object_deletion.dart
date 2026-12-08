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

abstract class ObjectDeletion
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ObjectDeletion._({
    this.id,
    required this.workspaceId,
    required this.objectId,
    required this.objectKey,
    required this.requestId,
    required this.expectedRevision,
    required this.requestedAt,
    this.completedAt,
    int? cleanupGeneration,
    this.uploadCleanupVerifiedAt,
    this.uploadCleanupVerifiedGeneration,
    this.uploadCleanupVerifiedExpiresAt,
    this.uploadCleanupVerifiedRegistrationId,
    required this.attempts,
    required this.availableAt,
    this.lastError,
  }) : cleanupGeneration = cleanupGeneration ?? 0;

  factory ObjectDeletion({
    int? id,
    required int workspaceId,
    required int objectId,
    required String objectKey,
    required String requestId,
    required int expectedRevision,
    required DateTime requestedAt,
    DateTime? completedAt,
    int? cleanupGeneration,
    DateTime? uploadCleanupVerifiedAt,
    int? uploadCleanupVerifiedGeneration,
    DateTime? uploadCleanupVerifiedExpiresAt,
    String? uploadCleanupVerifiedRegistrationId,
    required int attempts,
    required DateTime availableAt,
    String? lastError,
  }) = _ObjectDeletionImpl;

  factory ObjectDeletion.fromJson(Map<String, dynamic> jsonSerialization) {
    return ObjectDeletion(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      objectId: jsonSerialization['objectId'] as int,
      objectKey: jsonSerialization['objectKey'] as String,
      requestId: jsonSerialization['requestId'] as String,
      expectedRevision: jsonSerialization['expectedRevision'] as int,
      requestedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['requestedAt'],
      ),
      completedAt: jsonSerialization['completedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['completedAt'],
            ),
      cleanupGeneration: jsonSerialization['cleanupGeneration'] as int?,
      uploadCleanupVerifiedAt:
          jsonSerialization['uploadCleanupVerifiedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['uploadCleanupVerifiedAt'],
            ),
      uploadCleanupVerifiedGeneration:
          jsonSerialization['uploadCleanupVerifiedGeneration'] as int?,
      uploadCleanupVerifiedExpiresAt:
          jsonSerialization['uploadCleanupVerifiedExpiresAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['uploadCleanupVerifiedExpiresAt'],
            ),
      uploadCleanupVerifiedRegistrationId:
          jsonSerialization['uploadCleanupVerifiedRegistrationId'] as String?,
      attempts: jsonSerialization['attempts'] as int,
      availableAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['availableAt'],
      ),
      lastError: jsonSerialization['lastError'] as String?,
    );
  }

  static final t = ObjectDeletionTable();

  static const db = ObjectDeletionRepository._();

  @override
  int? id;

  int workspaceId;

  int objectId;

  String objectKey;

  String requestId;

  int expectedRevision;

  DateTime requestedAt;

  DateTime? completedAt;

  int cleanupGeneration;

  DateTime? uploadCleanupVerifiedAt;

  int? uploadCleanupVerifiedGeneration;

  DateTime? uploadCleanupVerifiedExpiresAt;

  String? uploadCleanupVerifiedRegistrationId;

  int attempts;

  DateTime availableAt;

  String? lastError;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ObjectDeletion]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ObjectDeletion copyWith({
    int? id,
    int? workspaceId,
    int? objectId,
    String? objectKey,
    String? requestId,
    int? expectedRevision,
    DateTime? requestedAt,
    DateTime? completedAt = const _is.$UndefinedDateTime(),
    int? cleanupGeneration,
    DateTime? uploadCleanupVerifiedAt = const _is.$UndefinedDateTime(),
    int? uploadCleanupVerifiedGeneration,
    DateTime? uploadCleanupVerifiedExpiresAt = const _is.$UndefinedDateTime(),
    String? uploadCleanupVerifiedRegistrationId,
    int? attempts,
    DateTime? availableAt,
    String? lastError,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ObjectDeletion',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'objectId': objectId,
      'objectKey': objectKey,
      'requestId': requestId,
      'expectedRevision': expectedRevision,
      'requestedAt': requestedAt.toJson(),
      if (completedAt != null) 'completedAt': completedAt?.toJson(),
      'cleanupGeneration': cleanupGeneration,
      if (uploadCleanupVerifiedAt != null)
        'uploadCleanupVerifiedAt': uploadCleanupVerifiedAt?.toJson(),
      if (uploadCleanupVerifiedGeneration != null)
        'uploadCleanupVerifiedGeneration': uploadCleanupVerifiedGeneration,
      if (uploadCleanupVerifiedExpiresAt != null)
        'uploadCleanupVerifiedExpiresAt': uploadCleanupVerifiedExpiresAt
            ?.toJson(),
      if (uploadCleanupVerifiedRegistrationId != null)
        'uploadCleanupVerifiedRegistrationId':
            uploadCleanupVerifiedRegistrationId,
      'attempts': attempts,
      'availableAt': availableAt.toJson(),
      if (lastError != null) 'lastError': lastError,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ObjectDeletion',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'objectId': objectId,
      'objectKey': objectKey,
      'requestId': requestId,
      'expectedRevision': expectedRevision,
      'requestedAt': requestedAt.toJson(),
      if (completedAt != null) 'completedAt': completedAt?.toJson(),
      'cleanupGeneration': cleanupGeneration,
      if (uploadCleanupVerifiedAt != null)
        'uploadCleanupVerifiedAt': uploadCleanupVerifiedAt?.toJson(),
      if (uploadCleanupVerifiedGeneration != null)
        'uploadCleanupVerifiedGeneration': uploadCleanupVerifiedGeneration,
      if (uploadCleanupVerifiedExpiresAt != null)
        'uploadCleanupVerifiedExpiresAt': uploadCleanupVerifiedExpiresAt
            ?.toJson(),
      if (uploadCleanupVerifiedRegistrationId != null)
        'uploadCleanupVerifiedRegistrationId':
            uploadCleanupVerifiedRegistrationId,
      'attempts': attempts,
      'availableAt': availableAt.toJson(),
      if (lastError != null) 'lastError': lastError,
    };
  }

  static ObjectDeletionInclude include() {
    return ObjectDeletionInclude._();
  }

  static ObjectDeletionIncludeList includeList({
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    ObjectDeletionInclude? include,
  }) {
    return ObjectDeletionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ObjectDeletionImpl extends ObjectDeletion {
  _ObjectDeletionImpl({
    int? id,
    required int workspaceId,
    required int objectId,
    required String objectKey,
    required String requestId,
    required int expectedRevision,
    required DateTime requestedAt,
    DateTime? completedAt,
    int? cleanupGeneration,
    DateTime? uploadCleanupVerifiedAt,
    int? uploadCleanupVerifiedGeneration,
    DateTime? uploadCleanupVerifiedExpiresAt,
    String? uploadCleanupVerifiedRegistrationId,
    required int attempts,
    required DateTime availableAt,
    String? lastError,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         objectId: objectId,
         objectKey: objectKey,
         requestId: requestId,
         expectedRevision: expectedRevision,
         requestedAt: requestedAt,
         completedAt: completedAt,
         cleanupGeneration: cleanupGeneration,
         uploadCleanupVerifiedAt: uploadCleanupVerifiedAt,
         uploadCleanupVerifiedGeneration: uploadCleanupVerifiedGeneration,
         uploadCleanupVerifiedExpiresAt: uploadCleanupVerifiedExpiresAt,
         uploadCleanupVerifiedRegistrationId:
             uploadCleanupVerifiedRegistrationId,
         attempts: attempts,
         availableAt: availableAt,
         lastError: lastError,
       );

  /// Returns a shallow copy of this [ObjectDeletion]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ObjectDeletion copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    int? objectId,
    String? objectKey,
    String? requestId,
    int? expectedRevision,
    DateTime? requestedAt,
    DateTime? completedAt = const _is.$UndefinedDateTime(),
    int? cleanupGeneration,
    DateTime? uploadCleanupVerifiedAt = const _is.$UndefinedDateTime(),
    Object? uploadCleanupVerifiedGeneration = _Undefined,
    DateTime? uploadCleanupVerifiedExpiresAt = const _is.$UndefinedDateTime(),
    Object? uploadCleanupVerifiedRegistrationId = _Undefined,
    int? attempts,
    DateTime? availableAt,
    Object? lastError = _Undefined,
  }) {
    return ObjectDeletion(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      objectId: objectId ?? this.objectId,
      objectKey: objectKey ?? this.objectKey,
      requestId: requestId ?? this.requestId,
      expectedRevision: expectedRevision ?? this.expectedRevision,
      requestedAt: requestedAt ?? this.requestedAt,
      completedAt: completedAt is _is.UndefinedSentinel
          ? this.completedAt
          : completedAt,
      cleanupGeneration: cleanupGeneration ?? this.cleanupGeneration,
      uploadCleanupVerifiedAt: uploadCleanupVerifiedAt is _is.UndefinedSentinel
          ? this.uploadCleanupVerifiedAt
          : uploadCleanupVerifiedAt,
      uploadCleanupVerifiedGeneration: uploadCleanupVerifiedGeneration is int?
          ? uploadCleanupVerifiedGeneration
          : this.uploadCleanupVerifiedGeneration,
      uploadCleanupVerifiedExpiresAt:
          uploadCleanupVerifiedExpiresAt is _is.UndefinedSentinel
          ? this.uploadCleanupVerifiedExpiresAt
          : uploadCleanupVerifiedExpiresAt,
      uploadCleanupVerifiedRegistrationId:
          uploadCleanupVerifiedRegistrationId is String?
          ? uploadCleanupVerifiedRegistrationId
          : this.uploadCleanupVerifiedRegistrationId,
      attempts: attempts ?? this.attempts,
      availableAt: availableAt ?? this.availableAt,
      lastError: lastError is String? ? lastError : this.lastError,
    );
  }
}

class ObjectDeletionUpdateTable extends _is.UpdateTable<ObjectDeletionTable> {
  ObjectDeletionUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<int, int> objectId(int value) => _is.ColumnValue(
    table.objectId,
    value,
  );

  _is.ColumnValue<String, String> objectKey(String value) => _is.ColumnValue(
    table.objectKey,
    value,
  );

  _is.ColumnValue<String, String> requestId(String value) => _is.ColumnValue(
    table.requestId,
    value,
  );

  _is.ColumnValue<int, int> expectedRevision(int value) => _is.ColumnValue(
    table.expectedRevision,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> requestedAt(DateTime value) =>
      _is.ColumnValue(
        table.requestedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> completedAt(DateTime? value) =>
      _is.ColumnValue(
        table.completedAt,
        value,
      );

  _is.ColumnValue<int, int> cleanupGeneration(int value) => _is.ColumnValue(
    table.cleanupGeneration,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> uploadCleanupVerifiedAt(
    DateTime? value,
  ) => _is.ColumnValue(
    table.uploadCleanupVerifiedAt,
    value,
  );

  _is.ColumnValue<int, int> uploadCleanupVerifiedGeneration(int? value) =>
      _is.ColumnValue(
        table.uploadCleanupVerifiedGeneration,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> uploadCleanupVerifiedExpiresAt(
    DateTime? value,
  ) => _is.ColumnValue(
    table.uploadCleanupVerifiedExpiresAt,
    value,
  );

  _is.ColumnValue<String, String> uploadCleanupVerifiedRegistrationId(
    String? value,
  ) => _is.ColumnValue(
    table.uploadCleanupVerifiedRegistrationId,
    value,
  );

  _is.ColumnValue<int, int> attempts(int value) => _is.ColumnValue(
    table.attempts,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> availableAt(DateTime value) =>
      _is.ColumnValue(
        table.availableAt,
        value,
      );

  _is.ColumnValue<String, String> lastError(String? value) => _is.ColumnValue(
    table.lastError,
    value,
  );
}

class ObjectDeletionTable extends _is.Table<int?> {
  ObjectDeletionTable({super.tableRelation})
    : super(tableName: 'object_deletion') {
    updateTable = ObjectDeletionUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    objectId = _is.ColumnInt(
      'objectId',
      this,
    );
    objectKey = _is.ColumnString(
      'objectKey',
      this,
    );
    requestId = _is.ColumnString(
      'requestId',
      this,
    );
    expectedRevision = _is.ColumnInt(
      'expectedRevision',
      this,
    );
    requestedAt = _is.ColumnDateTime(
      'requestedAt',
      this,
    );
    completedAt = _is.ColumnDateTime(
      'completedAt',
      this,
    );
    cleanupGeneration = _is.ColumnInt(
      'cleanupGeneration',
      this,
      hasDefault: true,
    );
    uploadCleanupVerifiedAt = _is.ColumnDateTime(
      'uploadCleanupVerifiedAt',
      this,
    );
    uploadCleanupVerifiedGeneration = _is.ColumnInt(
      'uploadCleanupVerifiedGeneration',
      this,
    );
    uploadCleanupVerifiedExpiresAt = _is.ColumnDateTime(
      'uploadCleanupVerifiedExpiresAt',
      this,
    );
    uploadCleanupVerifiedRegistrationId = _is.ColumnString(
      'uploadCleanupVerifiedRegistrationId',
      this,
    );
    attempts = _is.ColumnInt(
      'attempts',
      this,
    );
    availableAt = _is.ColumnDateTime(
      'availableAt',
      this,
    );
    lastError = _is.ColumnString(
      'lastError',
      this,
    );
  }

  late final ObjectDeletionUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnInt objectId;

  late final _is.ColumnString objectKey;

  late final _is.ColumnString requestId;

  late final _is.ColumnInt expectedRevision;

  late final _is.ColumnDateTime requestedAt;

  late final _is.ColumnDateTime completedAt;

  late final _is.ColumnInt cleanupGeneration;

  late final _is.ColumnDateTime uploadCleanupVerifiedAt;

  late final _is.ColumnInt uploadCleanupVerifiedGeneration;

  late final _is.ColumnDateTime uploadCleanupVerifiedExpiresAt;

  late final _is.ColumnString uploadCleanupVerifiedRegistrationId;

  late final _is.ColumnInt attempts;

  late final _is.ColumnDateTime availableAt;

  late final _is.ColumnString lastError;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    objectId,
    objectKey,
    requestId,
    expectedRevision,
    requestedAt,
    completedAt,
    cleanupGeneration,
    uploadCleanupVerifiedAt,
    uploadCleanupVerifiedGeneration,
    uploadCleanupVerifiedExpiresAt,
    uploadCleanupVerifiedRegistrationId,
    attempts,
    availableAt,
    lastError,
  ];
}

class ObjectDeletionInclude extends _is.IncludeObject {
  ObjectDeletionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ObjectDeletion.t;
}

class ObjectDeletionIncludeList extends _is.IncludeList {
  ObjectDeletionIncludeList._({
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ObjectDeletion.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ObjectDeletion.t;
}

class ObjectDeletionRepository {
  const ObjectDeletionRepository._();

  /// Returns a list of [ObjectDeletion]s matching the given query parameters.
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
  Future<List<ObjectDeletion>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ObjectDeletion>(
      where: where?.call(ObjectDeletion.t),
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ObjectDeletion]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ObjectDeletion.t`.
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
  _ida.Stream<List<ObjectDeletion>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ObjectDeletion>(
      where: where?.call(ObjectDeletion.t),
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ObjectDeletion] matching the given query parameters.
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
  Future<ObjectDeletion?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    int? offset,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ObjectDeletion>(
      where: where?.call(ObjectDeletion.t),
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ObjectDeletion] by its [id] or null if no such row exists.
  Future<ObjectDeletion?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ObjectDeletion>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ObjectDeletion]s in the list and returns the inserted rows.
  ///
  /// The returned [ObjectDeletion]s will have their `id` fields set.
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
  Future<List<ObjectDeletion>> insert(
    _is.DatabaseSession session,
    List<ObjectDeletion> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ObjectDeletion>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ObjectDeletion] and returns the inserted row.
  ///
  /// The returned [ObjectDeletion] will have its `id` field set.
  Future<ObjectDeletion> insertRow(
    _is.DatabaseSession session,
    ObjectDeletion row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ObjectDeletion>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ObjectDeletion]s in the list and returns the resulting rows.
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
  /// The returned [ObjectDeletion]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ObjectDeletion>> upsert(
    _is.DatabaseSession session,
    List<ObjectDeletion> rows, {
    required _is.ColumnSelections<ObjectDeletionTable> conflictColumns,
    _is.ColumnSelections<ObjectDeletionTable>? updateColumns,
    _is.WhereExpressionBuilder<ObjectDeletionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ObjectDeletion>(
      rows,
      conflictColumns: conflictColumns(ObjectDeletion.t),
      updateColumns: updateColumns?.call(ObjectDeletion.t),
      updateWhere: updateWhere?.call(ObjectDeletion.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ObjectDeletion] and returns the resulting row.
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
  /// The returned [ObjectDeletion] will have its `id` field set.
  Future<ObjectDeletion?> upsertRow(
    _is.DatabaseSession session,
    ObjectDeletion row, {
    required _is.ColumnSelections<ObjectDeletionTable> conflictColumns,
    _is.ColumnSelections<ObjectDeletionTable>? updateColumns,
    _is.WhereExpressionBuilder<ObjectDeletionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ObjectDeletion>(
      row,
      conflictColumns: conflictColumns(ObjectDeletion.t),
      updateColumns: updateColumns?.call(ObjectDeletion.t),
      updateWhere: updateWhere?.call(ObjectDeletion.t),
      transaction: transaction,
    );
  }

  /// Updates all [ObjectDeletion]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ObjectDeletion>> update(
    _is.DatabaseSession session,
    List<ObjectDeletion> rows, {
    _is.ColumnSelections<ObjectDeletionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ObjectDeletion>(
      rows,
      columns: columns?.call(ObjectDeletion.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ObjectDeletion]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ObjectDeletion> updateRow(
    _is.DatabaseSession session,
    ObjectDeletion row, {
    _is.ColumnSelections<ObjectDeletionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ObjectDeletion>(
      row,
      columns: columns?.call(ObjectDeletion.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ObjectDeletion] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ObjectDeletion?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ObjectDeletionUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ObjectDeletion>(
      id,
      columnValues: columnValues(ObjectDeletion.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ObjectDeletion]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ObjectDeletion>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ObjectDeletionUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ObjectDeletionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ObjectDeletion>(
      columnValues: columnValues(ObjectDeletion.t.updateTable),
      where: where(ObjectDeletion.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ObjectDeletion]s in the list and returns the deleted rows.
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
  Future<List<ObjectDeletion>> delete(
    _is.DatabaseSession session,
    List<ObjectDeletion> rows, {
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ObjectDeletion>(
      rows,
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ObjectDeletion].
  Future<ObjectDeletion> deleteRow(
    _is.DatabaseSession session,
    ObjectDeletion row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ObjectDeletion>(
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
  Future<List<ObjectDeletion>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ObjectDeletionTable> where,
    _is.OrderByBuilder<ObjectDeletionTable>? orderBy,
    _is.OrderByListBuilder<ObjectDeletionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ObjectDeletion>(
      where: where(ObjectDeletion.t),
      orderBy: orderBy?.call(ObjectDeletion.t),
      orderByList: orderByList?.call(ObjectDeletion.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ObjectDeletionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ObjectDeletion>(
      where: where?.call(ObjectDeletion.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ObjectDeletion] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ObjectDeletionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ObjectDeletion>(
      where: where(ObjectDeletion.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
