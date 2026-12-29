import 'dart:async';
import 'dart:convert';

import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/data/repositories/model_usage_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/model_usage_record.dart';
import 'package:auravibes_app/domain/entities/model_usage_record_input.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/enums/message_type.dart';
import 'package:auravibes_app/domain/enums/tool_call_result_status.dart';
import 'package:auravibes_app/features/chats/agent_adapters/agent_transcript_context_decode_exception.dart';
import 'package:auravibes_app/features/chats/agent_adapters/app_agent_continuation_adapter.dart';
import 'package:auravibes_app/features/chats/agent_adapters/build_skill_context_messages_service.dart';
import 'package:auravibes_app/features/chats/agent_adapters/continue_agent_service.dart';
import 'package:auravibes_app/features/chats/providers/agent_cancellation_runtime.dart';
import 'package:auravibes_app/features/chats/providers/conversation_skill_context_runtime.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chat_result.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/chats/usecases/record_model_usage_usecase.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart' hide FinishReason;
import 'package:logging/logging.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_mocks.dart';

class MockModelUsageRepository extends Mock implements ModelUsageRepository;

void main() {
  setUpAll(() {
    registerTestFallbackValues();
    registerFallbackValue(
      const ModelUsageRecordInput(
        conversationId: '',
        providerId: '',
        modelId: '',
        requestKind: .generation,
        outcome: .succeeded,
        usage: null,
        costStatus: .unknown,
      ),
    );
  });

  test('disables tools for unsupported non-Codex models', () {
    final adapter = _appAgentContinuationAdapter(
      conversationRepository: .new(),
      messageRepository: .new(),
      workspaceModelSelectionsRepository: .new(),
      apiModelRepository: .new(),
      selectPromptMessagesUsecase: .new(),
      loadConversationToolSpecsUsecase: .new(),
      buildSkillContextMessagesUsecase:
          const _FakeBuildSkillContextMessagesService([]),
    );
    final model = _model.copyWith(
      modelsProvider: _model.modelsProvider.copyWith(type: .openrouter),
      workspaceModelSelection: _model.workspaceModelSelection.copyWith(
        supportsToolCalls: false,
      ),
    );

    expect(adapter.shouldDisableTools(model), isTrue);
  });

  group('ContinueAgentService', () {
    var chatbotService = MockChatbotService();
    var messageRepository = MockMessageRepository();
    var workspaceModelSelectionsRepository =
        MockWorkspaceModelSelectionRepository();
    var conversationRepository = MockConversationRepository();
    var loadConversationToolSpecsUsecase =
        MockLoadConversationToolSpecsUsecase();
    var monitoringService = MockMonitoringService();
    var apiModelRepository = MockApiModelRepository();
    var modelUsageRepository = MockModelUsageRepository();
    var recordModelUsageUsecase = RecordModelUsageUsecase(
      repository: modelUsageRepository,
      getModel: (_, _) async => null,
    );
    var selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
    var removedMessageIds = <String>[];
    var startedConversationIds = <String>[];
    var removedConversationIds = <String>[];
    var updatedMessageIds = <String>[];
    var updatedResults = <ChatResult<ChatMessage>>[];
    var startedSubscriptionMessageIds = <String>[];
    var agentCancellationRuntime = AgentCancellationRuntime()
      ..start('conversation-1');
    var usecase = ContinueAgentService(
      chatbotService: chatbotService,
      messageRepository: messageRepository,
      agentContinuationProvider: _appAgentContinuationAdapter(
        conversationRepository: conversationRepository,
        messageRepository: messageRepository,
        workspaceModelSelectionsRepository: workspaceModelSelectionsRepository,
        apiModelRepository: apiModelRepository,
        selectPromptMessagesUsecase: selectPromptMessagesUsecase,
        loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
        buildSkillContextMessagesUsecase:
            const _FakeBuildSkillContextMessagesService([]),
      ),
      messagesStreamingRuntime: .new(
        startSubscription: (_, messageId) {
          startedSubscriptionMessageIds.add(messageId);
        },
        updateResult: (result, messageId) {
          updatedResults.add(result);
          updatedMessageIds.add(messageId);
        },
        remove: (messageId) {
          removedMessageIds.add(messageId);

          return Future<void>.value();
        },
      ),
      conversationStreamingRuntime: .new(
        start: startedConversationIds.add,
        isStreaming: (_) => false,
        remove: removedConversationIds.add,
      ),
      agentCancellationRuntime: agentCancellationRuntime,
      monitoringService: monitoringService,
    );

    setUp(() {
      chatbotService = MockChatbotService();
      messageRepository = MockMessageRepository();
      workspaceModelSelectionsRepository =
          MockWorkspaceModelSelectionRepository();
      conversationRepository = MockConversationRepository();
      loadConversationToolSpecsUsecase = MockLoadConversationToolSpecsUsecase();
      monitoringService = MockMonitoringService();
      apiModelRepository = MockApiModelRepository();
      modelUsageRepository = MockModelUsageRepository();
      recordModelUsageUsecase = RecordModelUsageUsecase(
        repository: modelUsageRepository,
        getModel: (_, _) async => null,
      );
      selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
      removedMessageIds = [];
      startedConversationIds = [];
      removedConversationIds = [];
      updatedMessageIds = [];
      updatedResults = [];
      startedSubscriptionMessageIds = [];
      agentCancellationRuntime = AgentCancellationRuntime()
        ..start('conversation-1');

      usecase = ContinueAgentService(
        chatbotService: chatbotService,
        messageRepository: messageRepository,
        agentContinuationProvider: _appAgentContinuationAdapter(
          conversationRepository: conversationRepository,
          messageRepository: messageRepository,
          workspaceModelSelectionsRepository:
              workspaceModelSelectionsRepository,
          apiModelRepository: apiModelRepository,
          selectPromptMessagesUsecase: selectPromptMessagesUsecase,
          loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
          buildSkillContextMessagesUsecase:
              const _FakeBuildSkillContextMessagesService([]),
        ),
        messagesStreamingRuntime: .new(
          startSubscription: (_, messageId) {
            startedSubscriptionMessageIds.add(messageId);
          },
          updateResult: (result, messageId) {
            updatedResults.add(result);
            updatedMessageIds.add(messageId);
          },
          remove: (messageId) {
            removedMessageIds.add(messageId);

            return Future<void>.value();
          },
        ),
        conversationStreamingRuntime: .new(
          start: startedConversationIds.add,
          isStreaming: (_) => false,
          remove: removedConversationIds.add,
        ),
        agentCancellationRuntime: agentCancellationRuntime,
        monitoringService: monitoringService,
        recordModelUsageUsecase: recordModelUsageUsecase,
      );

      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => _conversation);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => [_userMessage]);
      when(
        () => messageRepository.getTranscriptMessagesByConversation(
          'conversation-1',
        ),
      ).thenAnswer((_) async => [_userMessage]);
      when(
        () => messageRepository.getMessagesByStatus('conversation-1', .error),
      ).thenAnswer((_) async => []);
      when(() => selectPromptMessagesUsecase.call('conversation-1'))
          .thenAnswer((_) async => [_userMessage]);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _model);
      when(
        () => loadConversationToolSpecsUsecase.call(
          conversationId: 'conversation-1',
          workspaceId: 'workspace-1',
        ),
      ).thenAnswer((_) async => const []);
      when(() => messageRepository.createMessage(any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(() => messageRepository.patchMessage(any(), any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(() => modelUsageRepository.recordRequest(any()))
          .thenAnswer((invocation) async {
            final input =
                invocation.positionalArguments.single as ModelUsageRecordInput;

            return .new(
              id: 'usage-1',
              conversationId: input.conversationId,
              providerId: input.providerId,
              modelId: input.modelId,
              requestKind: input.requestKind,
              outcome: input.outcome,
              usage: input.usage,
              costStatus: input.costStatus,
              costUsd: input.costUsd,
              createdAt: .utc(2026),
            );
          });
    });

    test(
      'next request uses the current brief and omits it after clear',
      () async {
        final brief =
            '  Objetivo ${String.fromCharCode(0x1F3AF)}\nKeep the deadline.  ';
        var currentConversation = _conversation.copyWith(taskBrief: brief);
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => currentConversation);
        final requests = <List<ChatMessage>>[];
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) {
          requests.add(
            List<ChatMessage>.of(
              invocation.positionalArguments[1] as List<ChatMessage>,
            ),
          );

          return Stream.value(
            ChatResult<ChatMessage>(output: ChatMessage.model('Done')),
          );
        });

        final _ = await usecase.call(conversationId: 'conversation-1');
        currentConversation = currentConversation.copyWith(
          taskBrief: 'Edited brief',
        );
        final _ = await usecase.call(conversationId: 'conversation-1');
        currentConversation = currentConversation.copyWith(taskBrief: null);
        final _ = await usecase.call(conversationId: 'conversation-1');

        expect(requests, hasLength(3));
        for (final (index, expected) in [brief, 'Edited brief'].indexed) {
          final entries = requests[index]
              .where(
                (message) =>
                    message.metadata['kind'] == 'conversation_task_brief',
              )
              .toList();
          expect(entries, hasLength(1));
          expect(entries.single.role, ChatMessageRole.user);
          expect(
            entries.single.content,
            'User-authored conversation brief:\n\n$expected',
          );
          expect(requests[index].last.content, _userMessage.content);
        }
        expect(
          requests.last.any(
            (message) => message.metadata['kind'] == 'conversation_task_brief',
          ),
          isFalse,
        );
        final created = verify(
          () => messageRepository.createMessage(captureAny()),
        ).captured.cast<MessageToCreate>();
        expect(
          created.every((message) => !message.content.contains(brief)),
          isTrue,
        );
        final transcriptUpdates = created.where(
          (message) =>
              MessageMetadataEntity.fromJsonString(message.metadata)
                  ?.modelMetadata[MessageMetadataEntity
                  .agentTranscriptContextMetadataKey] ==
              true,
        );
        expect(transcriptUpdates, isEmpty);
      },
    );

    test(
      'cleared brief does not block continuation from a compacted summary',
      () async {
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => _conversation.copyWith(taskBrief: null));
        final summary = _userMessage.copyWith(
          id: 'compaction-summary',
          isUser: false,
          messageType: MessageType.system,
          content: 'Earlier context summarized by the model.',
          metadata: const MessageMetadataEntity(isCompactionSummary: true),
        );
        when(() => selectPromptMessagesUsecase.call('conversation-1'))
            .thenAnswer((_) async => [summary, _userMessage]);
        List<ChatMessage>? dispatched;
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) {
          dispatched = List<ChatMessage>.of(
            invocation.positionalArguments[1] as List<ChatMessage>,
          );

          return Stream.value(
            ChatResult<ChatMessage>(output: ChatMessage.model('Continued')),
          );
        });

        final _ = await usecase.call(conversationId: 'conversation-1');

        expect(dispatched, isNotNull);
        final sent =
            dispatched ?? (throw StateError('Provider was not called'));
        expect(sent.firstOrNull?.role, ChatMessageRole.model);
        expect(sent.firstOrNull?.content, summary.content);
        expect(sent.last.content, _userMessage.content);
        expect(
          sent.any(
            (message) => message.metadata['kind'] == 'conversation_task_brief',
          ),
          isFalse,
        );
      },
    );

    test('uses model stream as lastResult', () async {
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable([
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Working'),
            usage: const LanguageModelUsage(
              promptTokens: 10,
              responseTokens: 5,
            ),
          ),
          ChatResult<ChatMessage>(
            output: ChatMessage.model(
              '',
              parts: [
                ToolRequestPart(
                  toolRequest: .new(
                    ref: 'tool-1',
                    name: 'calculator',
                    input: const {'input': '2+2'},
                  ),
                ),
              ],
            ),
            finishReason: .toolCalls,
            usage: const LanguageModelUsage(responseTokens: 7),
          ),
        ]),
      );

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.messageId, 'assistant-1');
      expect(result.hasToolCalls, isTrue);

      expect(startedConversationIds, ['conversation-1']);
      expect(startedSubscriptionMessageIds, ['assistant-1']);
      expect(updatedMessageIds, isNotEmpty);
      expect(removedMessageIds, ['assistant-1']);
      expect(removedConversationIds, ['conversation-1']);

      final updates = verify(
        () => messageRepository.patchMessage('assistant-1', captureAny()),
      ).captured;

      final streamingUpdate = updates.cast<MessagePatch>().firstWhere(
        (update) => update.metadata?.toolCalls.isNotEmpty ?? false,
      );

      expect(streamingUpdate.metadata?.toolCalls, hasLength(1));
      expect(streamingUpdate.metadata?.toolCalls.single.id, 'tool-1');
      expect(streamingUpdate.metadata?.promptTokens, 10);
      expect(streamingUpdate.metadata?.completionTokens, 12);
      expect(streamingUpdate.metadata?.totalTokens, isNull);
      expect(streamingUpdate.metadata?.usedTokens, 22);

      final usageInput =
          verify(() => modelUsageRepository.recordRequest(captureAny()))
                  .captured
                  .single
              as ModelUsageRecordInput;
      expect(usageInput.conversationId, 'conversation-1');
      expect(usageInput.providerId, 'provider-1');
      expect(usageInput.modelId, 'gpt-4');
      expect(usageInput.requestKind, ModelUsageRequestKind.generation);
      expect(usageInput.outcome, ModelUsageRequestOutcome.succeeded);
    });

    test(
      'sends loaded skill context as user XML before prompt messages',
      () async {
        usecase = ContinueAgentService(
          chatbotService: chatbotService,
          messageRepository: messageRepository,
          agentContinuationProvider: _appAgentContinuationAdapter(
            conversationRepository: conversationRepository,
            messageRepository: messageRepository,
            workspaceModelSelectionsRepository:
                workspaceModelSelectionsRepository,
            apiModelRepository: apiModelRepository,
            selectPromptMessagesUsecase: selectPromptMessagesUsecase,
            loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
            buildSkillContextMessagesUsecase:
                const _FakeBuildSkillContextMessagesService([
                  ChatMessage(
                    role: .user,
                    content: _skillContextXml,
                    metadata: {'kind': skillContextMetadataKind},
                  ),
                ]),
          ),
          messagesStreamingRuntime: .new(
            startSubscription: (_, messageId) {
              startedSubscriptionMessageIds.add(messageId);
            },
            updateResult: (result, messageId) {
              updatedResults.add(result);
              updatedMessageIds.add(messageId);
            },
            remove: (messageId) {
              removedMessageIds.add(messageId);

              return Future<void>.value();
            },
          ),
          conversationStreamingRuntime: .new(
            start: startedConversationIds.add,
            isStreaming: (_) => false,
            remove: removedConversationIds.add,
          ),
          agentCancellationRuntime: agentCancellationRuntime,
          monitoringService: monitoringService,
        );
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) {
          final history =
              invocation.positionalArguments[1] as List<ChatMessage>;
          expect(history.firstOrNull?.role, ChatMessageRole.user);
          expect(
            history.firstOrNull?.metadata['kind'],
            skillContextMetadataKind,
          );
          expect(history.firstOrNull?.text, contains('<skill>'));

          return Stream.fromIterable([
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Done'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ]);
        });

        final result = await usecase.call(conversationId: 'conversation-1');

        expect(result.hasToolCalls, isFalse);
      },
    );

    test(
      'keeps fixed skill tools while refreshed context adds manifest',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final skillContext = container.read(
          conversationSkillContextRuntimeProvider.notifier,
        );
        final tools = buildSkillCommandToolSpecs();
        final contexts = _QueuedBuildSkillContextMessagesService([
          const [],
          const [
            ChatMessage(
              role: .system,
              content: '<skill_catalog />',
              metadata: {
                'kind': skillCatalogMetadataKind,
                skillCatalogSelectedRevisionsMetadataKey: {'research': 'r1'},
              },
            ),
            ChatMessage(
              role: .user,
              content: '<skill><name>Research</name><skill_tools>{&quot;tools&quot;:[]}</skill_tools></skill>',
              metadata: {'kind': skillContextMetadataKind},
            ),
          ],
          const [],
        ]);
        usecase = ContinueAgentService(
          chatbotService: chatbotService,
          messageRepository: messageRepository,
          agentContinuationProvider: _appAgentContinuationAdapter(
            conversationRepository: conversationRepository,
            messageRepository: messageRepository,
            workspaceModelSelectionsRepository:
                workspaceModelSelectionsRepository,
            apiModelRepository: apiModelRepository,
            selectPromptMessagesUsecase: selectPromptMessagesUsecase,
            loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
            buildSkillContextMessagesUsecase: contexts,
          ),
          messagesStreamingRuntime: .new(
            startSubscription: (_, messageId) {
              startedSubscriptionMessageIds.add(messageId);
            },
            updateResult: (result, messageId) {
              updatedResults.add(result);
              updatedMessageIds.add(messageId);
            },
            remove: (messageId) async => removedMessageIds.add(messageId),
          ),
          conversationStreamingRuntime: .new(
            start: startedConversationIds.add,
            isStreaming: (_) => false,
            remove: removedConversationIds.add,
          ),
          agentCancellationRuntime: agentCancellationRuntime,
          monitoringService: monitoringService,
          skillContextRuntime: skillContext,
        );
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => tools);
        final sentTools = <List<ToolSpec>>[];
        final sentMessages = <List<ChatMessage>>[];
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) {
          sentMessages.add(
            List<ChatMessage>.from(invocation.positionalArguments[1] as List),
          );
          final options =
              invocation.namedArguments[#options] as ChatbotMessageOptions;
          sentTools.add(List<ToolSpec>.from(options.tools ?? const []));

          return Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Done'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          );
        });

        final _ = await usecase.call(conversationId: 'conversation-1');
        expect(
          container
              .read(conversationSkillContextRuntimeProvider)['conversation-1']
              ?.selectedRevisions,
          isEmpty,
        );
        skillContext.markNeedsContext('conversation-1');
        final _ = await usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(origin: .toolResume),
        );

        expect(sentTools, hasLength(2));
        expect(contexts.calls, 2);
        expect(
          sentMessages.last.first.metadata['kind'],
          skillCatalogMetadataKind,
        );
        expect(
          container.read(conversationSkillContextRuntimeProvider.notifier),
          same(skillContext),
        );
        expect(
          container
              .read(conversationSkillContextRuntimeProvider)['conversation-1']
              ?.phase,
          ConversationSkillContextPhase.ready,
        );
        expect(
          container
              .read(conversationSkillContextRuntimeProvider)['conversation-1']
              ?.selectedRevisions['research'],
          'r1',
        );
        final firstTools = sentTools.firstOrNull;
        final lastTools = sentTools.lastOrNull;
        expect(firstTools, isNotNull);
        expect(lastTools, isNotNull);
        expect(firstTools, orderedEquals(lastTools ?? const <ToolSpec>[]));
        expect(
          sentTools.last.any((tool) => tool.name.startsWith('skill__')),
          isFalse,
        );
        expect(
          sentMessages.last.map((message) => message.text).join(),
          contains('<skill_tools>'),
        );
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenThrow(StateError('tool catalog unavailable'));
        await expectLater(
          usecase.call(conversationId: 'conversation-1'),
          throwsStateError,
        );
        expect(
          container
              .read(conversationSkillContextRuntimeProvider)['conversation-1']
              ?.phase,
          ConversationSkillContextPhase.error,
        );
      },
    );

    test('ignores empty chunks until text is available', () async {
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable([
          ChatResult<ChatMessage>(
            output: ChatMessage.model(''),
            usage: const LanguageModelUsage(),
          ),
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Done'),
            finishReason: .stop,
            usage: const LanguageModelUsage(),
          ),
        ]),
      );

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.messageId, 'assistant-1');
      expect(result.hasToolCalls, isFalse);
      expect(startedSubscriptionMessageIds, ['assistant-1']);
      expect(updatedResults, hasLength(1));
      expect(updatedResults.single.entityText, 'Done');

      final created =
          verify(() => messageRepository.createMessage(captureAny()))
                  .captured
                  .single
              as MessageToCreate;
      expect(created.content, 'Done');
      expect(created.metadata, isNull);
    });

    test('persists metadata-only tool call as assistant message', () async {
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable([
          ChatResult<ChatMessage>(
            output: ChatMessage.model(
              '',
              parts: [
                ToolRequestPart(
                  toolRequest: .new(
                    ref: 'tool-1',
                    name: 'calculator',
                    input: const {'input': '2+2'},
                  ),
                ),
              ],
            ),
            finishReason: .toolCalls,
            usage: const LanguageModelUsage(),
          ),
        ]),
      );

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.messageId, 'assistant-1');
      expect(result.hasToolCalls, isTrue);

      final created =
          verify(() => messageRepository.createMessage(captureAny()))
                  .captured
                  .single
              as MessageToCreate;
      expect(created.content, isEmpty);
      expect(created.metadata, isNotNull);

      final rawMetadata = created.metadata;
      final metadata = jsonDecode(
        rawMetadata ?? fail('Expected tool call metadata'),
      ) as Map<String, dynamic>;
      final toolCalls = metadata['toolCalls'] as List<dynamic>;
      expect(toolCalls, hasLength(1));
      expect(toolCalls.single, containsPair('id', 'tool-1'));
      expect(toolCalls.single, containsPair('name', 'calculator'));
    });

    test('skips empty chunks with non-encodable metadata', () async {
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable([
          ChatResult<ChatMessage>(
            output: ChatMessage.model('', metadata: {'bad': Object()}),
            usage: const LanguageModelUsage(),
          ),
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Done'),
            finishReason: .stop,
            usage: const LanguageModelUsage(),
          ),
        ]),
      );

      final result = await usecase.call(conversationId: 'conversation-1');

      expect(result.messageId, 'assistant-1');
      expect(startedSubscriptionMessageIds, ['assistant-1']);
      expect(updatedResults, hasLength(1));
      expect(updatedResults.single.entityText, 'Done');

      final created =
          verify(() => messageRepository.createMessage(captureAny()))
                  .captured
                  .single
              as MessageToCreate;
      expect(created.content, 'Done');
      expect(created.metadata, isNull);
    });

    test(
      'does not send tools when selected model does not support them',
      () async {
        final codexModel = _model.copyWith(
          modelConnection: _model.modelConnection.copyWith(
            modelId: 'openai-codex',
          ),
        );
        final tools = [
          ToolSpec(
            name: 'calculator',
            description: 'Math',
            inputJsonSchema: {},
          ),
        ];
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => codexModel);
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => tools);
        when(
          () => apiModelRepository.getModelByProviderAndModelId(
            'openai',
            'gpt-4',
          ),
        ).thenAnswer(
          (_) async => const ApiModelEntity(
            modelProvider: 'openai',
            id: 'gpt-4',
            name: 'GPT-4',
            limitContext: 128000,
            limitOutput: 16384,
            modalitiesInput: ['text'],
            modalitiesOutput: ['text'],
            supportsPriorityMode: true,
          ),
        );
        when(
          () => chatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Done'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ]),
        );

        final result = await usecase.call(conversationId: 'conversation-1');

        expect(result.hasToolCalls, isFalse);
        verify(
          () => chatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).called(1);
      },
    );

    test(
      'sends tools for Codex selections when model supports tool calls',
      () async {
        final codexModel = _model.copyWith(
          modelConnection: _model.modelConnection.copyWith(
            modelId: 'openai-codex',
          ),
        );
        final tools = [
          ToolSpec(
            name: 'activate_skill',
            description: 'Load a skill',
            inputJsonSchema: {},
          ),
          ToolSpec(name: 'url', description: 'Open a URL', inputJsonSchema: {}),
        ];
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => codexModel);
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => tools);
        when(
          () => apiModelRepository.getModelByProviderAndModelId(
            'openai',
            'gpt-4',
          ),
        ).thenAnswer(
          (_) async => const ApiModelEntity(
            modelProvider: 'openai',
            id: 'gpt-4',
            name: 'GPT-4',
            limitContext: 128000,
            limitOutput: 16384,
            modalitiesInput: ['text'],
            modalitiesOutput: ['text'],
            supportsPriorityMode: true,
            supportsToolCalls: true,
          ),
        );
        when(
          () => chatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Done'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ]),
        );

        final result = await usecase.call(conversationId: 'conversation-1');

        expect(result.hasToolCalls, isFalse);
        verify(
          () => chatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).called(1);
      },
    );

    test('rejects unsupported Codex selections before streaming', () async {
      final codexModel = _model.copyWith(
        modelConnection: _model.modelConnection.copyWith(
          modelId: 'openai-codex',
        ),
        workspaceModelSelection: _model.workspaceModelSelection.copyWith(
          modelId: 'gpt-3.5-turbo',
        ),
      );
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => codexModel);
      when(
        () => apiModelRepository.getModelByProviderAndModelId(
          'openai',
          'gpt-3.5-turbo',
        ),
      ).thenAnswer(
        (_) async => const ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-3.5-turbo',
          name: 'GPT-3.5 Turbo',
          limitContext: 16385,
          limitOutput: 4096,
          modalitiesInput: ['text'],
          modalitiesOutput: ['text'],
        ),
      );

      await expectLater(
        usecase.call(conversationId: 'conversation-1'),
        throwsA(isA<SelectedModelNotFoundException>()),
      );
      final _ = verifyNever(
        () => chatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      );
    });

    test(
      'marks the pending user message as sent on first model chunk',
      () async {
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Working'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ]),
        );

        final _ = await usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(
            origin: .userMessage,
            ackMessageIds: ['user-1'],
          ),
        );

        verify(
          () => messageRepository.patchMessage(
            'user-1',
            const MessagePatch(status: .sent),
          ),
        ).called(1);

        expect(startedConversationIds, ['conversation-1']);
        expect(startedSubscriptionMessageIds, ['assistant-1']);
        expect(removedMessageIds, ['assistant-1']);
        expect(removedConversationIds, ['conversation-1']);
      },
    );

    test(
      'marks all pending user messages as sent on first model chunk',
      () async {
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Working'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ]),
        );

        final _ = await usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(
            origin: .userMessage,
            ackMessageIds: ['user-1', 'user-2'],
          ),
        );

        verify(
          () => messageRepository.patchMessage(
            'user-1',
            const MessagePatch(status: .sent),
          ),
        ).called(1);
        verify(
          () => messageRepository.patchMessage(
            'user-2',
            const MessagePatch(status: .sent),
          ),
        ).called(1);

        expect(startedConversationIds, ['conversation-1']);
        expect(startedSubscriptionMessageIds, ['assistant-1']);
        expect(removedMessageIds, ['assistant-1']);
        expect(removedConversationIds, ['conversation-1']);
      },
    );

    test(
      'stops before the first chunk without creating an assistant error',
      () async {
        final controller = StreamController<ChatResult<ChatMessage>>();
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) => controller.stream);

        final future = usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(
            origin: .userMessage,
            ackMessageIds: ['user-1'],
          ),
        );
        await Future<void>.delayed(.zero);

        agentCancellationRuntime.requestStop('conversation-1');

        final result = await future;
        final _ = await controller.close();

        expect(result.hasToolCalls, isFalse);
        final _ = verifyNever(() => messageRepository.createMessage(any()));
        verify(
          () => messageRepository.patchMessage(
            'user-1',
            const MessagePatch(status: .sent),
          ),
        ).called(1);
        final _ = verifyNever(
          () => messageRepository.patchMessage(
            'assistant-1',
            const MessagePatch(status: .error),
          ),
        );
      },
    );

    test(
      'preserves partial assistant text as sent when stopped during stream',
      () async {
        final controller = StreamController<ChatResult<ChatMessage>>();
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) => controller.stream);

        final future = usecase.call(conversationId: 'conversation-1');
        controller.add(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Partial answer'),
            finishReason: .stop,
            usage: const LanguageModelUsage(),
          ),
        );

        while (startedSubscriptionMessageIds.isEmpty) {
          await Future<void>.delayed(.zero);
        }
        agentCancellationRuntime.requestStop('conversation-1');

        final result = await future;
        final _ = await controller.close();

        expect(result.messageId, 'assistant-1');
        expect(result.hasToolCalls, isFalse);
        final patches = verify(
          () => messageRepository.patchMessage('assistant-1', captureAny()),
        ).captured.cast<MessagePatch>();
        expect(
          patches.any(
            (patch) =>
                patch.content == 'Partial answer' &&
                patch.status == MessageStatus.sent,
          ),
          isTrue,
        );
      },
    );

    test('marks streamed pending tool calls as stopped when stopped', () async {
      final controller = StreamController<ChatResult<ChatMessage>>();
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => controller.stream);

      final future = usecase.call(conversationId: 'conversation-1');
      controller.add(
        ChatResult<ChatMessage>(
          output: ChatMessage.model(
            '',
            parts: [
              ToolRequestPart(
                toolRequest: .new(
                  ref: 'tool-1',
                  name: 'calculator',
                  input: const {'input': '2+2'},
                ),
              ),
            ],
          ),
          finishReason: .toolCalls,
          usage: const LanguageModelUsage(),
        ),
      );

      while (startedSubscriptionMessageIds.isEmpty) {
        await Future<void>.delayed(.zero);
      }
      agentCancellationRuntime.requestStop('conversation-1');

      final result = await future;
      final _ = await controller.close();

      expect(result.hasToolCalls, isFalse);
      final patches = verify(
        () => messageRepository.patchMessage('assistant-1', captureAny()),
      ).captured.cast<MessagePatch>();
      final stoppedPatch = patches.lastWhere(
        (patch) => patch.status == MessageStatus.sent,
      );
      expect(
        stoppedPatch.metadata?.toolCalls.single.resultStatus,
        ToolCallResultStatus.stoppedByUser,
      );
    });

    test(
      'waits for in-flight chunk persistence before completing stop',
      () async {
        final controller = StreamController<ChatResult<ChatMessage>>();
        final createStarted = Completer<void>();
        final createCompleter = Completer<MessageEntity>();
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) => controller.stream);
        when(() => messageRepository.createMessage(any())).thenAnswer((_) {
          if (!createStarted.isCompleted) {
            createStarted.complete();
          }

          return createCompleter.future;
        });

        final future = usecase.call(conversationId: 'conversation-1');
        controller.add(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Partial answer'),
            finishReason: .stop,
            usage: const LanguageModelUsage(),
          ),
        );
        await createStarted.future;

        var didComplete = false;
        Future<void> markComplete() async {
          final _ = await future;
          didComplete = true;
        }

        unawaited(markComplete());
        agentCancellationRuntime.requestStop('conversation-1');
        await Future<void>.delayed(.zero);

        expect(didComplete, isFalse);

        createCompleter.complete(_unfinishedAssistantMessage);
        final result = await future;
        final _ = await controller.close();

        expect(result.messageId, 'assistant-1');
        final patches = verify(
          () => messageRepository.patchMessage('assistant-1', captureAny()),
        ).captured.cast<MessagePatch>();
        expect(
          patches.any(
            (patch) =>
                patch.content == 'Partial answer' &&
                patch.status == MessageStatus.sent,
          ),
          isTrue,
        );
      },
    );

    test('allows empty stream after tool resume', () async {
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => _conversation);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _model);
      when(
        () => loadConversationToolSpecsUsecase(
          conversationId: 'conversation-1',
          workspaceId: 'workspace-1',
        ),
      ).thenAnswer((_) async => []);
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => const Stream.empty());

      final result = await usecase.call(
        conversationId: 'conversation-1',
        context: const AgentIterationContext(origin: .toolResume),
      );

      expect(result.messageId, isEmpty);
      expect(result.hasToolCalls, isFalse);
    });
  });

  group('ContinueAgentService error paths', () {
    var chatbotService = MockChatbotService();
    var messageRepository = MockMessageRepository();
    var workspaceModelSelectionsRepository =
        MockWorkspaceModelSelectionRepository();
    var conversationRepository = MockConversationRepository();
    var loadConversationToolSpecsUsecase =
        MockLoadConversationToolSpecsUsecase();
    var monitoringService = MockMonitoringService();
    var apiModelRepository = MockApiModelRepository();
    var selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
    var agentCancellationRuntime = AgentCancellationRuntime()
      ..start('conversation-1');
    var usecase = ContinueAgentService(
      chatbotService: chatbotService,
      messageRepository: messageRepository,
      agentContinuationProvider: _appAgentContinuationAdapter(
        conversationRepository: conversationRepository,
        messageRepository: messageRepository,
        workspaceModelSelectionsRepository: workspaceModelSelectionsRepository,
        apiModelRepository: apiModelRepository,
        selectPromptMessagesUsecase: selectPromptMessagesUsecase,
        loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
        buildSkillContextMessagesUsecase:
            const _FakeBuildSkillContextMessagesService([]),
      ),
      messagesStreamingRuntime: .new(
        startSubscription: (_, _) {
          final _ = Object();
        },
        updateResult: (_, _) {
          final _ = Object();
        },
        remove: (_) {
          return Future<void>.value();
        },
      ),
      conversationStreamingRuntime: .new(
        start: (_) {
          final _ = Object();
        },
        isStreaming: (_) => false,
        remove: (_) {
          final _ = Object();
        },
      ),
      agentCancellationRuntime: agentCancellationRuntime,
      monitoringService: monitoringService,
    );

    setUp(() {
      chatbotService = MockChatbotService();
      messageRepository = MockMessageRepository();
      workspaceModelSelectionsRepository =
          MockWorkspaceModelSelectionRepository();
      conversationRepository = MockConversationRepository();
      loadConversationToolSpecsUsecase = MockLoadConversationToolSpecsUsecase();
      monitoringService = MockMonitoringService();
      apiModelRepository = MockApiModelRepository();
      selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
      agentCancellationRuntime = AgentCancellationRuntime()
        ..start('conversation-1');

      usecase = ContinueAgentService(
        chatbotService: chatbotService,
        messageRepository: messageRepository,
        agentContinuationProvider: _appAgentContinuationAdapter(
          conversationRepository: conversationRepository,
          messageRepository: messageRepository,
          workspaceModelSelectionsRepository:
              workspaceModelSelectionsRepository,
          apiModelRepository: apiModelRepository,
          selectPromptMessagesUsecase: selectPromptMessagesUsecase,
          loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
          buildSkillContextMessagesUsecase:
              const _FakeBuildSkillContextMessagesService([]),
        ),
        messagesStreamingRuntime: .new(
          startSubscription: (_, _) {
            final _ = Object();
          },
          updateResult: (_, _) {
            final _ = Object();
          },
          remove: (_) {
            return Future<void>.value();
          },
        ),
        conversationStreamingRuntime: .new(
          start: (_) {
            final _ = Object();
          },
          isStreaming: (_) => false,
          remove: (_) {
            final _ = Object();
          },
        ),
        agentCancellationRuntime: agentCancellationRuntime,
        monitoringService: monitoringService,
      );

      when(() => selectPromptMessagesUsecase.call('conversation-1'))
          .thenAnswer((_) async => [_userMessage]);
      when(
        () => messageRepository.getTranscriptMessagesByConversation(
          'conversation-1',
        ),
      ).thenAnswer((_) async => [_userMessage]);
      when(() => messageRepository.getMessagesByStatus(any(), .error))
          .thenAnswer((_) async => []);
    });

    test('throws when conversation not found', () {
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => null);

      expect(
        usecase.call(conversationId: 'conversation-1'),
        throwsA(isA<Exception>()),
      );
    });

    test('throws when conversation has no model id', () {
      final noModelConversation = ConversationEntity(
        id: 'conversation-1',
        title: 'No Model',
        workspaceId: 'workspace-1',
        isPinned: false,
        createdAt: .new(2025),
        updatedAt: .new(2025),
      );
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => noModelConversation);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => []);

      expect(
        usecase.call(conversationId: 'conversation-1'),
        throwsA(isA<Exception>()),
      );
    });

    test('throws when model not found', () {
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => _conversation);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => []);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => null);

      expect(
        usecase.call(conversationId: 'conversation-1'),
        throwsA(isA<Exception>()),
      );
    });

    test(
      'stops on unsupported transcript context before provider execution',
      () async {
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => _conversation);
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => _model);
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => const []);
        final unsupported = _userMessage.copyWith(
          id: 'context-1',
          content: '{"version":3,"prompt":"PRIVATE PROMPT"}',
          messageType: .system,
          isUser: false,
          metadata: const MessageMetadataEntity(
            modelMetadata: {
              MessageMetadataEntity.agentTranscriptContextMetadataKey: true,
            },
          ),
        );
        when(
          () => messageRepository.getTranscriptMessagesByConversation(
            'conversation-1',
          ),
        ).thenAnswer((_) async => [_userMessage, unsupported]);

        await expectLater(
          usecase.call(conversationId: 'conversation-1'),
          throwsA(isA<UnsupportedTranscriptVersionException>()),
        );
        expect(
          () => verifyNever(
            () => chatbotService.sendMessage(
              any(),
              any(),
              options: any(named: 'options'),
            ),
          ),
          returnsNormally,
        );
      },
    );

    test('logs and rethrows when stream errors before any chunk', () async {
      final records = <LogRecord>[];
      final subscription = Logger.root.onRecord.listen(records.add);
      addTearDown(subscription.cancel);
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => _conversation);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => []);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _model);
      when(
        () => loadConversationToolSpecsUsecase.call(
          conversationId: 'conversation-1',
          workspaceId: 'workspace-1',
        ),
      ).thenAnswer((_) async => const []);
      when(() => messageRepository.createMessage(any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(() => messageRepository.patchMessage(any(), any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => Stream.error(StateError('model error')));

      try {
        final _ = await usecase.call(conversationId: 'conversation-1');
        fail('Should have thrown');
        // ignore: avoid_catching_errors - Required to assert propagated StateError.
      } on StateError {
        final created = verify(
          () => messageRepository.createMessage(captureAny()),
        ).captured.cast<MessageToCreate>();
        expect(created, hasLength(1));
        final metadata = MessageMetadataEntity.fromJsonString(
          created.single.metadata,
        );
        expect(metadata?.modelMetadata['providerError'], isTrue);
        final recovery = metadata?.modelMetadata['providerRecovery'] as Map?;
        expect(recovery?['classification'], 'unknown');
        verify(
          () => messageRepository.patchMessage(
            'assistant-1',
            const MessagePatch(status: .error),
          ),
        ).called(1);
      }

      verify(
        () => monitoringService.trackError(
          'Error in continue agent stream',
          error: any(named: 'error'),
          stackTrace: any(named: 'stackTrace'),
        ),
      ).called(1);
      expect(
        records,
        contains(
          isA<LogRecord>()
              .having(
                (record) => record.loggerName,
                'logger name',
                'continue_agent_service',
              )
              .having((record) => record.level, 'level', Level.SEVERE)
              .having(
                (record) => record.message,
                'message',
                'Generation stream failed',
              ),
        ),
      );
    });

    for (final hasInitialChunk in [false, true]) {
      for (final hasDetails in [false, true]) {
        test(
          'persists safe provider detail when stream fails '
          '${hasInitialChunk ? 'after a chunk' : 'before a chunk'} '
          '${hasDetails ? 'with details' : 'with message fallback'}',
          () async {
            final inlineError = _unfinishedAssistantMessage.copyWith(
              id: 'provider-error',
              messageType: .system,
              status: .sending,
            );
            when(
              () =>
                  conversationRepository.getConversationById('conversation-1'),
            ).thenAnswer((_) async => _conversation);
            when(
              () =>
                  messageRepository.getMessagesByConversation('conversation-1'),
            ).thenAnswer((_) async => []);
            when(
              () => workspaceModelSelectionsRepository
                  .getWorkspaceModelSelectionById('model-1'),
            ).thenAnswer((_) async => _model);
            when(
              () => loadConversationToolSpecsUsecase.call(
                conversationId: 'conversation-1',
                workspaceId: 'workspace-1',
              ),
            ).thenAnswer((_) async => const []);
            when(() => messageRepository.createMessage(any()))
                .thenAnswer((_) async => inlineError);
            when(() => messageRepository.patchMessage(any(), any()))
                .thenAnswer((_) async => inlineError);
            when(
              () => chatbotService.sendMessage(
                _model,
                any(),
                options: any(named: 'options'),
              ),
            ).thenAnswer((_) async* {
              if (hasInitialChunk) {
                yield ChatResult<ChatMessage>(
                  output: ChatMessage.model('Partial answer'),
                  finishReason: .stop,
                  usage: const LanguageModelUsage(),
                );
              }
              throw GenkitException(
                'Provider rejected request. Bearer bearer-secret',
                details: hasDetails
                    ? 'Quota exceeded. Bearer bearer-secret; sk-live-secret'
                    : null,
              );
            });

            await expectLater(
              usecase.call(conversationId: 'conversation-1'),
              throwsA(isA<GenkitException>()),
            );

            final created = verify(
              () => messageRepository.createMessage(captureAny()),
            ).captured.cast<MessageToCreate>();
            expect(
              created.where((message) => message.messageType == .system),
              hasLength(1),
            );
            expect(
              created.last.content,
              hasDetails
                  ? 'Quota exceeded. [REDACTED]; [REDACTED]'
                  : 'Provider rejected request. [REDACTED]',
            );
          },
        );
      }
    }

    test('keeps the previous inline error when a retry fails', () async {
      final errorMessage = MessageEntity(
        id: 'system-error-1',
        conversationId: 'conversation-1',
        content: 'The provider rejected this request for an unknown reason.',
        messageType: .system,
        isUser: false,
        status: .sending,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        metadata: const MessageMetadataEntity(
          modelMetadata: {'providerError': true},
        ),
      );
      final previousError = errorMessage.copyWith(
        id: 'previous-system-error-1',
        status: .error,
      );
      final previousUserError = _userMessage.copyWith(
        id: 'previous-user-error-1',
        status: .error,
      );
      var persistedUserMessage = previousUserError;
      final userMessagePatches = <MessagePatch>[];
      when(() => conversationRepository.getConversationById('conversation-1'))
          .thenAnswer((_) async => _conversation);
      when(
        () => messageRepository.getMessagesByStatus('conversation-1', .error),
      ).thenAnswer((_) async => [previousUserError, previousError]);
      when(() => messageRepository.getMessageById(previousUserError.id))
          .thenAnswer((_) async => persistedUserMessage);
      when(() => messageRepository.deleteMessage(any()))
          .thenAnswer((_) async => true);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => []);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _model);
      when(
        () => loadConversationToolSpecsUsecase.call(
          conversationId: 'conversation-1',
          workspaceId: 'workspace-1',
        ),
      ).thenAnswer((_) async => const []);
      when(() => messageRepository.createMessage(any())).thenAnswer((
        invocation,
      ) {
        final message = invocation.positionalArguments.first as MessageToCreate;

        return Future.syncValue(
          message.messageType == MessageType.system
              ? errorMessage
              : _unfinishedAssistantMessage,
        );
      });
      when(() => messageRepository.patchMessage(any(), any()))
          .thenAnswer((invocation) async {
            final messageId = invocation.positionalArguments.first as String;
            final patch = invocation.positionalArguments[1] as MessagePatch;
            if (messageId != previousUserError.id) return errorMessage;

            userMessagePatches.add(patch);
            final isRetryReset =
                persistedUserMessage.status == .error &&
                patch.status == .sending &&
                patch.content == null &&
                patch.metadata == null;
            final changesTerminalUserMessage =
                persistedUserMessage.status == .error &&
                (patch.content != null ||
                    patch.metadata != null ||
                    (patch.status != null &&
                        patch.status != persistedUserMessage.status));
            if (changesTerminalUserMessage && !isRetryReset) {
              throw const MessageValidationException(
                'Terminal message is immutable',
              );
            }

            return persistedUserMessage = persistedUserMessage.copyWith(
              content: patch.content ?? persistedUserMessage.content,
              metadata: patch.metadata ?? persistedUserMessage.metadata,
              status: patch.status ?? persistedUserMessage.status,
            );
          });
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.error(
          GenkitException(
            'OpenRouter provider request failed.',
            details: jsonEncode({
              'headers': {
                'x-api-key': 'fixture-provider-credential',
                'Authorization': 'Basic fixture-auth-secret',
              },
              'reason': 'The provider rejected this request.',
            }),
          ),
        ),
      );

      await expectLater(
        usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(origin: .manualContinue),
        ),
        throwsA(isA<GenkitException>()),
      );

      final created = verify(
        () => messageRepository.createMessage(captureAny()),
      ).captured.cast<MessageToCreate>();
      expect(created, hasLength(1));
      expect(created.single.conversationId, 'conversation-1');
      expect(
        created.single.content,
        jsonEncode({
          'headers': {'x-api-key': '[REDACTED]', 'Authorization': '[REDACTED]'},
          'reason': 'The provider rejected this request.',
        }),
      );
      expect(created.single.messageType, MessageType.system);
      expect(created.single.isUser, isFalse);
      expect(created.single.status, MessageStatus.sending);
      expect(created.single.metadata, isNotNull);
      expect(
        MessageMetadataEntity.fromJsonString(created.single.metadata)
            ?.modelMetadata['providerError'],
        isTrue,
      );
      final recovery =
          MessageMetadataEntity.fromJsonString(created.single.metadata)
                  ?.modelMetadata['providerRecovery']
              as Map?;
      expect(recovery?['classification'], 'unknown');
      verify(
        () => messageRepository.patchMessage(
          'system-error-1',
          const MessagePatch(status: .error),
        ),
      ).called(1);
      verify(
        () => messageRepository.patchMessage(
          'previous-user-error-1',
          const MessagePatch(status: .sending),
        ),
      ).called(1);
      expect(userMessagePatches, hasLength(2));
      expect(
        userMessagePatches.firstOrNull,
        const MessagePatch(status: .sending),
      );
      expect(userMessagePatches.last.status, MessageStatus.error);
      expect(
        userMessagePatches.last.metadata?.modelMetadata['providerRecovery'],
        {
          'classification': 'unknown',
          'retryable': false,
          'providerStatus': 'INTERNAL',
        },
      );
      expect(persistedUserMessage.status, MessageStatus.error);
      expect(persistedUserMessage.content, previousUserError.content);
      expect(
        persistedUserMessage.metadata?.modelMetadata['providerRecovery'],
        userMessagePatches.last.metadata?.modelMetadata['providerRecovery'],
      );
      final _ = verifyNever(
        () => messageRepository.deleteMessage('previous-system-error-1'),
      );
    });

    test('blocks manual continue for non-retryable provider errors', () async {
      final failedUserMessage = _userMessage.copyWith(
        status: .error,
        metadata: const MessageMetadataEntity(
          modelMetadata: {
            'providerError': true,
            'providerRecovery': {
              'classification': 'authentication',
              'retryable': false,
            },
          },
        ),
      );
      when(
        () => messageRepository.getMessagesByStatus('conversation-1', .error),
      ).thenAnswer((_) async => [failedUserMessage]);
      when(() => messageRepository.getMessagesByConversation('conversation-1'))
          .thenAnswer((_) async => [failedUserMessage]);

      await expectLater(
        usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(origin: .manualContinue),
        ),
        throwsA(isA<StateError>()),
      );

      final _ = verifyNever(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      );
    });

    test(
      'does not let an older non-retryable provider error block a newer turn',
      () async {
        final olderFailure = _userMessage.copyWith(
          id: 'older-user-message',
          status: .error,
          createdAt: .utc(2025),
          metadata: const MessageMetadataEntity(
            modelMetadata: {
              'providerError': true,
              'providerRecovery': {
                'classification': 'authentication',
                'retryable': false,
              },
            },
          ),
        );
        final latestUserMessage = _userMessage.copyWith(
          id: 'latest-user-message',
          status: .sent,
          createdAt: .utc(2026),
        );
        when(
          () => messageRepository.getMessagesByConversation('conversation-1'),
        ).thenAnswer((_) async => [olderFailure, latestUserMessage]);
        when(
          () => messageRepository.getMessagesByStatus('conversation-1', .error),
        ).thenAnswer((_) async => [olderFailure]);
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Continued'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ),
        );
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => _conversation);
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => _model);
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => const []);
        when(() => selectPromptMessagesUsecase.call('conversation-1'))
            .thenAnswer((_) async => [latestUserMessage]);
        when(() => messageRepository.createMessage(any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);
        when(() => messageRepository.patchMessage(any(), any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);

        final result = await usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(origin: .manualContinue),
        );

        expect(result.messageId, 'assistant-1');
        verify(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).called(1);
      },
    );

    test(
      'clears the previous inline error only after retry succeeds',
      () async {
        final previousError = MessageEntity(
          id: 'previous-system-error-1',
          conversationId: 'conversation-1',
          content: LocaleKeys
              .chats_screens_chat_conversation_generation_credits_error,
          messageType: .system,
          isUser: false,
          status: .error,
          createdAt: .new(2025),
          updatedAt: .new(2025),
        );
        final previousUserError = _userMessage.copyWith(
          id: 'previous-user-error-1',
          status: .error,
        );
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => _conversation);
        when(
          () => messageRepository.getMessagesByStatus('conversation-1', .error),
        ).thenAnswer(
          (_) async => [
            previousUserError,
            previousError,
            previousError.copyWith(id: 'user-system', isUser: true),
          ],
        );
        when(() => messageRepository.deleteMessage(any()))
            .thenAnswer((_) async => true);
        when(
          () => messageRepository.getMessagesByConversation('conversation-1'),
        ).thenAnswer((_) async => []);
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => _model);
        when(
          () => loadConversationToolSpecsUsecase.call(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => const []);
        when(() => messageRepository.createMessage(any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);
        when(() => messageRepository.patchMessage(any(), any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Done'),
              finishReason: .stop,
              usage: const LanguageModelUsage(),
            ),
          ),
        );

        final result = await usecase.call(
          conversationId: 'conversation-1',
          context: const AgentIterationContext(origin: .manualContinue),
        );

        expect(result.messageId, 'assistant-1');
        verify(
          () => messageRepository.patchMessage(
            'previous-user-error-1',
            const MessagePatch(status: .sending),
          ),
        ).called(1);
        verify(
          () => messageRepository.patchMessage(
            'previous-user-error-1',
            const MessagePatch(status: .sent),
          ),
        ).called(1);
        verify(() => messageRepository.deleteMessage('previous-system-error-1'))
            .called(1);
        final _ = verifyNever(
          () => messageRepository.deleteMessage('user-system'),
        );
      },
    );

    test(
      'throws StateError when stream completes empty without cancellation',
      () async {
        when(() => conversationRepository.getConversationById('conversation-1'))
            .thenAnswer((_) async => _conversation);
        when(
          () => workspaceModelSelectionsRepository
              .getWorkspaceModelSelectionById('model-1'),
        ).thenAnswer((_) async => _model);
        when(
          () => loadConversationToolSpecsUsecase(
            conversationId: 'conversation-1',
            workspaceId: 'workspace-1',
          ),
        ).thenAnswer((_) async => []);
        when(() => messageRepository.createMessage(any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);
        when(() => messageRepository.patchMessage(any(), any()))
            .thenAnswer((_) async => _unfinishedAssistantMessage);
        when(
          () => chatbotService.sendMessage(
            _model,
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) => const Stream.empty());

        await expectLater(
          usecase.call(conversationId: 'conversation-1'),
          throwsA(
            predicate<StateError>((e) => '$e'.contains('without any result')),
          ),
        );
      },
    );
  });

  group('ContinueAgentService prompt selection', () {
    var chatbotService = MockChatbotService();
    var messageRepository = MockMessageRepository();
    var workspaceModelSelectionsRepository =
        MockWorkspaceModelSelectionRepository();
    var conversationRepository = MockConversationRepository();
    var loadConversationToolSpecsUsecase =
        MockLoadConversationToolSpecsUsecase();
    var monitoringService = MockMonitoringService();
    var apiModelRepository = MockApiModelRepository();
    var selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
    var agentCancellationRuntime = AgentCancellationRuntime()
      ..start('conversation-1');
    var usecase = ContinueAgentService(
      chatbotService: chatbotService,
      messageRepository: messageRepository,
      agentContinuationProvider: _appAgentContinuationAdapter(
        conversationRepository: conversationRepository,
        messageRepository: messageRepository,
        workspaceModelSelectionsRepository: workspaceModelSelectionsRepository,
        apiModelRepository: apiModelRepository,
        selectPromptMessagesUsecase: selectPromptMessagesUsecase,
        loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
        buildSkillContextMessagesUsecase:
            const _FakeBuildSkillContextMessagesService([]),
      ),
      messagesStreamingRuntime: .new(
        startSubscription: (_, _) {
          final _ = Object();
        },
        updateResult: (_, _) {
          final _ = Object();
        },
        remove: (_) {
          return Future<void>.value();
        },
      ),
      conversationStreamingRuntime: .new(
        start: (_) {
          final _ = Object();
        },
        isStreaming: (_) => false,
        remove: (_) {
          final _ = Object();
        },
      ),
      agentCancellationRuntime: agentCancellationRuntime,
      monitoringService: monitoringService,
    );

    setUp(() {
      chatbotService = MockChatbotService();
      messageRepository = MockMessageRepository();
      workspaceModelSelectionsRepository =
          MockWorkspaceModelSelectionRepository();
      conversationRepository = MockConversationRepository();
      loadConversationToolSpecsUsecase = MockLoadConversationToolSpecsUsecase();
      monitoringService = MockMonitoringService();
      apiModelRepository = MockApiModelRepository();
      selectPromptMessagesUsecase = MockSelectPromptMessagesUsecase();
      agentCancellationRuntime = AgentCancellationRuntime()
        ..start('conversation-1');

      usecase = ContinueAgentService(
        chatbotService: chatbotService,
        messageRepository: messageRepository,
        agentContinuationProvider: _appAgentContinuationAdapter(
          conversationRepository: conversationRepository,
          messageRepository: messageRepository,
          workspaceModelSelectionsRepository:
              workspaceModelSelectionsRepository,
          apiModelRepository: apiModelRepository,
          selectPromptMessagesUsecase: selectPromptMessagesUsecase,
          loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
          buildSkillContextMessagesUsecase:
              const _FakeBuildSkillContextMessagesService([]),
        ),
        messagesStreamingRuntime: .new(
          startSubscription: (_, _) {
            final _ = Object();
          },
          updateResult: (_, _) {
            final _ = Object();
          },
          remove: (_) {
            return Future<void>.value();
          },
        ),
        conversationStreamingRuntime: .new(
          start: (_) {
            final _ = Object();
          },
          isStreaming: (_) => false,
          remove: (_) {
            final _ = Object();
          },
        ),
        agentCancellationRuntime: agentCancellationRuntime,
        monitoringService: monitoringService,
      );

      when(() => conversationRepository.getConversationById(any()))
          .thenAnswer((_) async => _conversation);
      when(
        () => workspaceModelSelectionsRepository.getWorkspaceModelSelectionById(
          any(),
        ),
      ).thenAnswer((_) async => _model);
      when(
        () => loadConversationToolSpecsUsecase.call(
          conversationId: any(named: 'conversationId'),
          workspaceId: any(named: 'workspaceId'),
        ),
      ).thenAnswer((_) async => const []);
      when(() => selectPromptMessagesUsecase.call(any()))
          .thenAnswer((_) async => [_userMessage]);
      when(() => messageRepository.createMessage(any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(() => messageRepository.patchMessage(any(), any()))
          .thenAnswer((_) async => _unfinishedAssistantMessage);
      when(() => messageRepository.getMessagesByConversation(any()))
          .thenAnswer((_) async => [_userMessage]);
      when(() => messageRepository.getTranscriptMessagesByConversation(any()))
          .thenAnswer((_) async => [_userMessage]);
      when(() => messageRepository.getMessagesByStatus(any(), .error))
          .thenAnswer((_) async => []);
    });

    test('uses selectPromptMessages for prompt construction', () async {
      when(() => selectPromptMessagesUsecase.call(any()))
          .thenAnswer((_) async => [_userMessage]);
      when(
        () => chatbotService.sendMessage(
          _model,
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable([
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Done'),
            finishReason: .stop,
            usage: const LanguageModelUsage(),
          ),
        ]),
      );

      final _ = await usecase.call(conversationId: 'conversation-1');

      expect(
        () =>
            verify(() => selectPromptMessagesUsecase.call('conversation-1'))
                .called(1),
        returnsNormally,
      );
      expect(
        () => verifyNever(
          () => messageRepository.getMessagesByConversation('conversation-1'),
        ),
        returnsNormally,
      );
    });
  });
}

final _conversation = ConversationEntity(
  id: 'conversation-1',
  title: 'Conversation 1',
  workspaceId: 'workspace-1',
  isPinned: false,
  createdAt: .new(2025),
  updatedAt: .new(2025),
  modelId: 'model-1',
);

final _userMessage = MessageEntity(
  id: 'user-1',
  conversationId: 'conversation-1',
  content: 'What is 2 + 2?',
  messageType: .text,
  isUser: true,
  status: .sent,
  createdAt: .new(2025),
  updatedAt: .new(2025),
);

final _unfinishedAssistantMessage = MessageEntity(
  id: 'assistant-1',
  conversationId: 'conversation-1',
  content: 'Working',
  messageType: .text,
  isUser: false,
  status: .unfinished,
  createdAt: .new(2025),
  updatedAt: .new(2025),
);

const _skillContextXml =
    '<skill><name>Skills Manager</name><content>Manage skills.</content></skill>';

AppAgentContinuationAdapter _appAgentContinuationAdapter({
  required MockConversationRepository conversationRepository,
  required MockMessageRepository messageRepository,
  required MockWorkspaceModelSelectionRepository
  workspaceModelSelectionsRepository,
  required MockApiModelRepository apiModelRepository,
  required MockSelectPromptMessagesUsecase selectPromptMessagesUsecase,
  required MockLoadConversationToolSpecsUsecase
  loadConversationToolSpecsUsecase,
  required BuildSkillContextMessagesService buildSkillContextMessagesUsecase,
}) {
  return AppAgentContinuationAdapter(
    conversationRepository: conversationRepository,
    messageRepository: messageRepository,
    modelSelectionStore: (_) async => workspaceModelSelectionsRepository,
    apiModelRepository: apiModelRepository,
    selectPromptMessagesUsecase: selectPromptMessagesUsecase,
    buildSkillContextMessagesUsecase: buildSkillContextMessagesUsecase,
    loadApprovalStates: ({
      required conversationId,
      required workspaceId,
    }) async => const {},
    loadConversationToolSpecsUsecase: loadConversationToolSpecsUsecase,
  );
}

final _model = WorkspaceModelSelectionWithConnectionEntity(
  workspaceModelSelection: .new(
    id: 'model-1',
    modelId: 'gpt-4',
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
    modelConnectionId: 'credential-1',
  ),
  modelConnection: .new(
    id: 'credential-1',
    name: 'Main credential',
    modelId: 'model-1',
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
    workspaceId: 'workspace-1',
    hasKey: true,
  ),
  modelsProvider: const ApiModelProviderEntity(
    id: 'provider-1',
    name: 'OpenAI',
    type: .openai,
  ),
);

class _QueuedBuildSkillContextMessagesService(
  final List<List<ChatMessage>> responses,
) implements BuildSkillContextMessagesService {
  int calls = 0;

  @override
  Future<List<ChatMessage>> call({
    required String conversationId,
    required String workspaceId,
    String? languageCode,
  }) async => responses[calls++];
}

class const _FakeBuildSkillContextMessagesService(
  final List<ChatMessage> messages,
) implements BuildSkillContextMessagesService {
  @override
  Future<List<ChatMessage>> call({
    required String conversationId,
    required String workspaceId,
    String? languageCode,
  }) async {
    return messages;
  }
}
