import 'dart:convert';

import 'package:auravibes_server/src/features/workspaces/repositories/cloud_workspace_repository.dart'
    as workspace_repo;
import 'package:auravibes_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('ConversationQueueCommand', (sessionBuilder, endpoints) {
    test('startTurn records a stable event for its user message', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);
      final request = StartTurnRequest(
        workspaceId: workspace.id!,
        requestId: 'start-turn-1',
        conversationId: conversation.stableId,
        expectedConversationRevision: conversation.revision,
        clientMessageId: 'message-direct',
        content: 'Direct message',
        attachmentIds: const [],
      );

      final result = await endpoints.conversation.startTurn(session, request);

      expect(result.userMessageId, 'message-direct');
      final storedConversation = (await Conversation.db.findById(
        database,
        conversation.id!,
      ))!;
      final workspaceAfterFirstStart = (await CloudWorkspace.db.findById(
        database,
        workspace.id!,
      ))!;
      final workspaceEventsAfterFirstStart = await WorkspaceEvent.db.find(
        database,
        where: (table) => table.workspaceId.equals(workspace.id),
      );
      final auditRecordsAfterFirstStart = await WorkspaceAuditRecord.db.find(
        database,
        where: (table) => table.workspaceId.equals(workspace.id),
      );
      expect(storedConversation.eventSequence, 1);
      expect(storedConversation.projectionRevision, 2);
      final events = await ConversationEvent.db.find(
        database,
        where: (table) => table.conversationId.equals(conversation.id),
        orderBy: (table) => table.sequence,
      );
      expect(events, hasLength(1));
      expect(events.single.sequence, 1);
      expect(events.single.eventId, 'user-message:message-direct');
      expect(events.single.kind, ConversationEventType.messageQueued);
      final eventPayload = jsonDecode(events.single.payloadJson) as Map;
      expect(eventPayload['messageId'], 'message-direct');

      await endpoints.conversation.startTurn(session, request);
      final reconnect = await endpoints.conversation.startTurn(
        session,
        StartTurnRequest(
          workspaceId: request.workspaceId,
          requestId: 'start-turn-reconnect',
          conversationId: request.conversationId,
          expectedConversationRevision: request.expectedConversationRevision,
          clientMessageId: request.clientMessageId,
          content: request.content,
          attachmentIds: request.attachmentIds,
        ),
      );
      expect(reconnect.turnId, result.turnId);
      await endpoints.conversation.startTurn(
        session,
        StartTurnRequest(
          workspaceId: request.workspaceId,
          requestId: 'start-turn-reconnect',
          conversationId: request.conversationId,
          expectedConversationRevision: request.expectedConversationRevision,
          clientMessageId: request.clientMessageId,
          content: request.content,
          attachmentIds: request.attachmentIds,
        ),
      );
      await expectLater(
        endpoints.conversation.startTurn(
          session,
          StartTurnRequest(
            workspaceId: request.workspaceId,
            requestId: 'start-turn-conflicting-replay',
            conversationId: request.conversationId,
            expectedConversationRevision: request.expectedConversationRevision,
            clientMessageId: request.clientMessageId,
            content: 'Different payload',
            attachmentIds: request.attachmentIds,
          ),
        ),
        throwsA(
          isA<ConversationException>().having(
            (error) => error.code,
            'code',
            ConversationErrorCode.idempotencyConflict,
          ),
        ),
      );
      expect(
        (await CloudWorkspace.db.findById(database, workspace.id!))!.sequence,
        workspaceAfterFirstStart.sequence,
      );
      expect(
        await WorkspaceEvent.db.find(
          database,
          where: (table) => table.workspaceId.equals(workspace.id),
        ),
        hasLength(workspaceEventsAfterFirstStart.length),
      );
      expect(
        await WorkspaceAuditRecord.db.find(
          database,
          where: (table) => table.workspaceId.equals(workspace.id),
        ),
        hasLength(auditRecordsAfterFirstStart.length),
      );
      expect(
        await ConversationEvent.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        hasLength(1),
      );
      expect(
        await ConversationTurn.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        hasLength(1),
      );
      expect(
        await ConversationMessage.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        hasLength(2),
      );
    });

    test('startTurn cannot jump ahead of an older queued message', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);

      await endpoints.conversation.queueConversationMessage(
        session,
        QueueConversationMessageRequest(
          workspaceId: workspace.id!,
          requestId: 'queue-older-message',
          conversationId: conversation.stableId,
          expectedProjectionRevision: conversation.projectionRevision,
          clientMessageId: 'message-older',
          content: 'Older pending message',
          attachmentIds: const [],
        ),
      );

      await expectLater(
        endpoints.conversation.startTurn(
          session,
          StartTurnRequest(
            workspaceId: workspace.id!,
            requestId: 'start-turn-newer-message',
            conversationId: conversation.stableId,
            expectedConversationRevision: conversation.revision,
            clientMessageId: 'message-newer',
            content: 'Newer direct message',
            attachmentIds: const [],
          ),
        ),
        throwsA(
          isA<ConversationException>().having(
            (error) => error.code,
            'code',
            ConversationErrorCode.turnConflict,
          ),
        ),
      );

      final messages = await ConversationMessage.db.find(
        database,
        where: (table) => table.conversationId.equals(conversation.id),
      );
      expect(messages, hasLength(1));
      expect(messages.single.stableId, 'message-older');
      expect(messages.single.pendingOrder, 1);
      expect(
        await ConversationTurn.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        isEmpty,
      );
      expect(
        await ConversationEvent.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        hasLength(1),
      );
    });

    test(
      'persists a pending message and appends a queued event',
      () async {
        final userId = const Uuid().v4().toString();
        final session = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            userId,
            const {},
          ),
        );
        final database = session.build();
        await _insertUser(database, userId);
        final workspace = await _workspace(database, userId);
        final conversation = await _conversation(database, workspace.id!);

        final snapshot = await endpoints.conversation.queueConversationMessage(
          session,
          QueueConversationMessageRequest(
            workspaceId: workspace.id!,
            requestId: 'queue-1',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 1,
            clientMessageId: 'message-1',
            content: '  follow-up  ',
            attachmentIds: const [],
          ),
        );

        expect(snapshot.conversation.projectionRevision, 2);
        expect(snapshot.sequence, 1);
        expect(snapshot.pendingMessages, hasLength(1));
        expect(snapshot.pendingMessages.single.id, 'message-1');
        expect(snapshot.pendingMessages.single.content, 'follow-up');

        final messages = await ConversationMessage.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        );
        expect(messages.single.pendingOrder, 1);
        final event = await ConversationEvent.db.findFirstRow(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        );
        expect(event!.kind, ConversationEventType.messageQueued);
        final eventPayload = jsonDecode(event.payloadJson) as Map;
        expect(eventPayload['messageId'], 'message-1');
        expect(eventPayload['contentDigest'], isA<String>());
        expect(eventPayload['attachmentIds'], isEmpty);
        final replay = await endpoints.conversation.queueConversationMessage(
          session,
          QueueConversationMessageRequest(
            workspaceId: workspace.id!,
            requestId: 'queue-1-reconnect',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 1,
            clientMessageId: 'message-1',
            content: 'follow-up',
            attachmentIds: const [],
          ),
        );
        final allEvents = await ConversationEvent.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        );
        final allMessages = await ConversationMessage.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        );
        expect(replay.pendingMessages, hasLength(1));
        expect(allEvents, hasLength(1));
        expect(allMessages, hasLength(1));
      },
    );

    test('queued message idempotency includes its language code', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);

      await endpoints.conversation.queueConversationMessage(
        session,
        QueueConversationMessageRequest(
          workspaceId: workspace.id!,
          requestId: 'queue-spanish-idempotency',
          conversationId: conversation.stableId,
          expectedProjectionRevision: 1,
          clientMessageId: 'message-idempotency',
          content: 'Same message',
          attachmentIds: const [],
          languageCode: 'es',
        ),
      );

      await expectLater(
        endpoints.conversation.queueConversationMessage(
          session,
          QueueConversationMessageRequest(
            workspaceId: workspace.id!,
            requestId: 'queue-english-idempotency-replay',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 1,
            clientMessageId: 'message-idempotency',
            content: 'Same message',
            attachmentIds: const [],
            languageCode: 'en',
          ),
        ),
        throwsA(
          isA<ConversationException>().having(
            (error) => error.code,
            'code',
            ConversationErrorCode.idempotencyConflict,
          ),
        ),
      );
    });

    test('reorders a pending queue across write batches', () async {
      const count = 500;
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);
      final now = DateTime.now().toUtc();
      await ConversationMessage.db.insert(
        database,
        List.generate(
          count,
          (i) => ConversationMessage(
            workspaceId: workspace.id!,
            conversationId: conversation.id!,
            stableId: 'msg-$i',
            role: 'user',
            kind: 'text',
            status: 'queued',
            content: 'text $i',
            revision: 1,
            createdAt: now,
            updatedAt: now,
            pendingOrder: i + 1,
            pendingAt: now,
          ),
        ),
      );
      final result = await endpoints.conversation
          .reorderPendingConversationMessage(
            session,
            ReorderPendingConversationMessageRequest(
              workspaceId: workspace.id!,
              requestId: 'move',
              conversationId: conversation.stableId,
              expectedProjectionRevision: 1,
              messageId: 'msg-${count - 1}',
              beforeMessageId: 'msg-0',
            ),
          );
      expect(result.pendingMessages.map((row) => row.id), [
        'msg-${count - 1}',
        for (var i = 0; i < count - 1; i++) 'msg-$i',
      ]);
    });

    test('reorders and removes only unclaimed pending messages', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);

      await endpoints.conversation.queueConversationMessage(
        session,
        QueueConversationMessageRequest(
          workspaceId: workspace.id!,
          requestId: 'queue-first',
          conversationId: conversation.stableId,
          expectedProjectionRevision: 1,
          clientMessageId: 'first',
          content: 'first',
          attachmentIds: const [],
        ),
      );
      await endpoints.conversation.queueConversationMessage(
        session,
        QueueConversationMessageRequest(
          workspaceId: workspace.id!,
          requestId: 'queue-second',
          conversationId: conversation.stableId,
          expectedProjectionRevision: 2,
          clientMessageId: 'second',
          content: 'second',
          attachmentIds: const [],
        ),
      );

      final reordered = await endpoints.conversation
          .reorderPendingConversationMessage(
            session,
            ReorderPendingConversationMessageRequest(
              workspaceId: workspace.id!,
              requestId: 'reorder-first',
              conversationId: conversation.stableId,
              expectedProjectionRevision: 3,
              messageId: 'second',
              beforeMessageId: 'first',
            ),
          );
      expect(reordered.pendingMessages.map((message) => message.id), [
        'second',
        'first',
      ]);

      final removed = await endpoints.conversation
          .removePendingConversationMessage(
            session,
            RemovePendingConversationMessageRequest(
              workspaceId: workspace.id!,
              requestId: 'remove-first',
              conversationId: conversation.stableId,
              expectedProjectionRevision: 4,
              messageId: 'first',
            ),
          );
      expect(removed.pendingMessages.map((message) => message.id), ['second']);

      final events = await ConversationEvent.db.find(
        database,
        where: (table) => table.conversationId.equals(conversation.id),
        orderBy: (table) => table.sequence,
      );
      expect(
        events.map((event) => event.kind),
        [
          ConversationEventType.messageQueued,
          ConversationEventType.messageQueued,
          ConversationEventType.messageReordered,
          ConversationEventType.messageRemoved,
        ],
      );
    });

    test('records settings changes for the next execution batch', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);

      final snapshot = await endpoints.conversation.updateConversationSettings(
        session,
        UpdateConversationSettingsRequest(
          workspaceId: workspace.id!,
          requestId: 'settings-1',
          conversationId: conversation.stableId,
          expectedProjectionRevision: 1,
          modelId: null,
          agentId: null,
        ),
      );

      expect(snapshot.conversation.projectionRevision, 2);
      final event = await ConversationEvent.db.findFirstRow(
        database,
        where: (table) => table.conversationId.equals(conversation.id),
      );
      expect(event!.kind, ConversationEventType.settingsChanged);
      expect(jsonDecode(event.payloadJson), {'modelId': null, 'agentId': null});
    });

    test('rejects a stale projection revision before queueing', () async {
      final userId = const Uuid().v4().toString();
      final session = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userId,
          const {},
        ),
      );
      final database = session.build();
      await _insertUser(database, userId);
      final workspace = await _workspace(database, userId);
      final conversation = await _conversation(database, workspace.id!);

      await expectLater(
        endpoints.conversation.queueConversationMessage(
          session,
          QueueConversationMessageRequest(
            workspaceId: workspace.id!,
            requestId: 'queue-stale',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 0,
            clientMessageId: 'message-stale',
            content: 'follow-up',
            attachmentIds: const [],
          ),
        ),
        throwsA(isA<ConversationException>()),
      );
      expect(
        await ConversationMessage.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        isEmpty,
      );
      expect(
        await ConversationEvent.db.find(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        ),
        isEmpty,
      );
    });
  });
}

Future<void> _insertUser(Session session, String userId) async {
  final authUserId = UuidValue.fromString(userId);
  await AuthUser.db.insertRow(
    session,
    AuthUser(id: authUserId, scopeNames: const {}),
  );
  await EmailAccount.db.insertRow(
    session,
    EmailAccount(
      authUserId: authUserId,
      email: '$userId@example.com',
      passwordHash: 'unused',
    ),
  );
}

Future<CloudWorkspace> _workspace(Session session, String userId) =>
    workspace_repo.CloudWorkspaceRepository().createWorkspace(
      session,
      name: 'Workspace',
      ownerUserId: userId,
      now: DateTime.now().toUtc(),
    );

Future<Conversation> _conversation(Session session, int workspaceId) async {
  final now = DateTime.now().toUtc();
  return Conversation.db.insertRow(
    session,
    Conversation(
      workspaceId: workspaceId,
      stableId: 'conversation-1',
      title: 'Conversation',
      isPinned: false,
      revision: 1,
      projectionRevision: 1,
      eventSequence: 0,
      executionState: 'idle',
      createdAt: now,
      updatedAt: now,
    ),
  );
}
