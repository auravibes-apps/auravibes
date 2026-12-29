// Required: Existing test and UI helpers keep compact return flow.

// Required: Provider unit tests read scoped providers directly.

import 'dart:async';

import 'package:auravibes_app/data/repositories/api_model_repository.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/data/repositories/workspace_model_selection_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/conversation_message_search_result.dart';
import 'package:auravibes_app/domain/entities/message_bookmark_entity.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/tool_call_approval_batch_item.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/enums/message_type.dart';
import 'package:auravibes_app/features/chats/notifiers/messages_streaming_state.dart';
import 'package:auravibes_app/features/chats/providers/conversation_repository_provider.dart';
import 'package:auravibes_app/features/chats/providers/message_id_list.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/models/providers/model_connection_repositories_providers.dart';
import 'package:auravibes_app/features/models/providers/model_store_providers.dart';
import 'package:auravibes_app/features/models/providers/workspace_model_selection_providers.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

void _ignoreProviderUpdate(Object? _, Object? _) {
  final _ = Object();
}

List<String> _messageIds(ProviderContainer container) =>
    container
        .read(chatMessagesProvider('workspace-1', 'conversation-1'))
        .value
        ?.map((m) => m.id)
        .toList() ??
    const [];

void main() {
  group('chatMessagesProvider', () {
    var repository = _FakeMessageRepository();
    var container = ProviderContainer(
      overrides: [
        workspaceSessionProvider(
          const WorkspaceSession(
            LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
          ),
        ).overrideWithValue(
          const WorkspaceSession(
            LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
          ),
        ),
        workspaceSessionForRouteProvider('workspace-1').overrideWithValue(
          const AsyncData(
            WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ),
        ),
        conversationSelectedProvider.overrideWithValue('conversation-1'),
        messageRepositoryProvider.overrideWithValue(repository),
      ],
    );

    setUp(() {
      repository = _FakeMessageRepository();
      container = ProviderContainer(
        overrides: [
          workspaceSessionProvider(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ).overrideWithValue(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ),
          workspaceSessionForRouteProvider('workspace-1').overrideWithValue(
            const AsyncData(
              WorkspaceSession(
                LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
              ),
            ),
          ),
          conversationSelectedProvider.overrideWithValue('conversation-1'),
          messageRepositoryProvider.overrideWithValue(repository),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await repository.dispose();
    });

    test('updates from repository stream without one-shot refetches', () async {
      final secondEmission = Completer<void>();
      final _ = container.listen(
        chatMessagesProvider('workspace-1', 'conversation-1'),
        (_, next) {
          if (next.value?.length == 2 && !secondEmission.isCompleted) {
            secondEmission.complete();
          }
        },
        fireImmediately: true,
      );

      repository.emit([
        _message(id: 'message-1', content: 'hello', isUser: true),
      ]);
      await Future<void>.delayed(.zero);

      expect(repository.watchedConversationIds, ['conversation-1']);
      expect(repository.getMessagesByConversationCallCount, 0);
      expect(
        container
            .read(chatMessagesProvider('workspace-1', 'conversation-1'))
            .value,
        [_message(id: 'message-1', content: 'hello', isUser: true)],
      );
      expect(_messageIds(container), ['message-1']);

      repository.emit([
        _message(id: 'message-1', content: 'hello', isUser: true),
        _message(id: 'message-2', content: 'hi there', isUser: false),
      ]);
      await secondEmission.future;

      expect(
        container
            .read(chatMessagesProvider('workspace-1', 'conversation-1'))
            .value,
        [
          _message(id: 'message-1', content: 'hello', isUser: true),
          _message(id: 'message-2', content: 'hi there', isUser: false),
        ],
      );
      expect(_messageIds(container), ['message-1', 'message-2']);
    });

    test('tracks first matching message through updates and removal', () async {
      final changes = <String?>[];
      final subscription = container.listen(
        messageConversationByIdProvider((
          workspaceId: 'workspace-1',
          conversationId: 'conversation-1',
          messageId: 'message-1',
        )),
        (_, next) => changes.add(next?.content),
      );
      final first = _message(id: 'message-1', content: 'a', isUser: false);
      final second = first.copyWith(content: 'b');
      repository.emit([first, second]);
      await Future<void>.delayed(.zero);
      expect(subscription.read()?.content, 'a');
      repository.emit([first.copyWith(), second.copyWith(id: 'message-2')]);
      await Future<void>.delayed(.zero);
      expect(subscription.read()?.content, 'a');
      repository.emit([second]);
      await Future<void>.delayed(.zero);
      expect(subscription.read()?.content, 'b');
      repository.emit([]);
      await Future<void>.delayed(.zero);
      expect(subscription.read(), isNull);
      expect(changes, ['a', 'b', null]);
    });

    test('applies streaming overlay only in message provider', () async {
      container
        ..listen(
          chatMessagesProvider('workspace-1', 'conversation-1'),
          _ignoreProviderUpdate,
          fireImmediately: true,
        )
        ..listen(
          messageConversationByIdProvider((
            workspaceId: 'workspace-1',
            conversationId: 'conversation-1',
            messageId: 'message-1',
          )),
          (_, _) {
            final _ = Object();
          },
          fireImmediately: true,
        );

      repository.emit([
        _message(id: 'message-1', content: 'persisted', isUser: false),
      ]);
      await Future<void>.delayed(.zero);

      container.read(messagesStreamingProvider.notifier)
        ..startSubscription(.new(), 'message-1')
        ..updateResult(
          ChatResult<ChatMessage>(
            output: ChatMessage.model('streaming'),
            usage: const LanguageModelUsage(),
          ),
          'message-1',
        );
      await Future<void>.delayed(.zero);

      expect(
        container
            .read(chatMessagesProvider('workspace-1', 'conversation-1'))
            .value,
        [_message(id: 'message-1', content: 'persisted', isUser: false)],
      );
      expect(
        container
            .read(
              messageConversationByIdProvider((
                workspaceId: 'workspace-1',
                conversationId: 'conversation-1',
                messageId: 'message-1',
              )),
            )
            ?.content,
        'streaming',
      );
    });

    test(
      'uses latest assistant usage and replaces with streaming value',
      () async {
        container
          ..listen(
            chatMessagesProvider('workspace-1', 'conversation-1'),
            _ignoreProviderUpdate,
            fireImmediately: true,
          )
          ..listen(
            conversationUsedTokensProvider('workspace-1', 'conversation-1'),
            (_, _) {
              final _ = Object();
            },
            fireImmediately: true,
          );

        repository.emit([
          _message(
            id: 'message-1',
            content: 'first',
            isUser: true,
            metadata: const MessageMetadataEntity(totalTokens: 1000),
          ),
          _message(
            id: 'message-2',
            content: 'second',
            isUser: false,
            metadata: const MessageMetadataEntity(totalTokens: 500),
          ),
        ]);
        await Future<void>.delayed(.zero);

        expect(
          container.read(
            conversationUsedTokensProvider('workspace-1', 'conversation-1'),
          ),
          500,
        );

        container.read(messagesStreamingProvider.notifier)
          ..startSubscription(.new(), 'message-2')
          ..updateResult(
            ChatResult<ChatMessage>(
              output: ChatMessage.model('streaming'),
              usage: const LanguageModelUsage(totalTokens: 900),
            ),
            'message-2',
          );
        await Future<void>.delayed(.zero);

        expect(
          container.read(
            conversationUsedTokensProvider('workspace-1', 'conversation-1'),
          ),
          900,
        );
      },
    );

    test(
      'conversationCanCompactProvider follows safe compaction range',
      () async {
        final subscription = container.listen(
          conversationCanCompactProvider('workspace-1', 'conversation-1'),
          (_, _) {
            final _ = Object();
          },
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        repository.emit([
          _message(id: 'message-1', content: 'hello', isUser: true),
          _message(id: 'message-2', content: 'hi', isUser: false),
          _message(id: 'message-3', content: 'continue', isUser: true),
          _message(id: 'message-4', content: 'done', isUser: false),
        ]);
        await Future<void>.delayed(.zero);

        expect(
          container.read(
            conversationCanCompactProvider('workspace-1', 'conversation-1'),
          ),
          isTrue,
        );
      },
    );

    test(
      'conversationCanCompactProvider is false without safe range',
      () async {
        final subscription = container.listen(
          conversationCanCompactProvider('workspace-1', 'conversation-1'),
          (_, _) {
            final _ = Object();
          },
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        repository.emit([
          _message(id: 'message-1', content: 'hello', isUser: true),
          _message(id: 'message-2', content: 'hi', isUser: false),
        ]);
        await Future<void>.delayed(.zero);

        expect(
          container.read(
            conversationCanCompactProvider('workspace-1', 'conversation-1'),
          ),
          isFalse,
        );
      },
    );
  });

  group('modelContextLimitProvider', () {
    test('prefers provider-specific model when IDs collide', () async {
      final fakeCredentialsRepo = _FakeWorkspaceModelSelectionRepository(
        selectedModel: _workspaceModelSelectionWithProvider(
          credentialModelId: 'cm-1',
          modelId: 'shared-model',
          providerId: 'provider-b',
        ),
      );
      final fakeApiRepo = _FakeApiModelRepository(
        models: [
          _apiModel(id: 'shared-model', providerId: 'provider-a', limit: 1000),
          _apiModel(id: 'shared-model', providerId: 'provider-b', limit: 2500),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          workspaceSessionProvider(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ).overrideWithValue(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ),
          workspaceModelSelectionRepositoryProvider.overrideWithValue(
            fakeCredentialsRepo,
          ),
          apiModelRepositoryProvider.overrideWithValue(fakeApiRepo),
          modelSelectionStoreProvider.overrideWith(
            (_, _) async => fakeCredentialsRepo,
          ),
          modelCatalogStoreProvider.overrideWith((_, _) async => fakeApiRepo),
        ],
      );
      addTearDown(container.dispose);

      final limit = await container.read(
        modelContextLimitProvider('workspace-1', 'cm-1').future,
      );

      expect(limit, 2500);
    });

    test(
      'resolves Codex context limit from the OpenAI model catalog',
      () async {
        final fakeCredentialsRepo = _FakeWorkspaceModelSelectionRepository(
          selectedModel: _workspaceModelSelectionWithProvider(
            credentialModelId: 'cm-codex',
            modelId: 'gpt-5.3-codex',
            providerId: 'openai-codex',
          ),
        );
        final fakeApiRepo = _FakeApiModelRepository(
          models: [
            _apiModel(
              id: 'gpt-5.3-codex',
              providerId: 'openai',
              limit: 400000,
            ).copyWith(supportsPriorityMode: true),
          ],
        );

        final container = ProviderContainer(
          overrides: [
            workspaceSessionProvider(
              const WorkspaceSession(
                LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
              ),
            ).overrideWithValue(
              const WorkspaceSession(
                LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
              ),
            ),
            workspaceModelSelectionRepositoryProvider.overrideWithValue(
              fakeCredentialsRepo,
            ),
            apiModelRepositoryProvider.overrideWithValue(fakeApiRepo),
            modelSelectionStoreProvider.overrideWith(
              (_, _) async => fakeCredentialsRepo,
            ),
            modelCatalogStoreProvider.overrideWith((_, _) async => fakeApiRepo),
          ],
        );
        addTearDown(container.dispose);

        final limit = await container.read(
          modelContextLimitProvider('workspace-1', 'cm-codex').future,
        );

        expect(limit, 400000);
      },
    );

    test('does not normalize model IDs when resolving context limit', () async {
      final fakeCredentialsRepo = _FakeWorkspaceModelSelectionRepository(
        selectedModel: _workspaceModelSelectionWithProvider(
          credentialModelId: 'cm-2',
          modelId: 'openrouter/gpt-5.3-chat-latest',
          providerId: 'openrouter',
        ),
      );
      final fakeApiRepo = _FakeApiModelRepository(
        models: [
          _apiModel(
            id: 'gpt-5.3-chat',
            providerId: 'openrouter',
            limit: 272000,
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          workspaceSessionProvider(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ).overrideWithValue(
            const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'workspace-1'),
            ),
          ),
          workspaceModelSelectionRepositoryProvider.overrideWithValue(
            fakeCredentialsRepo,
          ),
          apiModelRepositoryProvider.overrideWithValue(fakeApiRepo),
          modelSelectionStoreProvider.overrideWith(
            (_, _) async => fakeCredentialsRepo,
          ),
          modelCatalogStoreProvider.overrideWith((_, _) async => fakeApiRepo),
        ],
      );
      addTearDown(container.dispose);

      final limit = await container.read(
        modelContextLimitProvider('workspace-1', 'cm-2').future,
      );

      expect(limit, isNull);
    });
  });
}

MessageEntity _message({
  required String id,
  required String content,
  required bool isUser,
  MessageMetadataEntity? metadata,
}) {
  final now = DateTime(2026);

  return MessageEntity(
    id: id,
    conversationId: 'conversation-1',
    content: content,
    messageType: .text,
    isUser: isUser,
    status: .sent,
    createdAt: now,
    updatedAt: now,
    metadata: metadata,
  );
}

ApiModelEntity _apiModel({
  required String id,
  required String providerId,
  required int limit,
}) {
  return ApiModelEntity(
    modelProvider: providerId,
    id: id,
    name: id,
    limitContext: limit,
    limitOutput: 4096,
    modalitiesInput: const ['text'],
    modalitiesOutput: const ['text'],
  );
}

WorkspaceModelSelectionWithConnectionEntity
_workspaceModelSelectionWithProvider({
  required String credentialModelId,
  required String modelId,
  required String providerId,
}) {
  final now = DateTime(2026);

  return WorkspaceModelSelectionWithConnectionEntity(
    workspaceModelSelection: .new(
      id: credentialModelId,
      modelId: modelId,
      createdAt: now,
      updatedAt: now,
      modelConnectionId: 'cred-1',
    ),
    modelConnection: .new(
      id: 'cred-1',
      name: 'Test Provider',
      modelId: providerId,
      createdAt: now,
      updatedAt: now,
      workspaceId: 'workspace-1',
      hasKey: true,
    ),
    modelsProvider: .new(
      id: providerId,
      name: providerId,
      type: ModelProvidersType.openai,
    ),
  );
}

class _FakeMessageRepository implements MessageRepository {
  final List<String> watchedConversationIds = [];
  int getMessagesByConversationCallCount = 0;
  final StreamController<List<MessageEntity>> _controller =
      StreamController<List<MessageEntity>>.broadcast();

  void emit(List<MessageEntity> messages) {
    _controller.add(messages);
  }

  Future<void> dispose() {
    return _controller.close();
  }

  @override
  Future<List<ConversationMessageSearchResult>> searchMessages({
    required String query,
    required Set<String> workspaceIds,
    required int limit,
    int offset = 0,
  }) async => const [];

  @override
  Future<MessageEntity> createMessage(MessageToCreate message) {
    throw UnimplementedError();
  }

  @override
  Future<bool> deleteMessage(String id, {String? conversationId}) {
    throw UnimplementedError();
  }

  @override
  Future<MessageEntity?> getMessageById(String id) {
    throw UnimplementedError();
  }

  @override
  Future<int> getMessageCountByConversation(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<List<MessageEntity>> getMessagesByConversation(
    String conversationId,
  ) async {
    getMessagesByConversationCallCount++;

    return const [];
  }

  @override
  Future<bool> bookmarkMessage({
    required String workspaceId,
    required String conversationId,
    required String messageId,
  }) => throw UnimplementedError();

  @override
  Future<bool> unbookmarkMessage({
    required String workspaceId,
    required String conversationId,
    required String messageId,
  }) => throw UnimplementedError();

  @override
  Stream<List<MessageBookmarkEntity>> watchBookmarkedMessages([
    String? workspaceId,
  ]) => throw UnimplementedError();

  @override
  Future<List<MessageEntity>> getTranscriptMessagesByConversation(
    String conversationId,
  ) async => const [];

  @override
  Stream<List<MessageEntity>> watchTranscriptMessagesByConversation(
    String conversationId,
  ) => Stream.value(const []);

  @override
  Future<List<MessageEntity>> getLatestAssistantMessagesByConversations(
    List<String> conversationIds,
  ) async {
    return const [];
  }

  @override
  Stream<MessageEntity?> watchLatestAssistantMessageByConversation(
    String conversationId,
  ) {
    return _controller.stream.map((messages) {
      for (final message in messages.reversed) {
        if (!message.isUser) {
          return message;
        }
      }

      return null;
    });
  }

  @override
  Future<List<MessageEntity>> getMessagesByConversationPaginated(
    String conversationId,
    int limit,
    int offset,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<List<MessageEntity>> getMessagesByStatus(
    String conversationId,
    MessageStatus status,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<List<MessageEntity>> getMessagesByType(
    String conversationId,
    MessageType messageType,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<List<MessageEntity>> getSystemMessages(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<List<MessageEntity>> getUserMessages(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<bool> messageExists(String id) {
    throw UnimplementedError();
  }

  @override
  Future<MessageEntity> patchMessage(
    String id,
    MessagePatch message, {
    String? conversationId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<bool> validateMessage(MessageToCreate message) {
    throw UnimplementedError();
  }

  @override
  Future<MessageEntity?> getLatestCompactionSummary(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<List<ToolCallApprovalBatchClaim>> claimToolCallBatch(
    Iterable<ToolCallApprovalBatchItem> items, {
    required bool approve,
  }) async {
    return const [];
  }

  @override
  Future<void> persistToolCallBatchResults(
    Iterable<ToolCallExecutionBatchUpdate> updates,
  ) async {
    final _ = updates;
  }

  @override
  Stream<List<MessageEntity>> watchMessagesByConversation(
    String conversationId,
  ) {
    watchedConversationIds.add(conversationId);

    return _controller.stream;
  }
}

class _FakeWorkspaceModelSelectionRepository({
  final WorkspaceModelSelectionWithConnectionEntity? selectedModel,
}) implements WorkspaceModelSelectionRepository {
  @override
  Future<void> createWorkspaceModelSelections(
    List<WorkspaceModelSelectionToCreate> workspaceModelSelections,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<WorkspaceModelSelectionWithConnectionEntity?>
  getWorkspaceModelSelectionById(String id) async {
    return selectedModel;
  }

  @override
  Future<WorkspaceModelSelectionWithConnectionEntity?> getById(String id) =>
      getWorkspaceModelSelectionById(id);

  @override
  Future<void> updateToolSamplingPolicy(
    String selectionId,
    ToolSamplingPolicy? policy,
  ) => throw UnimplementedError();

  @override
  Future<List<WorkspaceModelSelectionWithConnectionEntity>>
  getWorkspaceModelSelections(WorkspaceModelSelectionFilter filter) {
    throw UnimplementedError();
  }

  @override
  Stream<List<WorkspaceModelSelectionWithConnectionEntity>>
  watchWorkspaceModelSelections(WorkspaceModelSelectionFilter filter) {
    throw UnimplementedError();
  }

  @override
  Stream<List<WorkspaceModelSelectionWithConnectionEntity>> watch(
    String workspaceId,
  ) {
    throw UnimplementedError();
  }
}

class _FakeApiModelRepository({required final List<ApiModelEntity> models})
    implements ApiModelRepository {
  @override
  Future<List<ApiModelEntity>> getAllModels() async => models;

  @override
  Future<ApiModelEntity?> getModelByProviderAndModelId(
    String providerId,
    String modelId,
  ) async {
    return models
        .where(
          (model) => model.modelProvider == providerId && model.id == modelId,
        )
        .firstOrNull;
  }

  @override
  Future<List<ApiModelEntity>> getModelsByProvider(String providerId) async {
    return [
      for (final model in models)
        if (model.modelProvider == providerId) model,
    ];
  }

  @override
  Stream<List<ApiModelEntity>> watchModelsByProvider(String providerId) {
    return Stream.value([
      for (final model in models)
        if (model.modelProvider == providerId) model,
    ]);
  }

  @override
  Future<List<ApiModelProviderEntity>> getAllProviders() {
    throw UnimplementedError();
  }

  @override
  Stream<List<ApiModelProviderEntity>> watchAllProviders() {
    throw UnimplementedError();
  }

  @override
  Future<List<ApiModelProviderEntity>> getProvidersByType(String type) {
    throw UnimplementedError();
  }

  Future<List<ApiModelProviderEntity>> batchUpsertProviders(
    List<ApiModelProviderEntity> _,
  ) {
    throw UnimplementedError();
  }

  Future<List<ApiModelEntity>> batchUpsertModels(List<ApiModelEntity> _) {
    throw UnimplementedError();
  }

  @override
  Future<void> replaceAllData({
    required List<ApiModelProviderEntity> providers,
    required List<ApiModelEntity> models,
  }) {
    throw UnimplementedError();
  }
}
