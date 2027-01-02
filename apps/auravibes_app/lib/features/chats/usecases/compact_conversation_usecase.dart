// ignore_for_file: implementation_imports
// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing helpers remain top-level for local feature use.
import 'dart:convert';

import 'package:auravibes_app/data/repositories/conversation_repository.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/compaction_settings.dart';
import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/enums/message_type.dart';
import 'package:auravibes_app/domain/enums/tool_call_result_status.dart';
import 'package:auravibes_app/domain/exceptions/compaction_exception.dart';
import 'package:auravibes_app/features/chats/providers/chatbot_service_provider.dart';
import 'package:auravibes_app/features/chats/providers/cloud_conversation_provider.dart';
import 'package:auravibes_app/features/chats/providers/cloud_turn_provider.dart';
import 'package:auravibes_app/features/chats/providers/compaction_execution_runtime.dart';
import 'package:auravibes_app/features/chats/providers/conversation_providers.dart';
import 'package:auravibes_app/features/chats/providers/conversation_repository_provider.dart';
import 'package:auravibes_app/features/chats/providers/model_usage_provider.dart';
import 'package:auravibes_app/features/chats/services/chatbot/build_prompt_chat_messages.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_compaction_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/record_model_usage_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/select_compaction_range_usecase.dart';
import 'package:auravibes_app/features/models/models/model_stores.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart'
    as model_repositories;
import 'package:auravibes_app/features/models/providers/model_store_providers.dart';
import 'package:auravibes_app/features/settings/providers/compaction_settings_provider.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    show
        AgentContextProvenance,
        ChatMessage,
        ChatResult,
        activateSkillToolName,
        conversationCompactionRequestPrompt,
        conversationCompactionSystemPrompt,
        requireCompactionSummary;
import 'package:riverpod/src/providers/provider.dart';

typedef _LocalCompactionRequest = ({
  ConversationRepository conversations,
  Future<ModelSelectionStore> Function(String workspaceId) getModelStore,
  MessageRepository messagesRepository,
  SelectCompactionRangeUsecase selectRange,
  Future<ApiModelEntity?> Function(String providerId, String modelId)?
  getApiModel,
  Future<CompactionSettings> Function(String workspaceId)?
  getCompactionSettings,
  String conversationId,
  CompactionTrigger trigger,
});

typedef _CompactionInput = ({
  List<ChatMessage> chatHistory,
  List<MessageEntity> messages,
  CompactionRange range,
});
typedef _CompactionModelSettings = ({
  ApiModelEntity? apiModel,
  CompactionModelOverride? modelOverride,
});
typedef _CompactionModelIdentity = ({String providerId, String modelId});

typedef _CompactionSummaryPersistence = ({
  String conversationId,
  String summaryText,
  CompactionRange range,
  CompactionTrigger trigger,
  String providerId,
  String modelId,
});

_CompactionModelIdentity _compactionModelIdentity(
  WorkspaceModelSelectionWithConnectionEntity model,
) => (
  providerId: model.modelsProvider.id,
  modelId: model.workspaceModelSelection.modelId,
);

_CompactionModelSettings _createCompactionModelSettings(
  ApiModelEntity? apiModel,
  CompactionSettings settings,
  _CompactionModelIdentity identity,
) => (
  apiModel: apiModel,
  modelOverride:
      settings.modelOverrides['${identity.providerId}/${identity.modelId}'],
);

List<MessageEntity> _messagesInCompactionRange(
  List<MessageEntity> messages,
  CompactionRange range,
) =>
    messages.where((message) => range.messageIds.contains(message.id)).toList();

Future<_CompactionModelSettings?> _loadCompactionModelSettings(
  _LocalCompactionRequest request,
  ConversationEntity conversation,
  WorkspaceModelSelectionWithConnectionEntity model,
) async {
  final getApiModel = request.getApiModel;
  final getSettings = request.getCompactionSettings;
  if (getApiModel == null || getSettings == null) return null;

  try {
    final identity = _compactionModelIdentity(model);

    return _createCompactionModelSettings(
      await getApiModel(identity.providerId, identity.modelId),
      await getSettings(conversation.workspaceId),
      identity,
    );
  } on Exception {
    return null;
  }
}

class const CompactConversationUsecase({
  required final CompactionExecutionRuntime compactionExecution,
  final MessageRepository? messageRepository,
  final ConversationRepository? conversationRepository,
  final Future<ModelSelectionStore> Function(String workspaceId)?
  modelSelectionStore,
  final ChatbotService? chatbotService,
  final RecordModelUsageUsecase? recordModelUsageUsecase,
  final SelectCompactionRangeUsecase? selectCompactionRangeUsecase,
  final Future<ApiModelEntity?> Function(String providerId, String modelId)?
  getApiModel,
  final Future<CompactionSettings> Function(String workspaceId)?
  getCompactionSettings,
  final CloudCompactionUsecase? cloudCompaction,
  final Future<ConversationEntity?> Function(String id)? cloudConversation,
}) {
  static const String _failureMessageKey =
      LocaleKeys.compaction_errors_auto_blocked;
  static const BuildPromptChatMessages _buildPromptChatMessages = .new();

  Future<CompactionExecutionState> call({
    required String conversationId,
    required CompactionTrigger trigger,
  }) async {
    final cloud = cloudCompaction;
    if (cloud != null) {
      return await _compactCloud(
        cloud: cloud,
        conversationId: conversationId,
        trigger: trigger,
      );
    }

    return await _compactLocal(
      conversationId: conversationId,
      trigger: trigger,
    );
  }

  Future<String> _generateSummary(
    WorkspaceModelSelectionWithConnectionEntity model,
    List<ChatMessage> chatHistory,
    String conversationId,
    CompactionTrigger trigger,
  ) async {
    final service = chatbotService;
    if (service == null) {
      throw StateError('Local chatbot service unavailable');
    }
    final summaryStream = _summaryStream(
      service,
      model,
      chatHistory,
      conversationId,
      trigger,
    );

    return requireCompactionSummary(await _collectSummaryText(summaryStream));
  }

  Future<String> _generateCompactionSummaryText(
    _LocalCompactionRequest request,
    WorkspaceModelSelectionWithConnectionEntity model,
    _CompactionInput input,
  ) async {
    final conversationId = request.conversationId;
    final trigger = request.trigger;
    final summary = await _generateCompactionSummary(
      model,
      input.chatHistory,
      conversationId: conversationId,
      trigger: trigger,
    );

    return _appendDurableSkillActivations(
      summary,
      _durableSkillActivations(input.messages),
    );
  }

  Future<String> _collectSummaryText(
    Stream<ChatResult<ChatMessage>> stream,
  ) async {
    final chunks = <String>[];
    await for (final chunk in stream) {
      chunks.add(chunk.output.text);
    }

    return chunks.join();
  }

  Future<String> _persistCompactionSummary(
    _CompactionSummaryPersistence persistence,
  ) async {
    final metadata = _compactionSummaryMetadata(
      persistence.range,
      persistence.trigger,
      persistence.providerId,
      persistence.modelId,
    );
    final repository = messageRepository;
    if (repository == null) {
      throw StateError('Local message repository unavailable');
    }

    final created = await _createCompactionSummaryMessage(
      repository,
      persistence.conversationId,
      persistence.summaryText,
      metadata,
    );
    await _markCompactionMessageSent(repository, created.id);

    return created.id;
  }

  Future<MessageEntity> _createCompactionSummaryMessage(
    MessageRepository repository,
    String conversationId,
    String summaryText,
    MessageMetadataEntity metadata,
  ) => repository.createMessage(
    .new(
      conversationId: conversationId,
      content: summaryText,
      messageType: MessageType.system,
      isUser: false,
      status: MessageStatus.sending,
      metadata: jsonEncode(metadata.toJson()),
    ),
  );

  MessageMetadataEntity _compactionSummaryMetadata(
    CompactionRange range,
    CompactionTrigger trigger,
    String providerId,
    String modelId,
  ) => MessageMetadataEntity(
    metadataVersion: 2,
    isCompactionSummary: true,
    compactionKind: trigger == CompactionTrigger.auto
        ? CompactionKind.auto
        : CompactionKind.manual,
    compactedFromMessageId: range.fromMessageId,
    compactedThroughMessageId: range.throughMessageId,
    compactedMessageIds: range.messageIds,
    compactionCreatedAt: .now(),
    compactionProviderId: providerId,
    compactionModelId: modelId,
  );

  Future<void> _markCompactionMessageSent(
    MessageRepository repository,
    String messageId,
  ) async {
    final _ = await repository.patchMessage(
      messageId,
      const MessagePatch(status: .sent),
    );
  }

  Future<void> _persistRequiredFailureMessage({
    required String conversationId,
  }) async {
    final repository = messageRepository;
    if (repository == null) {
      throw StateError('Local message repository unavailable');
    }
    final created = await _createFailureMessage(repository, conversationId);
    final _ = await repository.patchMessage(
      created.id,
      const MessagePatch(status: .error),
    );
  }

  Future<MessageEntity> _createFailureMessage(
    MessageRepository repository,
    String conversationId,
  ) => repository.createMessage(
    .new(
      conversationId: conversationId,
      content: _failureMessageKey,
      messageType: MessageType.system,
      isUser: false,
      status: MessageStatus.sending,
    ),
  );
}

extension on CompactConversationUsecase {
  Stream<ChatResult<ChatMessage>> _summaryStream(
    ChatbotService service,
    WorkspaceModelSelectionWithConnectionEntity model,
    List<ChatMessage> chatHistory,
    String conversationId,
    CompactionTrigger trigger,
  ) {
    final responseStream = service.sendMessage(
      model,
      chatHistory,
      options: ChatbotMessageOptions(
        interactive: trigger != CompactionTrigger.auto,
      ),
    );
    final recorder = recordModelUsageUsecase;
    if (recorder == null) return responseStream;

    return recorder.trackRequest(
      request: (
        conversationId: conversationId,
        providerId: model.modelsProvider.id,
        modelId: model.workspaceModelSelection.modelId,
        requestKind: .compaction,
      ),
      stream: responseStream,
    );
  }

  Future<CompactionExecutionState> _compactCloud({
    required CloudCompactionUsecase cloud,
    required String conversationId,
    required CompactionTrigger trigger,
  }) async {
    final getCloudConversation = cloudConversation;
    if (getCloudConversation == null) {
      throw StateError('Cloud conversation dependency unavailable');
    }
    final conversation = await getCloudConversation(conversationId);
    if (conversation == null) throw const CompactionUnavailableException();
    if (conversation.modelId == null) {
      throw const CompactionNoModelSelectedException();
    }

    return await cloud(conversation: conversation, trigger: trigger);
  }

  Future<CompactionExecutionState> _compactLocal({
    required String conversationId,
    required CompactionTrigger trigger,
  }) {
    final dependencies = _requiredLocalDependencies();
    final startedAt = DateTime.now();
    final executionState = _runningState(conversationId, trigger, startedAt);
    final request = _localCompactionRequest(
      dependencies,
      conversationId,
      trigger,
    );

    return compactionExecution.run(
      runningState: executionState,
      operation: () => _completeLocalCompaction(this, request, startedAt),
    );
  }

  CompactionExecutionState _runningState(
    String conversationId,
    CompactionTrigger trigger,
    DateTime startedAt,
  ) => .new(
    conversationId: conversationId,
    trigger: trigger,
    startedAt: startedAt,
    status: CompactionExecutionStatus.running,
  );

  ({
    ConversationRepository conversations,
    MessageRepository messagesRepository,
    Future<ModelSelectionStore> Function(String workspaceId) getModelStore,
    SelectCompactionRangeUsecase selectRange,
    Future<ApiModelEntity?> Function(String providerId, String modelId)?
    getApiModel,
    Future<CompactionSettings> Function(String workspaceId)?
    getCompactionSettings,
  })
  _requiredLocalDependencies() {
    final conversations = this.conversationRepository;
    final getModelStore = this.modelSelectionStore;
    final messagesRepository = this.messageRepository;
    final selectRange = selectCompactionRangeUsecase;
    if (conversations == null ||
        getModelStore == null ||
        messagesRepository == null ||
        selectRange == null) {
      throw StateError('Local compaction dependencies unavailable');
    }

    return (
      conversations: conversations,
      messagesRepository: messagesRepository,
      getModelStore: getModelStore,
      selectRange: selectRange,
      getApiModel: getApiModel,
      getCompactionSettings: getCompactionSettings,
    );
  }

  Future<void> _executeLocalCompaction(_LocalCompactionRequest request) async {
    final conversation = await request.conversations.getConversationById(
      request.conversationId,
    );
    if (conversation == null) {
      throw const CompactionUnavailableException();
    }

    final foundModel = await _findCompactionModel(request, conversation);
    final input = await _buildCompactionInput(
      request,
      conversation,
      foundModel,
    );
    await _persistGeneratedSummary(this, request, foundModel, input);
  }

  Future<_CompactionInput> _buildCompactionInput(
    _LocalCompactionRequest request,
    ConversationEntity conversation,
    WorkspaceModelSelectionWithConnectionEntity model,
  ) async {
    final messages = await request.messagesRepository.getMessagesByConversation(
      conversation.id,
    );
    final range = await _selectCompactionRange(
      request,
      conversation,
      model,
      messages,
    );
    if (range == null) throw const CompactionUnsafeException();
    final compactableMessages = _messagesInCompactionRange(messages, range);

    return (
      chatHistory: await _buildCompactionPrompt(compactableMessages),
      messages: compactableMessages,
      range: range,
    );
  }

  Future<CompactionRange?> _selectCompactionRange(
    _LocalCompactionRequest request,
    ConversationEntity conversation,
    WorkspaceModelSelectionWithConnectionEntity model,
    List<MessageEntity> messages,
  ) async {
    final settings = await _loadCompactionModelSettings(
      request,
      conversation,
      model,
    );

    return request.selectRange(
      messages,
      apiModel: settings?.apiModel,
      modelOverride: settings?.modelOverride,
    );
  }

  Future<WorkspaceModelSelectionWithConnectionEntity> _findCompactionModel(
    _LocalCompactionRequest request,
    ConversationEntity conversation,
  ) async {
    final modelId = conversation.modelId;
    if (modelId == null) {
      throw const CompactionNoModelSelectedException();
    }

    final model = await (await request.getModelStore(conversation.workspaceId))
        .getById(modelId);
    if (model == null) throw const CompactionModelMissingException();

    return model;
  }

  Future<String> _generateCompactionSummary(
    WorkspaceModelSelectionWithConnectionEntity model,
    List<ChatMessage> chatHistory, {
    required String conversationId,
    required CompactionTrigger trigger,
  }) async {
    try {
      return await _generateSummary(
        model,
        chatHistory,
        conversationId,
        trigger,
      );
    } on Exception catch (error, stackTrace) {
      if (trigger == CompactionTrigger.auto) {
        await _persistRequiredFailureMessage(conversationId: conversationId);
      }

      Error.throwWithStackTrace(
        CompactionFailedException(cause: error),
        stackTrace,
      );
    }
  }
}

Future<List<ChatMessage>> _buildCompactionPrompt(
  List<MessageEntity> messages,
) async => [
  ChatMessage(
    role: .system,
    content: conversationCompactionSystemPrompt,
    metadata: AgentContextProvenance.applicationPrompt.withMetadata(const {}),
  ),
  ...await CompactConversationUsecase._buildPromptChatMessages.call(messages),
  ChatMessage(
    role: .user,
    content: conversationCompactionRequestPrompt,
    metadata: AgentContextProvenance.applicationPrompt.withMetadata(const {}),
  ),
];

Future<void> _persistGeneratedSummary(
  CompactConversationUsecase usecase,
  _LocalCompactionRequest request,
  WorkspaceModelSelectionWithConnectionEntity model,
  _CompactionInput input,
) async {
  final summaryText = await usecase._generateCompactionSummaryText(
    request,
    model,
    input,
  );
  final persistence = _compactionSummaryPersistence(
    request,
    model,
    input,
    summaryText,
  );
  final summaryId = await usecase._persistCompactionSummary(persistence);
  await _activateCompactionCheckpoint(request, summaryId);
}

_CompactionSummaryPersistence _compactionSummaryPersistence(
  _LocalCompactionRequest request,
  WorkspaceModelSelectionWithConnectionEntity model,
  _CompactionInput input,
  String summaryText,
) => (
  conversationId: request.conversationId,
  summaryText: summaryText,
  range: input.range,
  trigger: request.trigger,
  providerId: model.modelsProvider.id,
  modelId: model.workspaceModelSelection.modelId,
);

Future<void> _activateCompactionCheckpoint(
  _LocalCompactionRequest request,
  String checkpointId,
) async {
  final _ = await request.conversations.patchConversation(
    request.conversationId,
    .new(activeCompactionCheckpointId: checkpointId),
  );
}

String _appendDurableSkillActivations(
  String summary,
  Iterable<String> activations,
) {
  final uniqueActivations = <String>{
    for (final activation in activations)
      if (activation.isNotEmpty) activation,
  };
  if (uniqueActivations.isEmpty) return summary;

  return '$summary\n\n<durable_skill_activations>\n'
      '${uniqueActivations.join('\n\n')}\n'
      '</durable_skill_activations>';
}

List<String> _durableSkillActivations(Iterable<MessageEntity> messages) {
  final latestBySkill = <String, String>{};
  for (final message in messages) {
    _collectDurableSkillActivations(
      latestBySkill,
      message.metadata?.toolCalls ?? const <MessageToolCallEntity>[],
    );
  }

  return latestBySkill.values.toList(growable: false);
}

void _collectDurableSkillActivations(
  Map<String, String> latestBySkill,
  Iterable<MessageToolCallEntity> toolCalls,
) {
  for (final toolCall in toolCalls) {
    final activation = _durableSkillActivation(toolCall);
    if (activation == null) continue;
    latestBySkill[activation.key] = activation.response;
  }
}

({String key, String response})? _durableSkillActivation(
  MessageToolCallEntity toolCall,
) {
  if (!_isSuccessfulSkillActivation(toolCall)) return null;
  final response = _skillActivationResponse(toolCall);
  if (response == null) return null;

  return (key: _skillActivationKey(toolCall), response: response);
}

bool _isSuccessfulSkillActivation(MessageToolCallEntity toolCall) =>
    toolCall.name == activateSkillToolName &&
    toolCall.resultStatus == ToolCallResultStatus.success;

String? _skillActivationResponse(MessageToolCallEntity toolCall) {
  final response = toolCall.responseRaw;
  if (response == null || !response.startsWith('<skill_content ')) {
    return null;
  }

  return response;
}

String _skillActivationKey(MessageToolCallEntity toolCall) {
  final slug = toolCall.arguments['slug'];

  return slug is String && slug.isNotEmpty ? slug : toolCall.id;
}

Future<CompactionExecutionState> _completeLocalCompaction(
  CompactConversationUsecase usecase,
  _LocalCompactionRequest request,
  DateTime startedAt,
) async {
  await usecase._executeLocalCompaction(request);

  return _successState(request.conversationId, request.trigger, startedAt);
}

_LocalCompactionRequest _localCompactionRequest(
  ({
    ConversationRepository conversations,
    MessageRepository messagesRepository,
    Future<ModelSelectionStore> Function(String workspaceId) getModelStore,
    SelectCompactionRangeUsecase selectRange,
    Future<ApiModelEntity?> Function(String providerId, String modelId)?
    getApiModel,
    Future<CompactionSettings> Function(String workspaceId)?
    getCompactionSettings,
  })
  dependencies,
  String conversationId,
  CompactionTrigger trigger,
) => (
  conversations: dependencies.conversations,
  getModelStore: dependencies.getModelStore,
  messagesRepository: dependencies.messagesRepository,
  selectRange: dependencies.selectRange,
  getApiModel: dependencies.getApiModel,
  getCompactionSettings: dependencies.getCompactionSettings,
  conversationId: conversationId,
  trigger: trigger,
);

CompactionExecutionState _successState(
  String conversationId,
  CompactionTrigger trigger,
  DateTime startedAt,
) => CompactionExecutionState(
  conversationId: conversationId,
  trigger: trigger,
  startedAt: startedAt,
  status: .success,
);

final ProviderFamily<CompactConversationUsecase, String>
compactConversationUsecaseProvider =
    Provider.family<CompactConversationUsecase, String>((ref, workspaceId) {
      final isCloud =
          ref
              .watch(workspaceSessionForRouteProvider(workspaceId))
              .requireValue
              .cloud !=
          null;
      if (isCloud) {
        final execution = ref.watch(compactionExecutionRuntimeProvider);
        final conversations = ref
            .watch(cloudConversationUsecaseProvider(workspaceId))
            .value;
        final turns = ref.watch(cloudTurnUsecaseProvider(workspaceId)).value;
        if (conversations == null || turns == null) {
          throw StateError('Cloud compaction dependencies unavailable');
        }

        return CompactConversationUsecase(
          compactionExecution: execution,
          cloudCompaction: .new(
            conversations: conversations,
            turns: turns,
            execution: execution,
          ),
          cloudConversation: (id) => ref.read(
            conversationByIdStreamProvider(
              workspaceId,
              conversationId: id,
            ).future,
          ),
        );
      }

      return CompactConversationUsecase(
        compactionExecution: ref.watch(compactionExecutionRuntimeProvider),
        messageRepository: ref.watch(messageRepositoryProvider),
        conversationRepository: ref.watch(conversationRepositoryProvider),
        modelSelectionStore: (workspaceId) =>
            ref.read(modelSelectionStoreProvider(workspaceId).future),
        chatbotService: ref.watch(chatbotServiceProvider),
        recordModelUsageUsecase: ref.watch(recordModelUsageUsecaseProvider),
        selectCompactionRangeUsecase: ref.watch(
          selectCompactionRangeUsecaseProvider,
        ),
        getApiModel: (providerId, modelId) => ref
            .read(model_repositories.apiModelRepositoryProvider)
            .getModelByProviderAndModelId(providerId, modelId),
        getCompactionSettings: (workspaceId) =>
            ref.read(compactionSettingsProvider(workspaceId).future),
      );
    });
