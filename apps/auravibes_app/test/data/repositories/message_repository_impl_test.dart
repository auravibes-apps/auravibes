import 'dart:convert';

import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/attachment_file_store.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/tool_call_approval_batch_item.dart';
import 'package:auravibes_app/domain/enums/message_type.dart';
import 'package:auravibes_app/domain/enums/tool_call_result_status.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    show defaultToolOutputBytes, projectToolOutput;
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../database/drift/database_test_utils.dart';

void main() {
  group('MessageRepository with real database', () {
    final database = AppDatabase(
      connection: DatabaseConnection(NativeDatabase.memory()),
    );
    var repository = MessageRepository(database);
    var isFirstTest = true;

    setUp(() async {
      if (isFirstTest) {
        isFirstTest = false;
      } else {
        await clearAppDatabase(database);
      }
      repository = MessageRepository(database);

      final workspace = await database.workspaceDao.insertWorkspace(
        .insert(name: 'Test Workspace', type: .local),
      );
      for (final conversationId in ['conv-1', 'conv-a', 'conv-b']) {
        final _ = await database.conversationDao.insertConversation(
          .insert(
            id: Value(conversationId),
            workspaceId: workspace.id,
            title: 'Test Conversation',
          ),
        );
      }
    });

    tearDownAll(database.close);

    test('getMessagesByConversation returns empty when no messages', () async {
      final messages = await repository.getMessagesByConversation('conv-1');
      expect(messages, isEmpty);
    });

    test('createMessage and retrieve it', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'hello world',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      expect(created.conversationId, 'conv-1');
      expect(created.content, 'hello world');
      expect(created.messageType, MessageType.text);
      expect(created.isUser, isTrue);

      final messages = await repository.getMessagesByConversation('conv-1');
      expect(messages, hasLength(1));
      expect(messages.firstOrNull?.id, created.id);
    });

    test('reopens nested tool-output clipping metadata', () async {
      final source = 'x' * (defaultToolOutputBytes + 1);
      final projection = projectToolOutput(source);
      final metadata = MessageMetadataEntity(
        toolCalls: [
          MessageToolCallEntity(
            id: 'tool-1',
            name: 'read_file',
            argumentsRaw: '{}',
            responseRaw: projection.persistedText,
            responseContextRaw: projection.text,
            outputTruncated: projection.truncated,
            originalResponseBytes: projection.originalBytes,
            resultStatus: .success,
          ),
        ],
      );
      final created = await repository.createMessage(
        .new(
          conversationId: 'conv-1',
          content: 'Tool result',
          messageType: .text,
          isUser: false,
          status: .sent,
          metadata: jsonEncode(metadata.toJson()),
        ),
      );

      final reopened = await repository.getMessageById(created.id);
      final toolCall = reopened?.metadata?.toolCalls.single;
      expect(toolCall?.responseRaw, source);
      expect(toolCall?.responseContextRaw, projection.text);
      expect(toolCall?.outputTruncated, isTrue);
      expect(toolCall?.originalResponseBytes, source.length);
    });

    test(
      'watchMessagesByConversation streams messages with attachments',
      () async {
        final fileStore = _FakeAttachmentFileStore();
        repository = MessageRepository(
          database,
          attachmentFileStore: fileStore,
        );
        final stream = repository.watchMessagesByConversation('conv-1');

        final created = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: 'see attachment',
            messageType: .text,
            isUser: true,
            status: .sent,
            attachments: [
              MessageAttachmentToCreate(
                localPath: '/tmp/image.png',
                fileName: 'image.png',
                displayName: 'image.png',
                mimeType: 'image/png',
                modality: .image,
                sizeBytes: 10,
              ),
            ],
          ),
        );

        final messages = await stream.firstWhere(
          (messages) => messages.isNotEmpty,
        );

        expect(messages, hasLength(1));
        expect(messages.single.id, created.id);
        expect(messages.single.attachments, hasLength(1));
        expect(messages.single.attachments.single.fileName, 'image.png');
      },
    );

    test('getMessageById returns null for non-existent', () async {
      final message = await repository.getMessageById('nonexistent');
      expect(message, isNull);
    });

    test('getMessageById returns created message', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'test',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final found = await repository.getMessageById(created.id);
      expect(found, isNotNull);
      expect((found ?? fail('Expected found to be non-null')).content, 'test');
    });

    test('messageExists returns false for non-existent', () async {
      expect(await repository.messageExists('nonexistent'), isFalse);
    });

    test('messageExists returns true for existing', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'test',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      expect(await repository.messageExists(created.id), isTrue);
    });

    test('deleteMessage returns false for non-existent', () async {
      expect(await repository.deleteMessage('nonexistent'), isFalse);
    });

    test('deleteMessage returns true and removes message', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'to delete',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      expect(await repository.deleteMessage(created.id), isTrue);
      expect(await repository.getMessageById(created.id), isNull);
    });

    test('deleting an inline error checks conversation ownership', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'Provider unavailable',
          messageType: .system,
          isUser: false,
          status: .error,
        ),
      );

      await expectLater(
        repository.deleteMessage(created.id, conversationId: 'conv-a'),
        throwsA(isA<MessageValidationException>()),
      );
      expect(await repository.messageExists(created.id), isTrue);
      expect(await repository.deleteMessage(created.id), isTrue);
      expect(await repository.messageExists(created.id), isFalse);
    });

    test('createMessage persists draft attachment path', () async {
      final fileStore = _FakeAttachmentFileStore(
        persistedPaths: {'/tmp/draft.png': '/support/draft.png'},
      );
      repository = MessageRepository(database, attachmentFileStore: fileStore);

      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'see attachment',
          messageType: .text,
          isUser: true,
          status: .sent,
          attachments: [
            MessageAttachmentToCreate(
              localPath: '/tmp/draft.png',
              fileName: 'draft.png',
              displayName: 'draft.png',
              mimeType: 'image/png',
              modality: .image,
              sizeBytes: 10,
            ),
          ],
        ),
      );

      expect(fileStore.persisted, ['/tmp/draft.png']);
      expect(created.attachments.single.localPath, '/support/draft.png');
      expect(fileStore.deleted, ['/tmp/draft.png']);
    });

    test(
      'patchMessageWithAttachments preserves tool-call association',
      () async {
        final fileStore = _FakeAttachmentFileStore(
          persistedPaths: {'/tmp/browser-viewport.png': '/support/browser.png'},
        );
        repository = MessageRepository(
          database,
          attachmentFileStore: fileStore,
        );
        const runningMetadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'browser-call',
              name: 'browser_capture_screenshot',
              argumentsRaw: '{}',
              resultStatus: .running,
            ),
          ],
        );
        final message = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: 'Captured page',
            messageType: .text,
            isUser: false,
            status: .sending,
            metadata: jsonEncode(runningMetadata.toJson()),
          ),
        );
        const completedMetadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'browser-call',
              name: 'browser_capture_screenshot',
              argumentsRaw: '{}',
              responseRaw: '{"snapshot":"Page content"}',
              resultStatus: .success,
            ),
          ],
        );

        final patched = await repository.patchMessageWithAttachments((
          id: message.id,
          patch: const MessagePatch(metadata: completedMetadata, status: .sent),
          conversationId: 'conv-1',
          attachments: const [
            MessageAttachmentToCreate(
              localPath: '/tmp/browser-viewport.png',
              fileName: 'browser-viewport.png',
              displayName: 'browser-viewport.png',
              mimeType: 'image/png',
              modality: .image,
              sizeBytes: 4,
              toolCallId: 'browser-call',
            ),
          ],
        ));

        expect(patched.attachments.single.toolCallId, 'browser-call');
        expect(patched.attachments.single.localPath, '/support/browser.png');
        expect(patched.metadata?.toolCalls.single.isResolved, isTrue);
        expect(fileStore.persisted, ['/tmp/browser-viewport.png']);
        expect(fileStore.deleted, ['/tmp/browser-viewport.png']);
      },
    );

    test('deleteMessage deletes persisted attachment files', () async {
      final fileStore = _FakeAttachmentFileStore(
        persistedPaths: {'/tmp/draft.png': '/support/image.png'},
      );
      repository = MessageRepository(database, attachmentFileStore: fileStore);
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'see attachment',
          messageType: .text,
          isUser: true,
          status: .sent,
          attachments: [
            MessageAttachmentToCreate(
              localPath: '/tmp/draft.png',
              fileName: 'image.png',
              displayName: 'image.png',
              mimeType: 'image/png',
              modality: .image,
              sizeBytes: 10,
            ),
          ],
        ),
      );

      expect(await repository.deleteMessage(created.id), isTrue);

      expect(fileStore.deleted, ['/tmp/draft.png', '/support/image.png']);
    });

    test('getMessageCountByConversation returns correct count', () async {
      expect(await repository.getMessageCountByConversation('conv-1'), 0);

      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'msg1',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'msg2',
          messageType: .text,
          isUser: false,
          status: .sending,
        ),
      );

      expect(await repository.getMessageCountByConversation('conv-1'), 2);
    });

    test('patchMessage updates content', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'original',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final patched = await repository.patchMessage(
        created.id,
        const MessagePatch(content: 'updated'),
      );
      expect(patched.content, 'updated');
    });

    test(
      'concurrent tool metadata patches preserve both final statuses',
      () async {
        const initialMetadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-a',
              name: 'tool_a',
              argumentsRaw: '{}',
              userFacingDescription: 'Inspect the first result.',
            ),
            MessageToolCallEntity(
              id: 'tool-b',
              name: 'tool_b',
              argumentsRaw: '{}',
            ),
          ],
        );
        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: jsonEncode(initialMetadata.toJson()),
          ),
        );

        final _ = await Future.wait([
          repository.patchMessage(
            created.id,
            const MessagePatch(
              metadata: .new(
                toolCalls: [
                  MessageToolCallEntity(
                    id: 'tool-a',
                    name: 'tool_a',
                    argumentsRaw: '{}',
                    resultStatus: .success,
                  ),
                ],
              ),
            ),
          ),
          repository.patchMessage(
            created.id,
            const MessagePatch(
              metadata: .new(
                toolCalls: [
                  MessageToolCallEntity(
                    id: 'tool-b',
                    name: 'tool_b',
                    argumentsRaw: '{}',
                    resultStatus: .executionError,
                  ),
                ],
              ),
            ),
          ),
        ]);

        final patched = await repository.getMessageById(created.id);
        final toolCalls = patched?.metadata?.toolCalls ?? const [];
        expect(
          toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-a')
              .resultStatus,
          ToolCallResultStatus.success,
        );
        expect(
          toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-a')
              .userFacingDescription,
          'Inspect the first result.',
        );
        expect(
          toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-b')
              .resultStatus,
          ToolCallResultStatus.executionError,
        );

        final _ = await repository.patchMessage(
          created.id,
          const MessagePatch(metadata: initialMetadata),
        );

        final afterStalePatch = await repository.getMessageById(created.id);
        expect(
          afterStalePatch?.metadata?.toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-a')
              .resultStatus,
          ToolCallResultStatus.success,
        );
        expect(
          afterStalePatch?.metadata?.toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-a')
              .userFacingDescription,
          'Inspect the first result.',
        );
        expect(
          afterStalePatch?.metadata?.toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-b')
              .resultStatus,
          ToolCallResultStatus.executionError,
        );
      },
    );

    test(
      'claimToolCallBatch updates every eligible call in one message',
      () async {
        const metadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-a',
              name: 'tool_a',
              argumentsRaw: '{}',
              argumentsDigest: 'digest-a',
              turnRevision: 4,
            ),
            MessageToolCallEntity(
              id: 'tool-b',
              name: 'tool_b',
              argumentsRaw: '{}',
              argumentsDigest: 'digest-b',
              turnRevision: 4,
            ),
            MessageToolCallEntity(
              id: 'tool-c',
              name: 'tool_c',
              argumentsRaw: '{}',
              resultStatus: .success,
            ),
          ],
          promptTokens: 7,
          thinking: 'preserve this',
        );
        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: jsonEncode(metadata.toJson()),
          ),
        );
        final items = [
          ToolCallApprovalBatchItem(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-a',
            argumentsDigest: 'digest-a',
            turnRevision: 4,
          ),
          ToolCallApprovalBatchItem(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-b',
            argumentsDigest: 'digest-b',
            turnRevision: 4,
          ),
        ];

        final claims = await repository.claimToolCallBatch(
          items,
          approve: true,
        );

        expect(claims.map((claim) => claim.status), [
          ToolCallApprovalBatchClaimStatus.claimed,
          ToolCallApprovalBatchClaimStatus.claimed,
        ]);
        final claimed = await repository.getMessageById(created.id);
        expect(claimed?.metadata?.thinking, 'preserve this');
        expect(claimed?.metadata?.promptTokens, 7);
        expect(
          claimed?.metadata?.toolCalls.where(
            (toolCall) => toolCall.id != 'tool-c',
          ),
          everyElement(
            predicate<MessageToolCallEntity>(
              (toolCall) => toolCall.resultStatus == .running,
            ),
          ),
        );
        expect(
          claimed?.metadata?.toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-c')
              .resultStatus,
          ToolCallResultStatus.success,
        );

        await repository.persistToolCallBatchResults([
          ToolCallExecutionBatchUpdate(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-a',
            resultStatus: .success,
            responseRaw: 'a-result',
          ),
          ToolCallExecutionBatchUpdate(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-b',
            resultStatus: .executionError,
          ),
        ]);

        final completed = await repository.getMessageById(created.id);
        expect(completed?.status, MessageStatus.sent);
        expect(completed?.metadata?.thinking, 'preserve this');
        expect(
          completed?.metadata?.toolCalls
              .singleWhere((toolCall) => toolCall.id == 'tool-a')
              .responseRaw,
          'a-result',
        );
        expect(
          completed?.metadata?.toolCalls.map(
            (toolCall) => toolCall.resultStatus,
          ),
          containsAll(<ToolCallResultStatus?>[.success, .executionError]),
        );
      },
    );

    Future<void> verifyWorkspaceReadRedaction() async {
      for (final arguments in [
        '{"action":"read","id":"file"}',
        '{}',
        'not-json',
      ]) {
        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: jsonEncode(
              MessageMetadataEntity(
                toolCalls: [
                  MessageToolCallEntity(
                    id: 'file-read',
                    name: 'workspace_read_item',
                    argumentsRaw: arguments,
                    resultStatus: .running,
                  ),
                ],
              ).toJson(),
            ),
          ),
        );
        await repository.persistToolCallBatchResults([
          ToolCallExecutionBatchUpdate(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'file-read',
            resultStatus: .success,
            responseRaw: '{"content":"private bytes"}',
            responseContextRaw: '{"content":"private bytes"}',
          ),
        ]);
        final saved = await repository.getMessageById(created.id);
        expect(
          saved?.metadata?.toolCalls.single.responseRaw,
          '{"redacted":true}',
        );
        expect(
          saved?.metadata?.toolCalls.single.responseContextRaw,
          '{"redacted":true}',
        );
        expect(
          jsonEncode(saved?.metadata?.toJson()),
          isNot(contains('private bytes')),
        );
      }
    }

    test(
      'batch persistence redacts workspace read output with missing or '
      'malformed actions',
      verifyWorkspaceReadRedaction,
    );

    test('message create and patch redact workspace read results', () async {
      const metadata = MessageMetadataEntity(
        toolCalls: [
          MessageToolCallEntity(
            id: 'read',
            name: 'workspace_read_item',
            argumentsRaw: '{"action":"read","id":"file"}',
            responseRaw: '{"content":"private bytes"}',
          ),
        ],
      );
      final created = await repository.createMessage(
        .new(
          conversationId: 'conv-1',
          content: 'tool result',
          messageType: .text,
          isUser: false,
          status: .sent,
          metadata: jsonEncode(metadata.toJson()),
        ),
      );
      final first = await repository.getMessageById(created.id);
      expect(
        jsonEncode(first?.metadata?.toJson()),
        isNot(contains('private bytes')),
      );
      final _ = await repository.patchMessage(
        created.id,
        const .new(metadata: metadata),
        conversationId: 'conv-1',
      );
      final second = await repository.getMessageById(created.id);
      expect(
        jsonEncode(second?.metadata?.toJson()),
        isNot(contains('private bytes')),
      );
    });

    test('claimToolCallBatch is idempotent for repeated submissions', () async {
      const toolCall = MessageToolCallEntity(
        id: 'tool-1',
        name: 'tool',
        argumentsRaw: '{}',
        argumentsDigest: 'digest',
        turnRevision: 2,
      );
      final created = await repository.createMessage(
        .new(
          conversationId: 'conv-1',
          content: '',
          messageType: .text,
          isUser: false,
          status: .unfinished,
          metadata: jsonEncode(
            const MessageMetadataEntity(toolCalls: [toolCall]).toJson(),
          ),
        ),
      );
      final item = ToolCallApprovalBatchItem(
        conversationId: 'conv-1',
        messageId: created.id,
        toolCallId: 'tool-1',
        argumentsDigest: 'digest',
        turnRevision: 2,
      );

      final first = await repository.claimToolCallBatch([item], approve: true);
      final second = await repository.claimToolCallBatch([item], approve: true);

      expect(first.single.status, ToolCallApprovalBatchClaimStatus.claimed);
      expect(
        second.single.status,
        ToolCallApprovalBatchClaimStatus.alreadyHandled,
      );
      expect(
        (await repository.getMessageById(created.id))
            ?.metadata
            ?.toolCalls
            .single
            .resultStatus,
        ToolCallResultStatus.running,
      );
    });

    test(
      'claimToolCallBatch returns conflicts for stale digest and revision',
      () async {
        const metadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-digest',
              name: 'tool',
              argumentsRaw: '{}',
              argumentsDigest: 'actual-digest',
              turnRevision: 2,
            ),
            MessageToolCallEntity(
              id: 'tool-revision',
              name: 'tool',
              argumentsRaw: '{}',
              argumentsDigest: 'actual-revision',
              turnRevision: 2,
            ),
          ],
        );
        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: jsonEncode(metadata.toJson()),
          ),
        );

        final items = [
          ToolCallApprovalBatchItem(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-digest',
            argumentsDigest: 'stale-digest',
            turnRevision: 2,
          ),
          ToolCallApprovalBatchItem(
            conversationId: 'conv-1',
            messageId: created.id,
            toolCallId: 'tool-revision',
            argumentsDigest: 'actual-revision',
            turnRevision: 3,
          ),
        ];
        final claims = await repository.claimToolCallBatch(
          items,
          approve: true,
        );

        expect(claims.map((claim) => claim.status), [
          ToolCallApprovalBatchClaimStatus.conflicted,
          ToolCallApprovalBatchClaimStatus.conflicted,
        ]);
        expect(
          (await repository.getMessageById(created.id))?.metadata?.toolCalls
              .map((toolCall) => toolCall.resultStatus),
          everyElement(isNull),
        );
      },
    );

    test('same tool IDs in different conversations remain distinct', () async {
      const toolCall = MessageToolCallEntity(
        id: 'same-tool-id',
        name: 'tool',
        argumentsRaw: '{}',
      );
      final first = await repository.createMessage(
        .new(
          conversationId: 'conv-a',
          content: '',
          messageType: .text,
          isUser: false,
          status: .unfinished,
          metadata: jsonEncode(
            const MessageMetadataEntity(toolCalls: [toolCall]).toJson(),
          ),
        ),
      );
      final second = await repository.createMessage(
        .new(
          conversationId: 'conv-b',
          content: '',
          messageType: .text,
          isUser: false,
          status: .unfinished,
          metadata: jsonEncode(
            const MessageMetadataEntity(toolCalls: [toolCall]).toJson(),
          ),
        ),
      );

      final items = [
        ToolCallApprovalBatchItem(
          conversationId: 'conv-a',
          messageId: first.id,
          toolCallId: 'same-tool-id',
          argumentsDigest: null,
          turnRevision: null,
        ),
        ToolCallApprovalBatchItem(
          conversationId: 'conv-b',
          messageId: second.id,
          toolCallId: 'same-tool-id',
          argumentsDigest: null,
          turnRevision: null,
        ),
      ];
      final claims = await repository.claimToolCallBatch(items, approve: false);

      expect(claims.map((claim) => claim.status), [
        ToolCallApprovalBatchClaimStatus.claimed,
        ToolCallApprovalBatchClaimStatus.claimed,
      ]);
      expect(
        (await repository.getMessageById(first.id))
            ?.metadata
            ?.toolCalls
            .single
            .resultStatus,
        ToolCallResultStatus.skippedByUser,
      );
      expect(
        (await repository.getMessageById(second.id))
            ?.metadata
            ?.toolCalls
            .single
            .resultStatus,
        ToolCallResultStatus.skippedByUser,
      );
    });

    test('patchMessage throws for non-existent', () {
      expect(
        () => repository.patchMessage(
          'nonexistent',
          const MessagePatch(content: 'x'),
        ),
        throwsA(isA<MessageNotFoundException>()),
      );
    });

    test('getMessagesByConversationPaginated limits results', () async {
      for (var i = 0; i < 5; i++) {
        final _ = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: 'msg0',
            messageType: .text,
            isUser: true,
            status: .sending,
          ),
        );
      }

      final page = await repository.getMessagesByConversationPaginated(
        'conv-1',
        2,
        0,
      );
      expect(page, hasLength(2));
    });

    test('getMessagesByType filters correctly', () async {
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'text msg',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final textMessages = await repository.getMessagesByType('conv-1', .text);
      expect(textMessages, hasLength(1));

      final systemMessages = await repository.getMessagesByType(
        'conv-1',
        .system,
      );
      expect(systemMessages, isEmpty);
    });

    test('getMessagesByStatus filters correctly', () async {
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'sent msg',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final sentMessages = await repository.getMessagesByStatus(
        'conv-1',
        .sent,
      );
      expect(sentMessages, isEmpty);

      final sendingMessages = await repository.getMessagesByStatus(
        'conv-1',
        .sending,
      );
      expect(sendingMessages, hasLength(1));
    });

    test('validateMessage returns true for valid message', () async {
      final valid = await repository.validateMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'hello',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );
      expect(valid, isTrue);
    });

    test('validateMessage accepts sent message with content', () async {
      final valid = await repository.validateMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'hello',
          messageType: .text,
          isUser: true,
          status: .sent,
        ),
      );
      expect(valid, isTrue);
    });

    test('validateMessage rejects sent message without content', () async {
      await expectLater(
        repository.validateMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .sent,
            metadata: '{}',
          ),
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test('validateMessage rejects sent message with blank content', () async {
      await expectLater(
        repository.validateMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: '   ',
            messageType: .text,
            isUser: false,
            status: .sent,
            metadata: '{}',
          ),
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test('validateMessage throws for invalid message', () async {
      await expectLater(
        repository.validateMessage(
          const MessageToCreate(
            conversationId: '',
            content: '',
            messageType: .text,
            isUser: true,
            status: .sending,
          ),
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test('getUserMessages returns only user messages', () async {
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'user msg',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'ai msg',
          messageType: .text,
          isUser: false,
          status: .sending,
        ),
      );

      final userMessages = await repository.getUserMessages('conv-1');
      expect(userMessages, hasLength(1));
      expect(userMessages.firstOrNull?.isUser, isTrue);
    });

    test('getSystemMessages returns only non-user messages', () async {
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'user msg',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'ai msg',
          messageType: .text,
          isUser: false,
          status: .sending,
        ),
      );

      final systemMessages = await repository.getSystemMessages('conv-1');
      expect(systemMessages, hasLength(1));
      expect(systemMessages.firstOrNull?.isUser, isFalse);
    });

    test('patchMessage with status updates status', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'test',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final patched = await repository.patchMessage(
        created.id,
        const MessagePatch(status: .sent),
      );
      expect(patched.status, MessageStatus.sent);
    });

    test('patchMessage allows retrying an errored user message', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'retry me',
          messageType: .text,
          isUser: true,
          status: .error,
        ),
      );

      final patched = await repository.patchMessage(
        created.id,
        const MessagePatch(status: .sending),
      );

      expect(patched.status, MessageStatus.sending);
      expect(patched.content, 'retry me');
    });

    test(
      'owner can resolve a legacy sent message with pending tools',
      () async {
        const pendingMetadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-1',
              name: 'calculator',
              argumentsRaw: '{}',
            ),
          ],
        );
        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: 'assistant',
            messageType: .text,
            isUser: false,
            status: .sent,
            metadata: jsonEncode(pendingMetadata.toJson()),
          ),
        );

        final patched = await repository.patchMessage(
          created.id,
          const MessagePatch(
            metadata: .new(
              toolCalls: [
                MessageToolCallEntity(
                  id: 'tool-1',
                  name: 'calculator',
                  argumentsRaw: '{}',
                  resultStatus: .success,
                ),
              ],
            ),
          ),
          conversationId: 'conv-1',
        );

        expect(
          patched.metadata?.toolCalls.single.resultStatus,
          ToolCallResultStatus.success,
        );
      },
    );

    test('fork cannot mutate a source message', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'assistant',
          messageType: .text,
          isUser: false,
          status: .sent,
        ),
      );

      await expectLater(
        repository.patchMessage(
          created.id,
          const MessagePatch(content: 'changed'),
          conversationId: 'fork-1',
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test('resolved terminal message rejects later metadata writes', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'assistant',
          messageType: .text,
          isUser: false,
          status: .sent,
          metadata: '{"thinking":"before"}',
        ),
      );

      await expectLater(
        repository.patchMessage(
          created.id,
          const MessagePatch(metadata: .new(thinking: 'after')),
          conversationId: 'conv-1',
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test(
      'patchMessage allows sent status for empty tool-call content',
      () async {
        const metadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-1',
              name: 'calculator',
              argumentsRaw: '{"input":"2+2"}',
            ),
          ],
        );

        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: MessageType.text,
            isUser: false,
            status: MessageStatus.unfinished,
            metadata: jsonEncode(metadata.toJson()),
          ),
        );

        final patched = await repository.patchMessage(
          created.id,
          const MessagePatch(status: .sent),
        );

        expect(patched.status, MessageStatus.sent);
        expect(patched.content, isEmpty);
        expect(patched.metadata?.toolCalls, hasLength(1));
      },
    );

    test('patchMessage rejects sent status for empty content', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: '',
          messageType: .text,
          isUser: false,
          status: .unfinished,
          metadata: '{}',
        ),
      );

      await expectLater(
        repository.patchMessage(created.id, const MessagePatch(status: .sent)),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test(
      'patchMessage allows sent status for thinking-only assistant message',
      () async {
        final created = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: '{"thinking":"reasoning"}',
          ),
        );

        final patched = await repository.patchMessage(
          created.id,
          const MessagePatch(
            metadata: .new(thinking: 'reasoning'),
            status: .sent,
          ),
        );

        expect(patched.status, MessageStatus.sent);
        expect(patched.content, isEmpty);
        expect(patched.metadata?.thinking, 'reasoning');
      },
    );

    test('patchMessage rejects sent status for blank content', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: '   ',
          messageType: .text,
          isUser: false,
          status: .unfinished,
          metadata: '{}',
        ),
      );

      await expectLater(
        repository.patchMessage(created.id, const MessagePatch(status: .sent)),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test('createMessage with metadata stores it', () async {
      final created = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'test',
          messageType: .text,
          isUser: false,
          status: .sending,
          metadata: '{"promptTokens":10}',
        ),
      );

      final found = await repository.getMessageById(created.id);
      expect(found, isNotNull);
      expect(
        (found ?? fail('Expected found to be non-null')).metadata,
        isNotNull,
      );
      expect(
        (found.metadata ?? fail('Expected found.metadata to be non-null'))
            .promptTokens,
        10,
      );
    });

    test(
      'createMessage allows empty assistant content with metadata',
      () async {
        const metadata = MessageMetadataEntity(
          toolCalls: [
            MessageToolCallEntity(
              id: 'tool-1',
              name: 'calculator',
              argumentsRaw: '{"input":"2+2"}',
            ),
          ],
        );

        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: '',
            messageType: MessageType.text,
            isUser: false,
            status: MessageStatus.unfinished,
            metadata: jsonEncode(metadata.toJson()),
          ),
        );

        final found = await repository.getMessageById(created.id);
        expect(found, isNotNull);
        final foundMessage = found ?? fail('Expected created message');
        expect(foundMessage.content, isEmpty);
        expect(foundMessage.metadata?.toolCalls, hasLength(1));
        expect(foundMessage.metadata?.toolCalls.single.id, 'tool-1');
      },
    );

    test('createMessage rejects empty user content with metadata', () {
      expect(
        () => repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: true,
            status: .sending,
            metadata: '{"promptTokens":10}',
          ),
        ),
        throwsA(isA<MessageValidationException>()),
      );
    });

    test(
      'createMessage rejects empty assistant content with invalid metadata',
      () {
        expect(
          () => repository.createMessage(
            const MessageToCreate(
              conversationId: 'conv-1',
              content: '',
              messageType: .text,
              isUser: false,
              status: .unfinished,
              metadata: 'not json',
            ),
          ),
          throwsA(isA<MessageValidationException>()),
        );
      },
    );

    test(
      'createMessage allows empty unfinished assistant placeholder',
      () async {
        final created = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: '',
            messageType: .text,
            isUser: false,
            status: .unfinished,
            metadata: '   ',
          ),
        );

        expect(created.content, isEmpty);
        expect(created.status, MessageStatus.unfinished);
      },
    );

    test('getLatestCompactionSummary returns null when no summaries', () async {
      final _ = await repository.createMessage(
        const MessageToCreate(
          conversationId: 'conv-1',
          content: 'regular msg',
          messageType: .text,
          isUser: true,
          status: .sending,
        ),
      );

      final summary = await repository.getLatestCompactionSummary('conv-1');
      expect(summary, isNull);
    });

    test(
      'getLatestCompactionSummary returns latest compaction summary',
      () async {
        final _ = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: 'user msg',
            messageType: .text,
            isUser: true,
            status: .sending,
          ),
        );

        final compactionMetadata = const MessageMetadataEntity(
          metadataVersion: 2,
          isCompactionSummary: true,
          compactionKind: .auto,
          compactedFromMessageId: 'msg-1',
          compactedThroughMessageId: 'msg-2',
          compactedMessageIds: ['msg-1', 'msg-2'],
        ).toJson();

        final created = await repository.createMessage(
          .new(
            conversationId: 'conv-1',
            content: 'Compaction summary content',
            messageType: MessageType.system,
            isUser: false,
            status: MessageStatus.sending,
            metadata: jsonEncode(compactionMetadata),
          ),
        );
        final _ = await repository.patchMessage(
          created.id,
          const MessagePatch(status: .sent),
        );

        final summary = await repository.getLatestCompactionSummary('conv-1');
        expect(summary, isNotNull);
        expect(
          (summary ?? fail('Expected summary to be non-null')).content,
          'Compaction summary content',
        );
        expect(summary.messageType, MessageType.system);
        expect(summary.metadata, isNotNull);
        expect(
          (summary.metadata ?? fail('Expected summary.metadata to be non-null'))
              .isCompactionSummary,
          isTrue,
        );
        expect(
          (summary.metadata ?? fail('Expected summary.metadata to be non-null'))
              .compactionKind,
          CompactionKind.auto,
        );
      },
    );

    test(
      'getLatestCompactionSummary skips non-summary system messages',
      () async {
        final _ = await repository.createMessage(
          const MessageToCreate(
            conversationId: 'conv-1',
            content: 'system note',
            messageType: .system,
            isUser: false,
            status: .sending,
          ),
        );

        final summary = await repository.getLatestCompactionSummary('conv-1');
        expect(summary, isNull);
      },
    );
  });
}

class _FakeAttachmentFileStore extends AttachmentFileStore {
  new({Map<String, String>? persistedPaths})
    : _persistedPaths = persistedPaths ?? const {};

  final persisted = <String>[];
  final deleted = <String>[];
  final Map<String, String> _persistedPaths;

  @override
  Future<String> persistDraftFile(String localPath) async {
    persisted.add(localPath);

    return _persistedPaths[localPath] ?? localPath;
  }

  @override
  Future<void> deleteFile(String localPath) async {
    deleted.add(localPath);
  }
}
