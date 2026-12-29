import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/features/chats/notifiers/agent_run_activity_notifier.dart';
import 'package:auravibes_app/features/chats/notifiers/conversation_streaming_notifier.dart';
import 'package:auravibes_app/features/chats/providers/conversation_activity_provider.dart';
import 'package:auravibes_app/features/chats/usecases/conversation_busy_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_mocks.dart';

void main() {
  setUpAll(registerTestFallbackValues);

  group('GetConversationBusyStateUsecase', () {
    var messageRepository = MockMessageRepository();
    var container = ProviderContainer();
    var usecase = _createUsecase(
      messageRepository: messageRepository,
      container: container,
    );

    setUp(() {
      messageRepository = MockMessageRepository();
      container = ProviderContainer();
      usecase = _createUsecase(
        messageRepository: messageRepository,
        container: container,
      );

      when(
        () =>
            messageRepository.getLatestAssistantMessagesByConversations(any()),
      ).thenAnswer((_) async => const []);
    });

    tearDown(() {
      container.dispose();
    });

    test('returns busy when the conversation is actively streaming', () async {
      container
          .read(conversationStreamingProvider.notifier)
          .start('conversation-1');

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.isStreaming, isTrue);
      expect(result.hasPendingTools, isFalse);
      expect(result.isBusy, isTrue);
    });

    test('returns busy while an agent run is executing tools', () async {
      container
          .read(agentRunActivityProvider.notifier)
          .startAgentRun('conversation-1');

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.isStreaming, isFalse);
      expect(result.isAgentWorking, isTrue);
      expect(result.isBusy, isTrue);
    });

    test(
      'returns busy when the latest assistant message has pending tools',
      () async {
        when(
          () => messageRepository.getLatestAssistantMessagesByConversations([
            'conversation-1',
          ]),
        ).thenAnswer(
          (_) async => [
            _message(
              id: 'assistant-1',
              isUser: false,
              metadata: const MessageMetadataEntity(
                toolCalls: [
                  MessageToolCallEntity(
                    id: 'tool-1',
                    name: 'weather.lookup',
                    argumentsRaw: '{}',
                  ),
                ],
              ),
            ),
          ],
        );

        final result = await usecase.call(conversationId: 'conversation-1');

        expect(result.isStreaming, isFalse);
        expect(result.hasPendingTools, isTrue);
        expect(result.isBusy, isTrue);
      },
    );

    test(
      'returns not busy when there is no stream and no pending tools',
      () async {
        when(
          () => messageRepository.getLatestAssistantMessagesByConversations([
            'conversation-1',
          ]),
        ).thenAnswer(
          (_) async => [
            _message(
              id: 'assistant-1',
              isUser: false,
              metadata: const MessageMetadataEntity(
                toolCalls: [
                  MessageToolCallEntity(
                    id: 'tool-1',
                    name: 'weather.lookup',
                    argumentsRaw: '{}',
                    resultStatus: .success,
                  ),
                ],
              ),
            ),
          ],
        );

        final result = await usecase.call(conversationId: 'conversation-1');

        expect(result.isStreaming, isFalse);
        expect(result.hasPendingTools, isFalse);
        expect(result.isBusy, isFalse);
      },
    );

    test('ignores pending tools inherited by a fork', () async {
      when(
        () => messageRepository.getLatestAssistantMessagesByConversations([
          'conversation-1',
        ]),
      ).thenAnswer(
        (_) async => [
          _message(
            id: 'assistant-1',
            isUser: false,
            isForkReference: true,
            metadata: const MessageMetadataEntity(
              toolCalls: [
                MessageToolCallEntity(
                  id: 'tool-1',
                  name: 'weather.lookup',
                  argumentsRaw: '{}',
                ),
              ],
            ),
          ),
        ],
      );

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.hasPendingTools, isFalse);
      expect(result.isBusy, isFalse);
    });
  });
}

GetConversationBusyStateUsecase _createUsecase({
  required MessageRepository messageRepository,
  required ProviderContainer container,
}) {
  final notifier = container.read(conversationStreamingProvider.notifier);

  return GetConversationBusyStateUsecase(
    messageRepository: messageRepository,
    conversationStreamingRuntime: .new(
      start: notifier.start,
      isStreaming: notifier.isStreaming,
      remove: notifier.remove,
    ),
    agentWorkRuntime: .new(
      isWorking: (id) =>
          container.read(agentWorkingConversationsProvider).contains(id),
    ),
  );
}

MessageEntity _message({
  required String id,
  required bool isUser,
  bool isForkReference = false,
  MessageMetadataEntity? metadata,
}) {
  return MessageEntity(
    id: id,
    conversationId: 'conversation-1',
    content: isUser ? 'Hi' : 'Hello',
    messageType: .text,
    isUser: isUser,
    status: .sent,
    createdAt: .new(2025),
    updatedAt: .new(2025),
    metadata: metadata,
    isForkReference: isForkReference,
  );
}
