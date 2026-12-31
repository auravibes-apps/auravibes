import 'package:auravibes_app/features/chats/models/chat_draft.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_message_sender.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_chat_attachment_usecase.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Gateway extends Mock implements CloudChatGateway;
class _Attachments extends Mock implements CloudChatAttachmentUsecase;

typedef _QueueConversationMessageCall = ({
  String requestId,
  String conversationId,
  int expectedProjectionRevision,
  String clientMessageId,
  String content,
  List<String> attachmentIds,
  String? metadataJson,
  String? languageCode,
});

void main() {
  setUpAll(() {
    registerFallbackValue((
      requestId: '',
      conversationId: '',
      expectedProjectionRevision: 0,
      clientMessageId: '',
      content: '',
      attachmentIds: <String>[],
      metadataJson: null,
      languageCode: null,
    ));
  });

  test(
    'queues cloud message then starts idle execution and invalidates',
    () async {
      final gateway = _Gateway();
      final events = <String>[];
      String? queuedLanguageCode;
      final snapshot = ConversationSnapshot(
        conversation: .new(
          id: 'conversation-1',
          workspaceId: 7,
          executionState: 'idle',
          projectionRevision: 3,
          sequence: 4,
          updatedAt: DateTime.utc(2026),
        ),
        messages: const [],
        pendingMessages: const [],
        toolCalls: const [],
        sequence: 4,
      );
      when(() => gateway.getConversationSnapshot('conversation-1'))
          .thenAnswer((_) async => snapshot);
      when(() => gateway.queueConversationMessage(any()))
          .thenAnswer((invocation) async {
            queuedLanguageCode =
                (invocation.positionalArguments.single
                        as _QueueConversationMessageCall)
                    .languageCode;

            return snapshot;
          });
      when(
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: 'conversation-1',
          expectedProjectionRevision: 3,
          languageCode: 'es',
        ),
      ).thenAnswer((_) async => snapshot);

      final sender = CloudChatMessageSender(
        gateway: () async => gateway,
        attachments: () async => null,
        capabilities: .cloud,
        authorizeSharing: () async => true,
        invalidateMessages: events.add,
      );

      await sender.call(
        'conversation-1',
        const ChatDraft(text: 'hello', languageCode: 'es'),
      );

      final _ = verifyInOrder([
        () => gateway.getConversationSnapshot('conversation-1'),
        () => gateway.queueConversationMessage(any()),
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: 'conversation-1',
          expectedProjectionRevision: 3,
          languageCode: 'es',
        ),
      ]);
      expect(queuedLanguageCode, 'es');
      expect(events, ['conversation-1']);
    },
  );

  test('cleans uploaded objects when queueing fails', () async {
    final gateway = _Gateway();
    final attachments = _Attachments();
    final invalidated = <String>[];
    final object = ObjectResult(
      objectId: 4,
      workspaceId: 7,
      displayName: 'note.txt',
      mimeType: 'text/plain',
      sizeBytes: 4,
      checksumSha256: 'checksum',
      revision: 2,
    );
    final snapshot = ConversationSnapshot(
      conversation: .new(
        id: 'conversation-1',
        workspaceId: 7,
        executionState: 'running',
        projectionRevision: 3,
        sequence: 4,
        updatedAt: DateTime.utc(2026),
      ),
      messages: const [],
      pendingMessages: const [],
      toolCalls: const [],
      sequence: 4,
    );
    when(() => gateway.getConversationSnapshot('conversation-1'))
        .thenAnswer((_) async => snapshot);
    when(() => attachments.uploadDraftResults(attachments: const []))
        .thenAnswer((_) async => [object]);
    when(() => gateway.queueConversationMessage(any()))
        .thenThrow(StateError('queue failed'));
    when(() => attachments.deleteUploaded([object]))
        .thenAnswer((_) => Future<void>.value());

    final sender = CloudChatMessageSender(
      gateway: () async => gateway,
      attachments: () async => attachments,
      capabilities: .cloud,
      authorizeSharing: () async => true,
      invalidateMessages: invalidated.add,
    );

    final _ = await expectLater(
      sender.call('conversation-1', const ChatDraft(text: 'hello')),
      throwsStateError,
    );
    final _ = verify(() => attachments.deleteUploaded([object])).called(1);
    final _ = verifyNever(
      () => gateway.continueConversation(
        requestId: any(named: 'requestId'),
        conversationId: any(named: 'conversationId'),
        expectedProjectionRevision: any(named: 'expectedProjectionRevision'),
      ),
    );
  });

  test(
    'denied sharing sends no history, attachments or queue request',
    () async {
      final gateway = _Gateway();
      final attachments = _Attachments();
      var loaded = false;
      final sender = CloudChatMessageSender(
        gateway: () async {
          loaded = true;

          return gateway;
        },
        attachments: () async {
          loaded = true;

          return attachments;
        },
        capabilities: .cloud,
        authorizeSharing: () async => false,
        invalidateMessages: (_) => fail('must not invalidate'),
      );

      await expectLater(
        sender.call('conversation-1', const ChatDraft(text: 'private')),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      expect(loaded, isFalse);
      verifyZeroInteractions(gateway);
      verifyZeroInteractions(attachments);
    },
  );
}
