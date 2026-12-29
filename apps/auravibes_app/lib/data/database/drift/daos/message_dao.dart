import 'dart:convert';

import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/database/drift/tables/messages.dart';
import 'package:drift/drift.dart';

part 'message_dao.g.dart';

@DriftAccessor(tables: [Messages])
class MessageDao(super.attachedDatabase)
    extends DatabaseAccessor<AppDatabase>
    with _$MessageDaoMixin;

extension MessageDaoCoreOperations on MessageDao {
  // Core CRUD operations.
  Future<MessagesTable> insertMessage(MessagesCompanion message) =>
      into(messages).insertReturning(message);

  Future<MessagesTable?> getMessageById(String id) =>
      (select(messages)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();

  Future<MessagesTable?> patchMessage(
    String id,
    MessagesCompanion companion,
  ) async {
    final tables = await (update(
      messages,
    )..where((tbl) => tbl.id.equals(id))).writeReturning(companion);

    return tables.firstOrNull;
  }

  Future<bool> deleteMessage(String id) async {
    final count = await (delete(
      messages,
    )..where((tbl) => tbl.id.equals(id))).go();

    return count > 0;
  }

  Future<bool> setBookmarked(String id, {required bool isBookmarked}) async {
    final count = await (update(messages)..where((tbl) => tbl.id.equals(id)))
        .write(MessagesCompanion(isBookmarked: .new(isBookmarked)));

    return count > 0;
  }
}

extension MessageDaoConversationOperations on MessageDao {
  // Business-specific queries.
  Future<List<MessagesTable>> getMessagesByConversation(
    String conversationId, {
    MessageTableStatus? status,
  }) {
    final query = _messagesByConversationQuery(conversationId);
    if (status != null) {
      query.where((table) => table.status.equals(status.name));
    }

    return query.get();
  }

  Future<List<MessagesTable>> getLatestAssistantMessagesByConversations(
    List<String> conversationIds,
  ) async {
    if (conversationIds.isEmpty) return const [];

    final rows = await _latestAssistantMessagesQuery(conversationIds).get();

    return rows.map(_messageFromRow).toList();
  }

  Stream<MessagesTable?> watchLatestAssistantMessageByConversation(
    String conversationId,
  ) => _latestAssistantMessageQuery(conversationId).watchSingleOrNull();

  Stream<List<MessagesTable>> watchMessagesByConversation(
    String conversationId,
  ) => _messagesByConversationQuery(conversationId).watch();

  Future<List<MessagesTable>> getMessagesByConversationPaginated(
    String conversationId,
    int limit,
    int offset,
  ) =>
      (select(messages)
            ..where((tbl) => tbl.conversationId.equals(conversationId))
            ..orderBy([(tbl) => OrderingTerm(expression: tbl.createdAt)])
            ..limit(limit, offset: offset))
          .get();

  Future<List<MessagesTable>> getMessagesByType(
    String conversationId,
    MessagesTableType messageType,
  ) => _messagesByTypeQuery(conversationId, messageType).get();

  Future<List<MessagesTable>> getUserMessages(String conversationId) =>
      _messagesByUserQuery(conversationId, isUser: true).get();

  Future<List<QueryRow>> searchMessages({
    required String query,
    required Set<String> workspaceIds,
    required int limit,
    required int offset,
  }) {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty || workspaceIds.isEmpty) {
      return Future.syncValue([]);
    }

    return _searchMessageRows(normalizedQuery, workspaceIds, limit, offset);
  }

  Future<List<QueryRow>> _searchMessageRows(
    String query,
    Set<String> workspaceIds,
    int limit,
    int offset,
  ) => customSelect(
    _searchMessagesSql(workspaceIds.length),
    variables: _searchMessageVariables(query, workspaceIds, limit, offset),
    readsFrom: {
      messages,
      attachedDatabase.conversations,
      attachedDatabase.workspaces,
    },
  ).get();

  List<Variable> _searchMessageVariables(
    String query,
    Set<String> workspaceIds,
    int limit,
    int offset,
  ) {
    final ids = workspaceIds.toList()..sort();

    return [
      for (final id in ids) Variable<String>(id),
      Variable<String>(MessagesTableType.text.value),
      Variable<String>(query),
      Variable<int>(limit),
      Variable<int>(offset),
    ];
  }
}

extension MessageDaoStatusOperations on MessageDao {
  Future<List<MessagesTable>> getSystemMessages(String conversationId) =>
      _messagesByUserQuery(conversationId, isUser: false).get();

  Future<int> getMessageCountByConversation(String conversationId) =>
      (selectOnly(messages)
            ..addColumns([messages.id.count()])
            ..where(messages.conversationId.equals(conversationId)))
          .map((row) => row.read(messages.id.count()) ?? 0)
          .getSingle();

  Future<bool> messageExists(String id) async =>
      await getMessageById(id) != null;

  Future<List<MessagesTable>> getMessagesByStatus(
    String conversationId,
    String status,
  ) => _messagesByStatusQuery(conversationId, status).get();

  Future<MessagesTable?> getLatestCompactionSummary(
    String conversationId,
  ) async {
    final rows = await _compactionSummaryCandidates(conversationId).get();

    return _findCompactionSummary(rows);
  }
}

extension MessageDaoRawQueryOperations on MessageDao {
  String _searchMessagesSql(int workspaceCount) =>
      '''
    SELECT
      m.id AS message_id,
      m.created_at AS created_at,
      m.conversation_id AS conversation_id,
      m.content AS content,
      m.is_user AS is_user,
      c.title AS conversation_title,
      c.workspace_id AS workspace_id,
      w.name AS workspace_name
    FROM messages AS m
    INNER JOIN conversations AS c ON c.id = m.conversation_id
    INNER JOIN workspaces AS w ON w.id = c.workspace_id
    WHERE c.workspace_id IN (${List.filled(workspaceCount, '?').join(', ')})
      AND m.message_type = ?
      AND instr(lower(m.content), lower(?)) > 0
    ORDER BY m.created_at DESC, c.workspace_id DESC, m.id DESC
    LIMIT ? OFFSET ?
    ''';

  Selectable<QueryRow> _latestAssistantMessagesQuery(
    List<String> conversationIds,
  ) {
    return customSelect(
      _latestAssistantMessagesSql(conversationIds.length),
      variables: _latestAssistantMessagesVariables(conversationIds),
      readsFrom: {messages},
    );
  }

  String _latestAssistantMessagesSql(int conversationCount) =>
      '''
    WITH requested(chat_id) AS (
      VALUES ${List.filled(conversationCount, '(?)').join(', ')}
    )
    SELECT * FROM messages
    WHERE id IN (
      SELECT COALESCE(
        (SELECT id FROM (
          SELECT id, created_at, is_user FROM messages
          WHERE conversation_id = requested.chat_id
          ORDER BY created_at DESC, id DESC
          LIMIT 16
        ) WHERE is_user = 0 ORDER BY created_at DESC, id DESC LIMIT 1),
        -- Unary + avoids a long backward scan when recent rows are all user messages.
        (SELECT id FROM messages
         WHERE conversation_id = requested.chat_id AND is_user = 0
         ORDER BY +created_at DESC, id DESC LIMIT 1)
      )
      FROM requested
    )
    ORDER BY conversation_id
    ''';

  List<Variable> _latestAssistantMessagesVariables(
    List<String> conversationIds,
  ) => [for (final conversationId in conversationIds) Variable(conversationId)];
}

extension MessageDaoMappingOperations on MessageDao {
  MessagesTable _messageFromRow(QueryRow row) =>
      MessagesTable.fromJson(_messageJson(row));

  Map<String, dynamic> _messageJson(QueryRow row) => {
    ..._messageIdentityJson(row),
    ..._messageContentJson(row),
    ..._messageStateJson(row),
    ..._messageMetadataJson(row),
  };

  Map<String, dynamic> _messageIdentityJson(QueryRow row) => {
    'id': _readRequired<String>(row, 'id'),
    'createdAt': _readRequired<DateTime>(row, 'created_at'),
    'updatedAt': _readRequired<DateTime>(row, 'updated_at'),
  };

  Map<String, dynamic> _messageContentJson(QueryRow row) => {
    'conversationId': _readRequired<String>(row, 'conversation_id'),
    'content': _readRequired<String>(row, 'content'),
  };

  Map<String, dynamic> _messageStateJson(QueryRow row) => {
    'messageType': _messageTypeFromStorage(
      _readRequired<String>(row, 'message_type'),
    ).name,
    'isUser': _readRequired<bool>(row, 'is_user'),
    'isBookmarked': _readRequired<bool>(row, 'is_bookmarked'),
    'status': MessageTableStatus.fromString(
      _readRequired<String>(row, 'status'),
    ).name,
  };

  Map<String, dynamic> _messageMetadataJson(QueryRow row) => {
    'metadata': _readNullable<String>(row, 'metadata'),
  };

  T _readRequired<T extends Object>(QueryRow row, String column) =>
      row.read<T>(column);

  T? _readNullable<T extends Object>(QueryRow row, String column) =>
      row.readNullable<T>(column);
}

extension MessageDaoQueryOperations on MessageDao {
  SimpleSelectStatement<$MessagesTable, MessagesTable>
  _latestAssistantMessageQuery(String conversationId) {
    final query = select(messages)
      ..where((tbl) => _assistantMessageFilter(tbl, conversationId));

    return query
      ..orderBy(_latestAssistantOrdering())
      ..limit(1);
  }

  SimpleSelectStatement<$MessagesTable, MessagesTable> _messagesByTypeQuery(
    String conversationId,
    MessagesTableType messageType,
  ) {
    final query = select(messages)
      ..where((tbl) => _messageTypeFilter(tbl, conversationId, messageType));

    return query..orderBy(_descendingCreatedAtOrdering());
  }

  SimpleSelectStatement<$MessagesTable, MessagesTable> _messagesByStatusQuery(
    String conversationId,
    String status,
  ) {
    final query = select(messages)
      ..where((tbl) => _messageStatusFilter(tbl, conversationId, status));

    return query..orderBy(_descendingCreatedAtOrdering());
  }

  SimpleSelectStatement<$MessagesTable, MessagesTable>
  _compactionSummaryCandidates(String conversationId) {
    final query = select(messages)
      ..where((tbl) => _compactionSummaryFilter(tbl, conversationId));

    return query..orderBy(_descendingCreatedAtOrdering());
  }

  SimpleSelectStatement<$MessagesTable, MessagesTable> _messagesByUserQuery(
    String conversationId, {
    required bool isUser,
  }) => select(messages)
    ..where(
      (tbl) =>
          tbl.conversationId.equals(conversationId) & tbl.isUser.equals(isUser),
    )
    ..orderBy(_descendingCreatedAtOrdering());
}

extension MessageDaoFilterOperations on MessageDao {
  Expression<bool> _assistantMessageFilter(
    $MessagesTable tbl,
    String conversationId,
  ) => tbl.conversationId.equals(conversationId) & tbl.isUser.equals(false);

  Expression<bool> _messageTypeFilter(
    $MessagesTable tbl,
    String conversationId,
    MessagesTableType messageType,
  ) =>
      tbl.conversationId.equals(conversationId) &
      tbl.messageType.equals(messageType.value);

  Expression<bool> _messageStatusFilter(
    $MessagesTable tbl,
    String conversationId,
    String status,
  ) => tbl.conversationId.equals(conversationId) & tbl.status.equals(status);

  Expression<bool> _compactionSummaryFilter(
    $MessagesTable tbl,
    String conversationId,
  ) =>
      _compactionSummaryMessageFilter(tbl, conversationId) &
      tbl.metadata.isNotNull();

  Expression<bool> _compactionSummaryMessageFilter(
    $MessagesTable tbl,
    String conversationId,
  ) =>
      tbl.conversationId.equals(conversationId) &
      tbl.messageType.equals(MessagesTableType.system.value) &
      tbl.status.equals(MessageTableStatus.sent.value);
}

extension MessageDaoOrderingOperations on MessageDao {
  List<OrderingTerm Function($MessagesTable)> _latestAssistantOrdering() => [
    (tbl) => OrderingTerm(expression: tbl.createdAt, mode: .desc),
    (tbl) => OrderingTerm(expression: tbl.id, mode: .desc),
  ];

  List<OrderingTerm Function($MessagesTable)> _descendingCreatedAtOrdering() =>
      [
        (tbl) => OrderingTerm(expression: tbl.createdAt, mode: .desc),
        // A reverse index scan otherwise reverses messages in the same second.
        (tbl) => OrderingTerm(expression: tbl.rowId),
      ];

  MessagesTable? _findCompactionSummary(Iterable<MessagesTable> rows) {
    for (final row in rows) {
      if (_isCompactionSummary(row)) return row;
    }

    return null;
  }

  bool _isCompactionSummary(MessagesTable row) {
    final metadata = row.metadata;
    if (metadata == null) return false;
    try {
      return (jsonDecode(metadata)
              as Map<String, dynamic>)['isCompactionSummary'] ==
          true;
    } on Exception {
      return false;
    }
  }

  MessagesTableType _messageTypeFromStorage(String value) {
    return MessagesTableType.values.asNameMap()[value] ??
        MessagesTableType.text;
  }

  SimpleSelectStatement<$MessagesTable, MessagesTable>
  _messagesByConversationQuery(String conversationId) {
    return (select(messages)
      ..where((tbl) => tbl.conversationId.equals(conversationId))
      ..orderBy([(tbl) => OrderingTerm(expression: tbl.createdAt)]));
  }
}
