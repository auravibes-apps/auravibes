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

abstract class ConversationMessage
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ConversationMessage._({
    this.id,
    required this.workspaceId,
    required this.conversationId,
    this.providerGrantId,
    bool? sharingConsentRequired,
    required this.stableId,
    this.turnId,
    required this.role,
    required this.kind,
    required this.status,
    required this.content,
    this.metadataJson,
    this.pendingOrder,
    this.pendingAt,
    this.compactedThroughMessageId,
    required this.revision,
    required this.createdAt,
    required this.updatedAt,
  }) : sharingConsentRequired = sharingConsentRequired ?? false;

  factory ConversationMessage({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    required String stableId,
    int? turnId,
    required String role,
    required String kind,
    required String status,
    required String content,
    String? metadataJson,
    int? pendingOrder,
    DateTime? pendingAt,
    int? compactedThroughMessageId,
    required int revision,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ConversationMessageImpl;

  factory ConversationMessage.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationMessage(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      conversationId: jsonSerialization['conversationId'] as int,
      providerGrantId: jsonSerialization['providerGrantId'] as int?,
      sharingConsentRequired:
          jsonSerialization['sharingConsentRequired'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['sharingConsentRequired'],
            ),
      stableId: jsonSerialization['stableId'] as String,
      turnId: jsonSerialization['turnId'] as int?,
      role: jsonSerialization['role'] as String,
      kind: jsonSerialization['kind'] as String,
      status: jsonSerialization['status'] as String,
      content: jsonSerialization['content'] as String,
      metadataJson: jsonSerialization['metadataJson'] as String?,
      pendingOrder: jsonSerialization['pendingOrder'] as int?,
      pendingAt: jsonSerialization['pendingAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['pendingAt']),
      compactedThroughMessageId:
          jsonSerialization['compactedThroughMessageId'] as int?,
      revision: jsonSerialization['revision'] as int,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = ConversationMessageTable();

  static const db = ConversationMessageRepository._();

  @override
  int? id;

  int workspaceId;

  int conversationId;

  int? providerGrantId;

  bool sharingConsentRequired;

  String stableId;

  int? turnId;

  String role;

  String kind;

  String status;

  String content;

  String? metadataJson;

  int? pendingOrder;

  DateTime? pendingAt;

  int? compactedThroughMessageId;

  int revision;

  DateTime createdAt;

  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ConversationMessage]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ConversationMessage copyWith({
    int? id,
    int? workspaceId,
    int? conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    String? stableId,
    int? turnId,
    String? role,
    String? kind,
    String? status,
    String? content,
    String? metadataJson,
    int? pendingOrder,
    DateTime? pendingAt = const _is.$UndefinedDateTime(),
    int? compactedThroughMessageId,
    int? revision,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationMessage',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      'stableId': stableId,
      if (turnId != null) 'turnId': turnId,
      'role': role,
      'kind': kind,
      'status': status,
      'content': content,
      if (metadataJson != null) 'metadataJson': metadataJson,
      if (pendingOrder != null) 'pendingOrder': pendingOrder,
      if (pendingAt != null) 'pendingAt': pendingAt?.toJson(),
      if (compactedThroughMessageId != null)
        'compactedThroughMessageId': compactedThroughMessageId,
      'revision': revision,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationMessage',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      'stableId': stableId,
      if (turnId != null) 'turnId': turnId,
      'role': role,
      'kind': kind,
      'status': status,
      'content': content,
      if (metadataJson != null) 'metadataJson': metadataJson,
      if (pendingOrder != null) 'pendingOrder': pendingOrder,
      if (pendingAt != null) 'pendingAt': pendingAt?.toJson(),
      if (compactedThroughMessageId != null)
        'compactedThroughMessageId': compactedThroughMessageId,
      'revision': revision,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  static ConversationMessageInclude include() {
    return ConversationMessageInclude._();
  }

  static ConversationMessageIncludeList includeList({
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    ConversationMessageInclude? include,
  }) {
    return ConversationMessageIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationMessageImpl extends ConversationMessage {
  _ConversationMessageImpl({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    required String stableId,
    int? turnId,
    required String role,
    required String kind,
    required String status,
    required String content,
    String? metadataJson,
    int? pendingOrder,
    DateTime? pendingAt,
    int? compactedThroughMessageId,
    required int revision,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         conversationId: conversationId,
         providerGrantId: providerGrantId,
         sharingConsentRequired: sharingConsentRequired,
         stableId: stableId,
         turnId: turnId,
         role: role,
         kind: kind,
         status: status,
         content: content,
         metadataJson: metadataJson,
         pendingOrder: pendingOrder,
         pendingAt: pendingAt,
         compactedThroughMessageId: compactedThroughMessageId,
         revision: revision,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [ConversationMessage]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ConversationMessage copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    int? conversationId,
    Object? providerGrantId = _Undefined,
    bool? sharingConsentRequired,
    String? stableId,
    Object? turnId = _Undefined,
    String? role,
    String? kind,
    String? status,
    String? content,
    Object? metadataJson = _Undefined,
    Object? pendingOrder = _Undefined,
    DateTime? pendingAt = const _is.$UndefinedDateTime(),
    Object? compactedThroughMessageId = _Undefined,
    int? revision,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConversationMessage(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      conversationId: conversationId ?? this.conversationId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      sharingConsentRequired:
          sharingConsentRequired ?? this.sharingConsentRequired,
      stableId: stableId ?? this.stableId,
      turnId: turnId is int? ? turnId : this.turnId,
      role: role ?? this.role,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      content: content ?? this.content,
      metadataJson: metadataJson is String? ? metadataJson : this.metadataJson,
      pendingOrder: pendingOrder is int? ? pendingOrder : this.pendingOrder,
      pendingAt: pendingAt is _is.UndefinedSentinel
          ? this.pendingAt
          : pendingAt,
      compactedThroughMessageId: compactedThroughMessageId is int?
          ? compactedThroughMessageId
          : this.compactedThroughMessageId,
      revision: revision ?? this.revision,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ConversationMessageUpdateTable
    extends _is.UpdateTable<ConversationMessageTable> {
  ConversationMessageUpdateTable(super.table);

  _is.ColumnValue<int, int> workspaceId(int value) => _is.ColumnValue(
    table.workspaceId,
    value,
  );

  _is.ColumnValue<int, int> conversationId(int value) => _is.ColumnValue(
    table.conversationId,
    value,
  );

  _is.ColumnValue<int, int> providerGrantId(int? value) => _is.ColumnValue(
    table.providerGrantId,
    value,
  );

  _is.ColumnValue<bool, bool> sharingConsentRequired(bool value) =>
      _is.ColumnValue(
        table.sharingConsentRequired,
        value,
      );

  _is.ColumnValue<String, String> stableId(String value) => _is.ColumnValue(
    table.stableId,
    value,
  );

  _is.ColumnValue<int, int> turnId(int? value) => _is.ColumnValue(
    table.turnId,
    value,
  );

  _is.ColumnValue<String, String> role(String value) => _is.ColumnValue(
    table.role,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> status(String value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<String, String> content(String value) => _is.ColumnValue(
    table.content,
    value,
  );

  _is.ColumnValue<String, String> metadataJson(String? value) =>
      _is.ColumnValue(
        table.metadataJson,
        value,
      );

  _is.ColumnValue<int, int> pendingOrder(int? value) => _is.ColumnValue(
    table.pendingOrder,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> pendingAt(DateTime? value) =>
      _is.ColumnValue(
        table.pendingAt,
        value,
      );

  _is.ColumnValue<int, int> compactedThroughMessageId(int? value) =>
      _is.ColumnValue(
        table.compactedThroughMessageId,
        value,
      );

  _is.ColumnValue<int, int> revision(int value) => _is.ColumnValue(
    table.revision,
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

class ConversationMessageTable extends _is.Table<int?> {
  ConversationMessageTable({super.tableRelation})
    : super(tableName: 'conversation_message') {
    updateTable = ConversationMessageUpdateTable(this);
    workspaceId = _is.ColumnInt(
      'workspaceId',
      this,
    );
    conversationId = _is.ColumnInt(
      'conversationId',
      this,
    );
    providerGrantId = _is.ColumnInt(
      'providerGrantId',
      this,
    );
    sharingConsentRequired = _is.ColumnBool(
      'sharingConsentRequired',
      this,
      hasDefault: true,
    );
    stableId = _is.ColumnString(
      'stableId',
      this,
    );
    turnId = _is.ColumnInt(
      'turnId',
      this,
    );
    role = _is.ColumnString(
      'role',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
    );
    status = _is.ColumnString(
      'status',
      this,
    );
    content = _is.ColumnString(
      'content',
      this,
    );
    metadataJson = _is.ColumnString(
      'metadataJson',
      this,
    );
    pendingOrder = _is.ColumnInt(
      'pendingOrder',
      this,
    );
    pendingAt = _is.ColumnDateTime(
      'pendingAt',
      this,
    );
    compactedThroughMessageId = _is.ColumnInt(
      'compactedThroughMessageId',
      this,
    );
    revision = _is.ColumnInt(
      'revision',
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

  late final ConversationMessageUpdateTable updateTable;

  late final _is.ColumnInt workspaceId;

  late final _is.ColumnInt conversationId;

  late final _is.ColumnInt providerGrantId;

  late final _is.ColumnBool sharingConsentRequired;

  late final _is.ColumnString stableId;

  late final _is.ColumnInt turnId;

  late final _is.ColumnString role;

  late final _is.ColumnString kind;

  late final _is.ColumnString status;

  late final _is.ColumnString content;

  late final _is.ColumnString metadataJson;

  late final _is.ColumnInt pendingOrder;

  late final _is.ColumnDateTime pendingAt;

  late final _is.ColumnInt compactedThroughMessageId;

  late final _is.ColumnInt revision;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    workspaceId,
    conversationId,
    providerGrantId,
    sharingConsentRequired,
    stableId,
    turnId,
    role,
    kind,
    status,
    content,
    metadataJson,
    pendingOrder,
    pendingAt,
    compactedThroughMessageId,
    revision,
    createdAt,
    updatedAt,
  ];
}

class ConversationMessageInclude extends _is.IncludeObject {
  ConversationMessageInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ConversationMessage.t;
}

class ConversationMessageIncludeList extends _is.IncludeList {
  ConversationMessageIncludeList._({
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ConversationMessage.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ConversationMessage.t;
}

class ConversationMessageRepository {
  const ConversationMessageRepository._();

  /// Returns a list of [ConversationMessage]s matching the given query parameters.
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
  Future<List<ConversationMessage>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ConversationMessage>(
      where: where?.call(ConversationMessage.t),
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ConversationMessage]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ConversationMessage.t`.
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
  _ida.Stream<List<ConversationMessage>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ConversationMessage>(
      where: where?.call(ConversationMessage.t),
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ConversationMessage] matching the given query parameters.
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
  Future<ConversationMessage?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    int? offset,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ConversationMessage>(
      where: where?.call(ConversationMessage.t),
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ConversationMessage] by its [id] or null if no such row exists.
  Future<ConversationMessage?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ConversationMessage>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ConversationMessage]s in the list and returns the inserted rows.
  ///
  /// The returned [ConversationMessage]s will have their `id` fields set.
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
  Future<List<ConversationMessage>> insert(
    _is.DatabaseSession session,
    List<ConversationMessage> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ConversationMessage>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ConversationMessage] and returns the inserted row.
  ///
  /// The returned [ConversationMessage] will have its `id` field set.
  Future<ConversationMessage> insertRow(
    _is.DatabaseSession session,
    ConversationMessage row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ConversationMessage>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ConversationMessage]s in the list and returns the resulting rows.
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
  /// The returned [ConversationMessage]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationMessage>> upsert(
    _is.DatabaseSession session,
    List<ConversationMessage> rows, {
    required _is.ColumnSelections<ConversationMessageTable> conflictColumns,
    _is.ColumnSelections<ConversationMessageTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationMessageTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ConversationMessage>(
      rows,
      conflictColumns: conflictColumns(ConversationMessage.t),
      updateColumns: updateColumns?.call(ConversationMessage.t),
      updateWhere: updateWhere?.call(ConversationMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ConversationMessage] and returns the resulting row.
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
  /// The returned [ConversationMessage] will have its `id` field set.
  Future<ConversationMessage?> upsertRow(
    _is.DatabaseSession session,
    ConversationMessage row, {
    required _is.ColumnSelections<ConversationMessageTable> conflictColumns,
    _is.ColumnSelections<ConversationMessageTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationMessageTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ConversationMessage>(
      row,
      conflictColumns: conflictColumns(ConversationMessage.t),
      updateColumns: updateColumns?.call(ConversationMessage.t),
      updateWhere: updateWhere?.call(ConversationMessage.t),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationMessage]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationMessage>> update(
    _is.DatabaseSession session,
    List<ConversationMessage> rows, {
    _is.ColumnSelections<ConversationMessageTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ConversationMessage>(
      rows,
      columns: columns?.call(ConversationMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ConversationMessage]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ConversationMessage> updateRow(
    _is.DatabaseSession session,
    ConversationMessage row, {
    _is.ColumnSelections<ConversationMessageTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ConversationMessage>(
      row,
      columns: columns?.call(ConversationMessage.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ConversationMessage] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ConversationMessage?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ConversationMessageUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ConversationMessage>(
      id,
      columnValues: columnValues(ConversationMessage.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationMessage]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationMessage>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ConversationMessageUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ConversationMessageTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ConversationMessage>(
      columnValues: columnValues(ConversationMessage.t.updateTable),
      where: where(ConversationMessage.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ConversationMessage]s in the list and returns the deleted rows.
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
  Future<List<ConversationMessage>> delete(
    _is.DatabaseSession session,
    List<ConversationMessage> rows, {
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ConversationMessage>(
      rows,
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ConversationMessage].
  Future<ConversationMessage> deleteRow(
    _is.DatabaseSession session,
    ConversationMessage row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ConversationMessage>(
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
  Future<List<ConversationMessage>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationMessageTable> where,
    _is.OrderByBuilder<ConversationMessageTable>? orderBy,
    _is.OrderByListBuilder<ConversationMessageTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ConversationMessage>(
      where: where(ConversationMessage.t),
      orderBy: orderBy?.call(ConversationMessage.t),
      orderByList: orderByList?.call(ConversationMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationMessageTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ConversationMessage>(
      where: where?.call(ConversationMessage.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ConversationMessage] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationMessageTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ConversationMessage>(
      where: where(ConversationMessage.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
