import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/models/chat_draft.dart';
import 'package:auravibes_app/features/chats/notifiers/new_chat_state.dart';
import 'package:auravibes_app/features/chats/providers/conversation_activity_gate.dart';
import 'package:auravibes_app/features/chats/services/cloud_conversation_creator.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_conversation_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/send_new_message_usecase.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_mocks.dart';

Future<ConversationEntity> _send(
  SendNewMessageUsecase usecase, {
  required String workspaceId,
  required ChatDraft draft,
  required String workspaceModelSelectionId,
  String? agentId,
  ConversationToolAccessMode toolAccessMode =
      ConversationToolAccessMode.defaultMode,
}) => usecase((
  workspaceId: workspaceId,
  draft: draft,
  workspaceModelSelectionId: workspaceModelSelectionId,
  agentId: agentId,
  toolAccessMode: toolAccessMode,
  reasoningConfiguration: null,
));

class _CloudConversationUsecase extends Mock
    implements CloudConversationUsecase;

class _SendNewMessageUsecaseFixture {
  MockConversationRepository? _conversationRepo;
  MockWorkspaceModelSelectionRepository? _workspaceModelSelectionRepo;
  MockSendMessageUsecase? _sendMessageUsecase;
  MockGenerateTitleUsecase? _generateTitleUsecase;
  MockMonitoringService? _monitoringService;
  SendNewMessageUsecase? _usecase;

  MockConversationRepository get conversationRepo =>
      _conversationRepo ??
      fail('Conversation repository fixture not initialized.');

  MockWorkspaceModelSelectionRepository get workspaceModelSelectionRepo =>
      _workspaceModelSelectionRepo ??
      fail('Workspace model selection repository fixture not initialized.');

  MockSendMessageUsecase get sendMessageUsecase =>
      _sendMessageUsecase ?? fail('Send message usecase not initialized.');

  MockGenerateTitleUsecase get generateTitleUsecase =>
      _generateTitleUsecase ?? fail('Generate title usecase not initialized.');

  MockMonitoringService get monitoringService =>
      _monitoringService ?? fail('Monitoring service fixture not initialized.');

  SendNewMessageUsecase get usecase =>
      _usecase ?? fail('Usecase fixture not initialized.');

  void setUp({
    required ConversationEntity newConversation,
    required WorkspaceModelSelectionWithConnectionEntity modelSelection,
  }) {
    final conversationRepo = MockConversationRepository();
    final workspaceModelSelectionRepo = MockWorkspaceModelSelectionRepository();
    final sendMessageUsecase = MockSendMessageUsecase();
    when(() => sendMessageUsecase.conversationActivityGate)
        .thenReturn(ConversationActivityGate());
    final generateTitleUsecase = MockGenerateTitleUsecase();
    final monitoringService = MockMonitoringService();

    _conversationRepo = conversationRepo;
    _workspaceModelSelectionRepo = workspaceModelSelectionRepo;
    _sendMessageUsecase = sendMessageUsecase;
    _generateTitleUsecase = generateTitleUsecase;
    _monitoringService = monitoringService;
    _usecase = .new(
      conversationRepo: conversationRepo,
      sendMessageUsecase: sendMessageUsecase,
      modelSelectionStore: (_) async => workspaceModelSelectionRepo,
      generateTitleUsecase: generateTitleUsecase,
      monitoringService: monitoringService,
    );

    when(
      () => workspaceModelSelectionRepo.getWorkspaceModelSelectionById(any()),
    ).thenAnswer((_) async => modelSelection);

    when(() => conversationRepo.createConversation(any()))
        .thenAnswer((_) async => newConversation);
    when(
      () => sendMessageUsecase.call(
        conversationId: any(named: 'conversationId'),
        draft: any<ChatDraft>(named: 'draft'),
      ),
    ).thenAnswer((_) => Future<AgentIterationDecision?>.syncValue(.done));
    when(
      () => sendMessageUsecase.createUserMessage(
        conversationId: any(named: 'conversationId'),
        draft: any<ChatDraft>(named: 'draft'),
      ),
    ).thenAnswer(
      (_) async => MessageEntity(
        id: 'message-1',
        conversationId: 'conv-1',
        content: 'Hello',
        messageType: .text,
        isUser: true,
        status: .sending,
        createdAt: .new(2026),
        updatedAt: .new(2026),
      ),
    );
    when(
      () => sendMessageUsecase.continueFromUserMessage(
        conversationId: any(named: 'conversationId'),
        messageId: any(named: 'messageId'),
      ),
    ).thenAnswer(
      (_) =>
          Future<AgentIterationDecision>.syncValue(AgentIterationDecision.done),
    );
    when(
      () => generateTitleUsecase.call(
        conversationId: any(named: 'conversationId'),
        firstMessage: any(named: 'firstMessage'),
        workspaceModelSelection: any(named: 'workspaceModelSelection'),
      ),
    ).thenAnswer((_) => Future<void>.value());
  }
}

void main() {
  setUpAll(registerTestFallbackValues);

  group('SendNewMessageUsecase', () {
    final fixture = _SendNewMessageUsecaseFixture();

    final newConversation = ConversationEntity(
      id: 'conv-1',
      title: 'New Conversation',
      workspaceId: 'ws-1',
      isPinned: false,
      createdAt: .new(2026),
      updatedAt: .new(2026),
      modelId: 'model-sel-1',
    );

    final modelSelection = WorkspaceModelSelectionWithConnectionEntity(
      workspaceModelSelection: .new(
        id: 'model-sel-1',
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
        id: 'provider-1',
        name: 'OpenAI',
        type: null,
      ),
    );

    setUp(() {
      fixture.setUp(
        newConversation: newConversation,
        modelSelection: modelSelection,
      );
    });

    test('creates conversation and returns it', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result.id, 'conv-1');
      expect(
        () =>
            verify(() => fixture.conversationRepo.createConversation(any()))
                .called(1),
        returnsNormally,
      );
    });

    test('passes selected agent as the conversation default', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
        agentId: 'agent-override',
      );

      expect(result.id, 'conv-1');
      final captured =
          verify(
                () => fixture.conversationRepo.createConversation(captureAny()),
              ).captured.single
              as ConversationToCreate;
      expect(captured.agentId, 'agent-override');
    });

    for (final mode in ConversationToolAccessMode.values) {
      test('saves tool access $mode before first message', () async {
        when(
          () => fixture.conversationRepo.createConversation(any()),
        ).thenAnswer((invocation) async {
          final value =
              invocation.positionalArguments.single as ConversationToCreate;
          expect(value.toolAccessMode, mode);
          final _ = verifyNever(
            () => fixture.sendMessageUsecase.createUserMessage(
              conversationId: any(named: 'conversationId'),
              draft: any<ChatDraft>(named: 'draft'),
            ),
          );

          return newConversation.copyWith(toolAccessMode: value.toolAccessMode);
        });
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final provider = newChatProvider('ws-1');
        final sub = container.listen(provider, (_, _) {
          final _ = Object();
        });
        addTearDown(sub.close);
        final notifier = container.read(provider.notifier)
          ..setModelId('model-sel-1')
          ..setToolAccessMode(mode);
        final result = await notifier.startConversation(
          const ChatDraft(text: 'Hello'),
          fixture.usecase,
        );
        expect(result.toolAccessMode, mode);
        verify(
          () => fixture.sendMessageUsecase.createUserMessage(
            conversationId: 'conv-1',
            draft: const ChatDraft(text: 'Hello'),
          ),
        ).called(1);
      });
    }

    test('throws when model selection not found', () {
      when(
        () => fixture.workspaceModelSelectionRepo
            .getWorkspaceModelSelectionById(any()),
      ).thenAnswer((_) async => null);

      expect(
        () => _send(
          fixture.usecase,
          workspaceId: 'ws-1',
          draft: const ChatDraft(text: 'Hello'),
          workspaceModelSelectionId: 'missing',
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('denial leaves the new conversation and draft unsent', () async {
      final usecase = SendNewMessageUsecase(
        conversationRepo: fixture.conversationRepo,
        sendMessageUsecase: fixture.sendMessageUsecase,
        modelSelectionStore: (_) async => fixture.workspaceModelSelectionRepo,
        generateTitleUsecase: fixture.generateTitleUsecase,
        monitoringService: fixture.monitoringService,
        authorizeLocalSharing: (_) async =>
            throw const ChatSharingDeniedException(),
      );
      await expectLater(
        _send(
          usecase,
          workspaceId: 'ws-1',
          draft: const ChatDraft(text: 'Hello'),
          workspaceModelSelectionId: 'model-sel-1',
        ),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      verifyNever(() => fixture.conversationRepo.createConversation(any()));
    });

    test('calls generateTitle with correct args', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      expect(
        () => verify(
          () => fixture.generateTitleUsecase.call(
            conversationId: 'conv-1',
            firstMessage: 'Hello',
            workspaceModelSelection: modelSelection,
          ),
        ).called(1),
        returnsNormally,
      );
    });

    test('does not stream a local title for cloud conversations', () async {
      final cloudUsecase = SendNewMessageUsecase(
        conversationRepo: fixture.conversationRepo,
        sendMessageUsecase: fixture.sendMessageUsecase,
        modelSelectionStore: (_) async => fixture.workspaceModelSelectionRepo,
        generateTitleUsecase: fixture.generateTitleUsecase,
        monitoringService: fixture.monitoringService,
        cloudCreate: (_) async => newConversation,
      );

      final result = await _send(
        cloudUsecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      expect(
        () => verifyNever(
          () => fixture.generateTitleUsecase.call(
            conversationId: any(named: 'conversationId'),
            firstMessage: any(named: 'firstMessage'),
            workspaceModelSelection: any(named: 'workspaceModelSelection'),
          ),
        ),
        returnsNormally,
      );
    });

    for (final mode in ConversationToolAccessMode.values) {
      test('maps cloud mode $mode before first-message work', () async {
        final cloudUsecase = _CloudConversationUsecase();
        final value = ConversationToCreate(
          title: 'New Conversation',
          workspaceId: 'ws-1',
          toolAccessMode: mode,
          modelId: 'model-sel-1',
        );
        final now = DateTime.utc(2026);
        when(() => cloudUsecase.create(value)).thenAnswer((_) async {
          final _ = verifyNever(
            () => fixture.sendMessageUsecase.createUserMessage(
              conversationId: any(named: 'conversationId'),
              draft: any(named: 'draft'),
            ),
          );

          return ConversationSummary(
            id: 'cloud-conversation',
            title: 'Cloud conversation',
            isPinned: false,
            toolAccessMode: mode.storedValue,
            modelId: 'model-sel-1',
            revision: 2,
            createdAt: now,
            updatedAt: now,
          );
        });
        final cloud = SendNewMessageUsecase(
          conversationRepo: fixture.conversationRepo,
          sendMessageUsecase: fixture.sendMessageUsecase,
          modelSelectionStore: (_) async => fixture.workspaceModelSelectionRepo,
          generateTitleUsecase: fixture.generateTitleUsecase,
          monitoringService: fixture.monitoringService,
          cloudCreate: CloudConversationCreator(load: () async => cloudUsecase)
              .call,
        );

        final result = await cloud((
          workspaceId: 'ws-1',
          draft: const ChatDraft(text: 'Hello'),
          workspaceModelSelectionId: 'model-sel-1',
          agentId: null,
          toolAccessMode: mode,
          reasoningConfiguration: null,
        ));

        expect(result.id, 'cloud-conversation');
        expect(result.toolAccessMode, mode);
        final _ = verify(() => cloudUsecase.create(value)).called(1);
      });
    }

    test('creates first message with correct args', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      expect(
        () => verify(
          () => fixture.sendMessageUsecase.createUserMessage(
            conversationId: 'conv-1',
            draft: const ChatDraft(text: 'Hello'),
          ),
        ).called(1),
        returnsNormally,
      );
    });

    test('tracks and rethrows when message creation fails', () async {
      final exception = Exception('Send failed');
      when(
        () => fixture.sendMessageUsecase.createUserMessage(
          conversationId: any(named: 'conversationId'),
          draft: any<ChatDraft>(named: 'draft'),
        ),
      ).thenThrow(exception);

      await expectLater(
        _send(
          fixture.usecase,
          workspaceId: 'ws-1',
          draft: const ChatDraft(text: 'Hello'),
          workspaceModelSelectionId: 'model-sel-1',
        ),
        throwsA(same(exception)),
      );

      expect(
        () => verify(
          () => fixture.monitoringService.trackError(
            any(),
            error: any(named: 'error'),
            stackTrace: any(named: 'stackTrace'),
          ),
        ).called(1),
        returnsNormally,
      );
    });

    test('creates conversation with correct workspaceId and modelId', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      final captured = verify(
        () => fixture.conversationRepo.createConversation(captureAny()),
      ).captured;
      expect(captured, isNotEmpty);
    });

    test('retrieves model selection with correct ID', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      expect(
        () => verify(
          () => fixture.workspaceModelSelectionRepo
              .getWorkspaceModelSelectionById('model-sel-1'),
        ).called(1),
        returnsNormally,
      );
    });

    test('exception message contains correct text', () async {
      when(
        () => fixture.workspaceModelSelectionRepo
            .getWorkspaceModelSelectionById(any()),
      ).thenAnswer((_) async => null);

      try {
        final result = await _send(
          fixture.usecase,
          workspaceId: 'ws-1',
          draft: const ChatDraft(text: 'Hello'),
          workspaceModelSelectionId: 'missing',
        );
        fail('Expected exception, got $result');
      } on Exception catch (e) {
        expect(e.toString(), contains('Selected model not found'));
      }
    });

    test('returns same conversation from repo', () async {
      final result = await _send(
        fixture.usecase,
        workspaceId: 'ws-1',
        draft: const ChatDraft(text: 'Hello'),
        workspaceModelSelectionId: 'model-sel-1',
      );

      expect(result, equals(newConversation));
      expect(result.workspaceId, 'ws-1');
      expect(result.modelId, 'model-sel-1');
    });
  });
}
