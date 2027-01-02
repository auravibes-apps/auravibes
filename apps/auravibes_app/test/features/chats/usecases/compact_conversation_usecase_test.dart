// Required: Existing test and UI helpers keep compact return flow.

import 'dart:async';

import 'package:auravibes_app/data/repositories/conversation_repository.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/data/repositories/model_usage_repository.dart';
import 'package:auravibes_app/data/repositories/workspace_model_selection_repository.dart';
import 'package:auravibes_app/domain/entities/compaction_settings.dart';
import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/model_usage_record.dart';
import 'package:auravibes_app/domain/entities/model_usage_record_input.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/enums/message_type.dart';
import 'package:auravibes_app/domain/exceptions/compaction_exception.dart';
import 'package:auravibes_app/features/chats/providers/chatbot_service_provider.dart';
import 'package:auravibes_app/features/chats/providers/compaction_execution_runtime.dart';
import 'package:auravibes_app/features/chats/providers/conversation_repository_provider.dart';
import 'package:auravibes_app/features/chats/providers/model_usage_provider.dart';
import 'package:auravibes_app/features/chats/services/chatbot/build_prompt_chat_messages.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/chats/usecases/compact_conversation_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/record_model_usage_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/select_compaction_range_usecase.dart';
import 'package:auravibes_app/features/models/providers/model_connection_repositories_providers.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    hide BuildPromptChatMessages;
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import 'compaction_context_fixture.dart';

class MockMessageRepository extends Mock implements MessageRepository;

class MockConversationRepository extends Mock implements ConversationRepository;

class MockWorkspaceModelSelectionRepository extends Mock
    implements WorkspaceModelSelectionRepository {
  @override
  Future<WorkspaceModelSelectionWithConnectionEntity?> getById(String id) =>
      getWorkspaceModelSelectionById(id);
}

class MockChatbotService extends Mock implements ChatbotService;

class MockModelUsageRepository extends Mock implements ModelUsageRepository;

class FakeModelSelectionConnection extends Fake
    implements WorkspaceModelSelectionWithConnectionEntity;

class FakeMessageToCreate extends Fake implements MessageToCreate;

class FakeConversationPatch extends Fake implements ConversationPatch;

class FakeMessagePatch extends Fake implements MessagePatch;

class _CompactConversationFixture {
  MockMessageRepository? _mockMessageRepo;
  MockConversationRepository? _mockConversationRepo;
  MockWorkspaceModelSelectionRepository? _mockModelSelectionRepo;
  MockChatbotService? _mockChatbotService;
  MockModelUsageRepository? _mockModelUsageRepository;
  RecordModelUsageUsecase? _recordModelUsageUsecase;
  ProviderContainer? _container;
  CompactConversationUsecase? _usecase;

  MockMessageRepository get mockMessageRepo =>
      _mockMessageRepo ?? fail('mockMessageRepo not initialized');

  MockConversationRepository get mockConversationRepo =>
      _mockConversationRepo ?? fail('mockConversationRepo not initialized');

  MockWorkspaceModelSelectionRepository get mockModelSelectionRepo =>
      _mockModelSelectionRepo ?? fail('mockModelSelectionRepo not initialized');

  MockChatbotService get mockChatbotService =>
      _mockChatbotService ?? fail('mockChatbotService not initialized');

  MockModelUsageRepository get mockModelUsageRepository =>
      _mockModelUsageRepository ??
      fail('mockModelUsageRepository not initialized');

  RecordModelUsageUsecase get recordModelUsageUsecase =>
      _recordModelUsageUsecase ??
      fail('recordModelUsageUsecase not initialized');

  CompactConversationUsecase get usecase =>
      _usecase ?? fail('usecase not initialized');

  void reset() {
    _mockMessageRepo = .new();
    _mockConversationRepo = .new();
    _mockModelSelectionRepo = .new();
    _mockChatbotService = .new();
    _mockModelUsageRepository = .new();
    _recordModelUsageUsecase = .new(
      repository: mockModelUsageRepository,
      getModel: (_, _) async => null,
    );
    final container = ProviderContainer();
    _container = container;
    final compactionExecution = container.read(
      compactionExecutionRuntimeProvider,
    );
    _usecase = .new(
      compactionExecution: compactionExecution,
      messageRepository: mockMessageRepo,
      conversationRepository: mockConversationRepo,
      modelSelectionStore: (_) async => mockModelSelectionRepo,
      chatbotService: mockChatbotService,
      recordModelUsageUsecase: recordModelUsageUsecase,
      selectCompactionRangeUsecase: const SelectCompactionRangeUsecase(),
    );

    when(() => mockMessageRepo.createMessage(any()))
        .thenAnswer((invocation) async {
          final msg = invocation.positionalArguments.first as MessageToCreate;

          return MessageEntity(
            id: 'created-${DateTime.now().microsecondsSinceEpoch}',
            conversationId: msg.conversationId,
            content: msg.content,
            messageType: msg.messageType,
            isUser: msg.isUser,
            status: .sending,
            createdAt: .new(2026),
            updatedAt: .new(2026),
            metadata: .fromJsonString(msg.metadata),
          );
        });
    when(() => mockMessageRepo.patchMessage(any(), any()))
        .thenAnswer((invocation) async {
          final id = invocation.positionalArguments.first as String;

          return MessageEntity(
            id: id,
            conversationId: 'conv-1',
            content: '',
            messageType: .system,
            isUser: false,
            status: .sent,
            createdAt: .new(2026),
            updatedAt: .new(2026),
          );
        });
    when(() => mockConversationRepo.patchConversation(any(), any()))
        .thenAnswer((invocation) async {
          final id = invocation.positionalArguments.first as String;

          return ConversationEntity(
            id: id,
            title: 'Test',
            workspaceId: 'ws-1',
            isPinned: false,
            createdAt: .new(2026),
            updatedAt: .new(2026),
          );
        });
    when(() => mockModelUsageRepository.recordRequest(any()))
        .thenAnswer((invocation) async {
          final input =
              invocation.positionalArguments.single as ModelUsageRecordInput;

          return ModelUsageRecord(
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
  }

  void dispose() {
    _container?.dispose();
    _container = null;
    _mockMessageRepo = null;
    _mockConversationRepo = null;
    _mockModelSelectionRepo = null;
    _mockChatbotService = null;
    _mockModelUsageRepository = null;
    _recordModelUsageUsecase = null;
    _usecase = null;
  }
}

void main() {
  final fixture = _CompactConversationFixture();

  setUpAll(() {
    registerFallbackValue(const ChatbotMessageOptions());
    registerFallbackValue(FakeModelSelectionConnection());
    registerFallbackValue(FakeMessageToCreate());
    registerFallbackValue(FakeConversationPatch());
    registerFallbackValue(FakeMessagePatch());
    registerFallbackValue(
      const ModelUsageRecordInput(
        conversationId: '',
        providerId: '',
        modelId: '',
        requestKind: .compaction,
        outcome: .succeeded,
        usage: null,
        costStatus: .unknown,
      ),
    );
  });

  setUp(fixture.reset);

  tearDown(fixture.dispose);

  MessageEntity _makeMessage({
    String id = 'msg-1',
    String conversationId = 'conv-1',
    String content = 'Hello',
    bool isUser = true,
    MessageType messageType = MessageType.text,
    MessageStatus status = MessageStatus.sent,
    MessageMetadataEntity? metadata,
  }) {
    return MessageEntity(
      id: id,
      conversationId: conversationId,
      content: content,
      messageType: messageType,
      isUser: isUser,
      status: status,
      createdAt: .new(2026),
      updatedAt: .new(2026),
      metadata: metadata,
    );
  }

  for (final trigger in CompactionTrigger.values) {
    test(
      '$trigger compaction never writes the user-owned task brief',
      () async {
        final brief =
            '  Objetivo ${String.fromCharCode(0x1F3AF)}\nKeep the deadline.  ';
        final transcript = [
          _makeMessage(),
          _makeMessage(id: 'msg-2', isUser: false),
          _makeMessage(id: 'msg-3'),
          _makeMessage(id: 'msg-4', isUser: false),
        ];
        when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
            .thenAnswer((_) async => _makeConversation(taskBrief: brief));
        when(
          () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
            'model-1',
          ),
        ).thenAnswer((_) async => _makeModelSelection());
        when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
            .thenAnswer((_) async => transcript);
        List<ChatMessage>? summaryRequest;
        ChatbotMessageOptions? summaryOptions;
        when(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) {
          summaryRequest = List<ChatMessage>.of(
            invocation.positionalArguments[1] as List<ChatMessage>,
          );
          summaryOptions =
              invocation.namedArguments[#options] as ChatbotMessageOptions;

          return Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model(
                'Model-generated summary; leave saved brief alone.',
              ),
              usage: const LanguageModelUsage(),
            ),
          );
        });

        final result = await fixture.usecase(
          conversationId: 'conv-1',
          trigger: trigger,
        );

        expect(result.status, CompactionExecutionStatus.success);
        expect(
          summaryOptions?.interactive,
          trigger == CompactionTrigger.manual,
        );
        final patches = verify(
          () => fixture.mockConversationRepo.patchConversation(
            'conv-1',
            captureAny(),
          ),
        ).captured.cast<ConversationPatch>().toList();
        expect(patches, hasLength(1));
        expect(patches.single.activeCompactionCheckpointId, isNotNull);
        expect(patches.single.taskBrief, isNull);
        expect(patches.single.clearTaskBrief, isFalse);
        expect(summaryRequest, isNotEmpty);
        expect(
          summaryRequest?.every((message) => !message.content.contains(brief)),
          isTrue,
        );
        final writes = verify(
          () => fixture.mockMessageRepo.patchMessage(captureAny(), any()),
        ).captured.cast<String>();
        expect(
          writes.any((id) => transcript.any((message) => message.id == id)),
          isFalse,
        );
      },
    );
  }

  group('CompactConversationUsecase manual', () {
    test('provider wires runtime adapter dependency', () {
      final container = ProviderContainer(
        overrides: [
          messageRepositoryProvider.overrideWithValue(fixture.mockMessageRepo),
          conversationRepositoryProvider.overrideWithValue(
            fixture.mockConversationRepo,
          ),
          workspaceModelSelectionRepositoryProvider.overrideWithValue(
            fixture.mockModelSelectionRepo,
          ),
          chatbotServiceProvider.overrideWithValue(fixture.mockChatbotService),
          recordModelUsageUsecaseProvider.overrideWithValue(
            fixture.recordModelUsageUsecase,
          ),
          selectCompactionRangeUsecaseProvider.overrideWithValue(
            const SelectCompactionRangeUsecase(),
          ),
          workspaceSessionForRouteProvider('ws-1').overrideWithValue(
            const AsyncData(
              WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws-1')),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final usecase = container.read(
        compactConversationUsecaseProvider('ws-1'),
      );

      expect(usecase.compactionExecution, isA<CompactionExecutionRuntime>());
    });

    test('manual trigger succeeds below auto thresholds', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Manual summary'),
            usage: const LanguageModelUsage(),
          ),
        ),
      );

      final result = await fixture.usecase(
        conversationId: 'conv-1',
        trigger: CompactionTrigger.manual,
      );

      expect(result.status, CompactionExecutionStatus.success);
      expect(result.trigger, CompactionTrigger.manual);

      final usageInput =
          verify(
                () => fixture.mockModelUsageRepository.recordRequest(
                  captureAny(),
                ),
              ).captured.single
              as ModelUsageRecordInput;
      expect(usageInput.conversationId, 'conv-1');
      expect(usageInput.providerId, 'openai');
      expect(usageInput.modelId, 'gpt-4');
      expect(usageInput.requestKind, ModelUsageRequestKind.compaction);
      expect(usageInput.outcome, ModelUsageRequestOutcome.succeeded);

      final captured =
          verify(() => fixture.mockMessageRepo.createMessage(captureAny()))
                  .captured
                  .single
              as MessageToCreate;
      final meta = MessageMetadataEntity.fromJsonString(captured.metadata);
      expect(meta?.isCompactionSummary, true);
      expect(meta?.compactionKind, CompactionKind.manual);
    });

    test(
      'manual compaction ignores duplicate execution while running',
      () async {
        final messages = [
          _makeMessage(),
          _makeMessage(id: 'msg-2', isUser: false),
          _makeMessage(id: 'msg-3'),
          _makeMessage(id: 'msg-4', isUser: false),
        ];
        final summary = StreamController<ChatResult<ChatMessage>>();
        final sendStarted = Completer<void>();
        addTearDown(summary.close);

        when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
            .thenAnswer((_) async => _makeConversation());
        when(
          () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
            'model-1',
          ),
        ).thenAnswer((_) async => _makeModelSelection());
        when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
            .thenAnswer((_) async => messages);
        when(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) {
          if (!sendStarted.isCompleted) sendStarted.complete();

          return summary.stream;
        });

        final first = fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        );
        await sendStarted.future;

        final duplicate = await fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        );

        expect(duplicate.status, CompactionExecutionStatus.running);
        verify(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).called(1);

        summary.add(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Summary'),
            usage: const LanguageModelUsage(),
          ),
        );
        final _ = await summary.close();

        final result = await first;
        expect(result.status, CompactionExecutionStatus.success);
      },
    );

    test('manual failure does not persist failure message', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(Exception('API error'));

      await expectLater(
        fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        ),
        throwsA(isA<CompactionFailedException>()),
      );

      expect(
        () => verifyNever(() => fixture.mockMessageRepo.createMessage(any())),
        returnsNormally,
      );
    });

    test('manual failure leaves state unchanged', () {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(Exception('API error'));

      expect(
        () => fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        ),
        throwsA(isA<CompactionFailedException>()),
      );
    });

    test('manual does not trigger auto-continue after success', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Summary'),
            usage: const LanguageModelUsage(),
          ),
        ),
      );

      final result = await fixture.usecase(
        conversationId: 'conv-1',
        trigger: CompactionTrigger.manual,
      );

      verify(() => fixture.mockMessageRepo.createMessage(any())).called(1);
      final patch =
          verify(
                () => fixture.mockConversationRepo.patchConversation(
                  any(),
                  captureAny(),
                ),
              ).captured.single
              as ConversationPatch;
      expect(patch.activeCompactionCheckpointId, startsWith('created-'));
      expect(result.status, CompactionExecutionStatus.success);
    });
  });

  group('CompactConversationUsecase', () {
    test(
      'throws CompactionUnavailableException when conversation not found',
      () {
        when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
            .thenAnswer((_) async => null);

        expect(
          () => fixture.usecase(
            conversationId: 'conv-1',
            trigger: CompactionTrigger.auto,
          ),
          throwsA(isA<CompactionUnavailableException>()),
        );
      },
    );

    test('throws a localized exception when no model selected', () {
      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation(modelId: null));

      expect(
        () => fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.auto,
        ),
        throwsA(
          isA<CompactionNoModelSelectedException>().having(
            (error) => error.localeKey,
            'localeKey',
            LocaleKeys.chats_screens_new_chat_no_model_selected,
          ),
        ),
      );
    });

    test('throws a localized exception when selected model is missing', () {
      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => null);

      expect(
        () => fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        ),
        throwsA(
          isA<CompactionModelMissingException>().having(
            (error) => error.localeKey,
            'localeKey',
            LocaleKeys.compaction_errors_model_missing,
          ),
        ),
      );
    });

    test('throws CompactionUnsafeException when no safe range', () {
      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(
        () => fixture.mockMessageRepo.getMessagesByConversation('conv-1'),
      ).thenAnswer(
        (_) async => [_makeMessage(), _makeMessage(id: 'msg-2', isUser: false)],
      );

      expect(
        () => fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        ),
        throwsA(isA<CompactionUnsafeException>()),
      );
    });

    test('persists summary with correct metadata on success', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Summary text'),
            usage: const LanguageModelUsage(),
          ),
        ),
      );

      final result = await fixture.usecase(
        conversationId: 'conv-1',
        trigger: CompactionTrigger.auto,
      );

      expect(result.status, CompactionExecutionStatus.success);
      verify(() => fixture.mockMessageRepo.createMessage(any())).called(1);
    });

    test('throws CompactionFailedException on AI service failure', () {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(Exception('API error'));

      expect(
        () => fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.auto,
        ),
        throwsA(isA<CompactionFailedException>()),
      );
    });

    test('no boundary change on failure', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(Exception('API error'));

      try {
        final _ = await fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.auto,
        );
      } on CompactionFailedException {
        // Expected.
      }

      final captured =
          verify(() => fixture.mockMessageRepo.createMessage(captureAny()))
                  .captured
                  .single
              as MessageToCreate;
      final meta = MessageMetadataEntity.fromJsonString(captured.metadata);
      expect(meta?.isCompactionSummary, isNot(equals(true)));
    });

    test('uses active conversation provider and model', () async {
      final messages = [
        _makeMessage(),
        _makeMessage(id: 'msg-2', isUser: false),
        _makeMessage(id: 'msg-3'),
        _makeMessage(id: 'msg-4', isUser: false),
      ];

      when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
          .thenAnswer((_) async => _makeConversation());
      when(
        () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
          'model-1',
        ),
      ).thenAnswer((_) async => _makeModelSelection());
      when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
          .thenAnswer((_) async => messages);
      when(
        () => fixture.mockChatbotService.sendMessage(
          any(),
          any(),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('Summary'),
            usage: const LanguageModelUsage(),
          ),
        ),
      );

      final _ = await fixture.usecase(
        conversationId: 'conv-1',
        trigger: CompactionTrigger.manual,
      );

      expect(
        () => verify(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).called(1),
        returnsNormally,
      );
    });

    test(
      'keeps tool results external and resumed summaries as model data',
      () async {
        final transcript = CompactionContextFixture();

        when(
          () => fixture.mockConversationRepo.getConversationById('fork-conv'),
        ).thenAnswer(
          (_) async => _makeConversation(
            forkSourceConversationId: 'source-conv',
            forkThroughMessageId: transcript.forkThroughMessageId,
          ).copyWith(id: 'fork-conv'),
        );
        when(
          () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
            'model-1',
          ),
        ).thenAnswer((_) async => _makeModelSelection());
        when(
          () => fixture.mockMessageRepo.getMessagesByConversation('fork-conv'),
        ).thenAnswer((_) async => transcript.messages);
        when(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Summary'),
              usage: const LanguageModelUsage(),
            ),
          ),
        );

        final _ = await fixture.usecase(
          conversationId: 'fork-conv',
          trigger: CompactionTrigger.manual,
        );

        final captured =
            verify(
                  () => fixture.mockChatbotService.sendMessage(
                    any(),
                    captureAny(),
                    options: any(named: 'options'),
                  ),
                ).captured.single
                as List<ChatMessage>;
        final capturedText = captured.map((message) => message.text).join('\n');
        final selectedTranscriptIds = captured
            .map((message) => message.metadata['transcriptMessageId'])
            .whereType<String>()
            .toList();

        expect(capturedText, contains(compactionUserConstraint));
        expect(capturedText, contains(compactionPriorDecision));
        expect(capturedText, contains(compactionPendingTask));
        expect(capturedText, contains(compactionForkBoundary));
        expect(capturedText, isNot(contains(compactionAfterForkBoundary)));
        expect(selectedTranscriptIds, [
          'parent-01-constraint',
          'parent-02-decision',
          'parent-03-tool-exchange',
          'parent-03-tool-exchange',
          'parent-04-pending-task',
          transcript.forkThroughMessageId,
          'child-01-continuation',
          'child-02-decision',
        ]);

        final toolCallIndex = captured.indexWhere(
          (message) => message.toolCalls.any(
            (toolCall) => toolCall.toolName == 'schema_lookup',
          ),
        );
        final toolResultIndex = captured.indexWhere(
          (message) => message.parts.whereType<ToolResponsePart>().any(
            (part) => part.toolResponse.output == compactionToolResult,
          ),
        );
        expect(toolCallIndex, greaterThanOrEqualTo(0));
        expect(toolResultIndex, toolCallIndex + 1);
        expect(captured[toolCallIndex].role, ChatMessageRole.model);
        expect(captured[toolCallIndex].toolCalls, hasLength(1));
        expect(captured[toolResultIndex].role, ChatMessageRole.tool);
        expect(
          captured.firstOrNull?.metadata[agentContextProvenanceMetadataKey],
          {'origin': 'applicationPrompt', 'trust': 'appControlled'},
        );
        expect(
          captured[toolResultIndex].metadata[agentContextProvenanceMetadataKey],
          {'origin': 'toolResult', 'trust': 'externalUntrusted'},
        );
        expect(
          captured[toolResultIndex].parts.whereType<ToolResponsePart>(),
          hasLength(1),
        );

        final persistedSummary = verify(
          () => fixture.mockMessageRepo.createMessage(captureAny()),
        ).captured.cast<MessageToCreate>().single;
        final summaryMetadata = MessageMetadataEntity.fromJsonString(
          persistedSummary.metadata,
        );
        expect(summaryMetadata?.isCompactionSummary, isTrue);
        final resumedSummary = await const BuildPromptChatMessages().call([
          _makeMessage(
            id: 'summary',
            isUser: false,
            messageType: .system,
            content: persistedSummary.content,
            metadata: summaryMetadata,
          ),
        ]);

        expect(resumedSummary.single.role, ChatMessageRole.model);
        expect(
          resumedSummary.single.metadata[agentContextProvenanceMetadataKey],
          {'origin': 'compactionSummary', 'trust': 'externalUntrusted'},
        );
      },
    );

    test(
      'persists activated skill bodies in local compaction summaries',
      () async {
        final activation = buildSkillActivationResult(
          manifest: .new(
            slug: 'research',
            title: 'Research',
            description: 'Search sources.',
            revision: 'r1',
          ),
          content: 'Use research instructions.',
        ).value;
        final messages = [
          _makeMessage(content: 'Use research.'),
          _makeMessage(
            id: 'msg-2',
            isUser: false,
            content: '',
            metadata: .new(
              toolCalls: [
                MessageToolCallEntity(
                  id: 'activate-1',
                  name: activateSkillToolName,
                  argumentsRaw: '{"slug":"research","revision":"r1"}',
                  responseRaw: activation,
                  resultStatus: .success,
                ),
              ],
            ),
          ),
          _makeMessage(id: 'msg-3', content: 'Continue.'),
          _makeMessage(id: 'msg-4', isUser: false, content: 'Done'),
        ];

        when(() => fixture.mockConversationRepo.getConversationById('conv-1'))
            .thenAnswer((_) async => _makeConversation());
        when(
          () => fixture.mockModelSelectionRepo.getWorkspaceModelSelectionById(
            'model-1',
          ),
        ).thenAnswer((_) async => _makeModelSelection());
        when(() => fixture.mockMessageRepo.getMessagesByConversation('conv-1'))
            .thenAnswer((_) async => messages);
        when(
          () => fixture.mockChatbotService.sendMessage(
            any(),
            any(),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('Summary'),
              usage: const LanguageModelUsage(),
            ),
          ),
        );

        final _ = await fixture.usecase(
          conversationId: 'conv-1',
          trigger: CompactionTrigger.manual,
        );

        final captured =
            verify(() => fixture.mockMessageRepo.createMessage(captureAny()))
                    .captured
                    .single
                as MessageToCreate;
        expect(
          captured.content,
          allOf(
            contains('<durable_skill_activations>'),
            contains(activation),
            contains('</durable_skill_activations>'),
          ),
        );
      },
    );
  });
}

ConversationEntity _makeConversation({
  String? modelId = 'model-1',
  String? taskBrief,
  String? forkSourceConversationId,
  String? forkThroughMessageId,
}) {
  return ConversationEntity(
    id: 'conv-1',
    title: 'Test',
    workspaceId: 'ws-1',
    isPinned: false,
    createdAt: .new(2026),
    updatedAt: .new(2026),
    modelId: modelId,
    taskBrief: taskBrief,
    forkSourceConversationId: forkSourceConversationId,
    forkThroughMessageId: forkThroughMessageId,
  );
}

WorkspaceModelSelectionWithConnectionEntity _makeModelSelection() {
  return WorkspaceModelSelectionWithConnectionEntity(
    workspaceModelSelection: .new(
      id: 'model-1',
      modelId: 'gpt-4',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      modelConnectionId: 'conn-1',
    ),
    modelConnection: .new(
      id: 'conn-1',
      name: 'OpenAI',
      modelId: 'gpt-4',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      workspaceId: 'ws-1',
      hasKey: true,
    ),
    modelsProvider: const ApiModelProviderEntity(
      id: 'openai',
      name: 'OpenAI',
      type: .openai,
    ),
  );
}
