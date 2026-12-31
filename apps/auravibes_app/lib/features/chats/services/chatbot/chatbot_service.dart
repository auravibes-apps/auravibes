// Required: Existing thresholds and limits use numeric values.
// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing code repeats lookups where extraction adds noise.
import 'dart:convert';

import 'package:auravibes_app/data/repositories/service_connection_repository.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/features/chats/agent_adapters/chat_a2ui_genui_adapter.dart';
import 'package:auravibes_app/features/chats/models/chat_a2ui_message_state.dart';
import 'package:auravibes_app/features/chats/notifiers/chat_a2ui_runtime.dart';
import 'package:auravibes_app/features/chats/services/chatbot/provider_factory.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/services/oauth_credential_service.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:genkit/genkit.dart' hide FinishReason;
import 'package:schemantic/schemantic.dart';

class ChatbotService({
  required ServiceConnectionRepository serviceConnectionRepository,
  OAuthCredentialService? oauthCredentialService,
  ProviderFactory? providerFactory,
  final Future<bool> Function(
    WorkspaceModelSelectionWithConnectionEntity,
    String, {
    required bool interactive,
  })?
  authorizeSharing,
}) {
  final ProviderFactory _providerFactory =
      providerFactory ??
      ProviderFactory(
        serviceConnectionRepository: serviceConnectionRepository,
        resolveOAuthAccessToken: oauthCredentialService?.getValidAccessToken,
      );

  Stream<ChatResult<ChatMessage>> sendMessage(
    WorkspaceModelSelectionWithConnectionEntity chatProvider,
    List<ChatMessage> history, {
    ChatbotMessageOptions options = const ChatbotMessageOptions(),
    ChatA2uiRuntime? a2uiRuntime,
  }) => _authorizedSend(
    chatProvider,
    _messageRequest(chatProvider, history, options, a2uiRuntime),
  );

  Future<String> generateTitle(
    WorkspaceModelSelectionWithConnectionEntity chatProvider,
    String firstMessage,
  ) {
    return streamTitle(chatProvider, firstMessage).last;
  }

  Stream<String> streamTitle(
    WorkspaceModelSelectionWithConnectionEntity chatProvider,
    String firstMessage,
  ) => _streamTitle((
    service: this,
    chatProvider: chatProvider,
    firstMessage: firstMessage,
  ));

  static String generateFallbackTitle(String message) =>
      fallbackConversationTitle(message);

  Future<void> _authorize(
    WorkspaceModelSelectionWithConnectionEntity config, {
    required bool interactive,
  }) async {
    final allowed = await authorizeSharing?.call(
      config,
      _providerFactory.destinationUrl(config),
      interactive: interactive,
    );
    if (allowed != true) throw const ChatSharingDeniedException();
  }

  Stream<ChatResult<ChatMessage>> _authorizedSend(
    WorkspaceModelSelectionWithConnectionEntity config,
    _SendMessageRequest request,
  ) =>
      Stream.fromFuture(_authorize(config, interactive: true))
          .asyncExpand((_) => _sendMessage(request));

  _SendMessageRequest _messageRequest(
    WorkspaceModelSelectionWithConnectionEntity chatProvider,
    List<ChatMessage> history,
    ChatbotMessageOptions options,
    ChatA2uiRuntime? a2uiRuntime,
  ) => (
    service: this,
    chatProvider: chatProvider,
    history: history,
    tools: options.tools,
    transcriptContextEntries: options.transcriptContextEntries,
    sessionId: options.sessionId,
    reasoningConfiguration: options.reasoningConfiguration,
    a2uiRuntime: a2uiRuntime,
  );

  Stream<ChatResult<ChatMessage>> _streamGenerationEvents(
    Stream<ChatA2uiGenerationEvent> events,
    ChatA2uiRuntime? runtime,
    StringBuffer pendingThinking,
  ) async* {
    await for (final event in events) {
      yield* _streamGenerationEvent(event, runtime, pendingThinking);
    }
    if (pendingThinking.isNotEmpty) {
      yield ChatResult<ChatMessage>(
        output: const ChatMessage(role: .model),
        thinking: pendingThinking.toString(),
      );
    }
  }

  Stream<ChatResult<ChatMessage>> _streamGenerationEvent(
    ChatA2uiGenerationEvent event,
    ChatA2uiRuntime? runtime,
    StringBuffer pendingThinking,
  ) => switch (event) {
    ChatA2uiMessageEvent(:final message) => _streamA2uiMessage(
      runtime,
      message,
    ),
    ChatA2uiInvalidEvent(
      :final issue,
      :final wireSurfaceId,
      :final diagnosticPayloadJson,
    ) =>
      _streamA2uiIssue(runtime, issue, wireSurfaceId, diagnosticPayloadJson),
    ChatA2uiTextEvent(:final text) => _streamTextEvent(text, pendingThinking),
  };
}

final class const ChatSharingDeniedException() implements Exception {
  String get localizationKey => LocaleKeys.chat_sharing_denied;

  @override
  String toString() => localizationKey;
}

class const ChatbotMessageOptions({
  final List<AgentTranscriptContextEntry> transcriptContextEntries = const [],
  final List<ToolSpec>? tools,
  final String? sessionId,
  final ReasoningConfiguration? reasoningConfiguration,
});

typedef _SendMessageRequest = ({
  ChatbotService service,
  WorkspaceModelSelectionWithConnectionEntity chatProvider,
  List<AgentTranscriptContextEntry> transcriptContextEntries,
  List<ChatMessage> history,
  List<ToolSpec>? tools,
  String? sessionId,
  ReasoningConfiguration? reasoningConfiguration,
  ChatA2uiRuntime? a2uiRuntime,
});

typedef _TitleRequest = ({
  ChatbotService service,
  WorkspaceModelSelectionWithConnectionEntity chatProvider,
  String firstMessage,
});

typedef _GenerationStreamRequest = ({
  Genkit ai,
  UntypedModelRef model,
  Object? config,
  List<Message> messages,
  List<Tool<Map<String, Object?>, Object?>>? tools,
});

Stream<ChatResult<ChatMessage>> _sendMessage(
  _SendMessageRequest request,
) async* {
  final responseStream = await _createResponseStream(request);
  yield* _streamResponse(request, responseStream);
  yield* _streamFinalResponse(request, responseStream);
}

Future<ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>>
_createResponseStream(_SendMessageRequest request) async {
  final ai = await request.service._providerFactory.createGenkit(
    request.chatProvider,
    transcriptContextEntries: request.transcriptContextEntries,
    sessionId: request.sessionId,
    reasoningConfiguration: request.reasoningConfiguration,
  );

  return _generationStream(request, ai);
}

Stream<ChatResult<ChatMessage>> _streamResponse(
  _SendMessageRequest request,
  ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
  responseStream,
) => _streamGeneratedResponse(
  request.service,
  responseStream,
  request.a2uiRuntime,
  .new(),
);

Stream<ChatResult<ChatMessage>> _streamFinalResponse(
  _SendMessageRequest request,
  ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
  responseStream,
) async* {
  final finalResponse = await responseStream.onResult;
  _throwFinalResponseError(finalResponse);
  request.a2uiRuntime?.commitCurrentMessage();
  yield request.service._withA2uiState(
    request.service._finalChatResult(finalResponse),
    request.a2uiRuntime,
  );
}

void _throwFinalResponseError(GenerateResult<Object?> finalResponse) {
  final responseError = finalResponse.error;
  if (responseError == null) return;
  final cause = finalResponse.cause;
  if (cause is AgentRateLimitRetryException) throw cause;
  throw GenkitException(
    responseError.message,
    details: _responseErrorDetails(finalResponse),
    cause: cause,
  );
}

String? _responseErrorDetails(GenerateResult<Object?> finalResponse) {
  final cause = finalResponse.cause;
  final causeDetails = cause is GenkitException ? cause.details?.trim() : null;
  if (causeDetails?.isNotEmpty == true) return causeDetails;

  final responseDetails = finalResponse.error?.details;

  return responseDetails?.isNotEmpty == true
      ? jsonEncode(responseDetails)
      : null;
}

Stream<ChatResult<ChatMessage>> _streamGeneratedResponse(
  ChatbotService service,
  ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
  responseStream,
  ChatA2uiRuntime? runtime,
  StringBuffer pendingThinking,
) {
  final generationEvents = responseStream
      .map<String>((chunk) => _collectThinking(chunk, pendingThinking))
      .transform(const ChatA2uiParserTransformer());

  return service._streamGenerationEvents(
    generationEvents,
    runtime,
    pendingThinking,
  );
}

ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
_generationStream(_SendMessageRequest request, Genkit ai) =>
    _generateStream(ai, request);

ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
_generateStream(Genkit ai, _SendMessageRequest request) {
  final factory = request.service._providerFactory;
  final provider = request.chatProvider;

  return _generateStreamRequest((
    ai: ai,
    model: factory.getModelReference(provider),
    config: factory.getGenerationConfig(
      provider,
      request.reasoningConfiguration,
    ),
    messages: _genkitHistory(request),
    tools: request.service._defineGenkitTools(ai, request.tools),
  ));
}

ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
_generateStreamRequest(_GenerationStreamRequest request) =>
    request.ai.generateStream<Object?, Object?>(
      model: request.model,
      config: request.config,
      messages: request.messages,
      tools: request.tools,
      returnToolRequests: true,
    );

List<Message> _genkitHistory(_SendMessageRequest request) => [
  ChatMessage(
    role: .system,
    content: toolCallNarrationInstruction,
    metadata: AgentContextProvenance.applicationPrompt.withMetadata(const {}),
  ),
  ...request.history,
].map(request.service._toGenkitMessage).toList();

String _collectThinking(
  GenerateResponseChunk<Object?> chunk,
  StringBuffer pendingThinking,
) {
  final thinking = _requestThinking(chunk);
  if (thinking != null) pendingThinking.write(thinking);

  return chunk.text;
}

String? _requestThinking(GenerateResponseChunk<Object?> chunk) {
  final thinking = StringBuffer();
  for (final part in chunk.content) {
    final reasoning = part.reasoning;
    if (reasoning != null && reasoning.isNotEmpty) thinking.write(reasoning);
  }

  return thinking.isEmpty ? null : thinking.toString();
}

Stream<String> _streamTitle(_TitleRequest request) async* {
  try {
    await request.service._authorize(request.chatProvider, interactive: false);
    final responseStream = await _titleStream(request);
    yield* _streamTitleEvents(responseStream, request.firstMessage);
    yield* _titleFallbackIfError(responseStream.onResult, request.firstMessage);
  } on Exception catch (_) {
    yield fallbackConversationTitle(request.firstMessage);
  }
}

Stream<String> _streamTitleEvents(
  ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
  responseStream,
  String firstMessage,
) async* {
  final accumulatedTitle = StringBuffer();
  await for (final event in responseStream) {
    accumulatedTitle.write(event.text);
    yield normalizeConversationTitle(accumulatedTitle.toString(), firstMessage);
  }
}

Stream<String> _titleFallbackIfError(
  Future<GenerateResult<Object?>> responseFuture,
  String firstMessage,
) async* {
  if ((await responseFuture).error != null) {
    yield fallbackConversationTitle(firstMessage);
  }
}

Future<ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>>
_titleStream(_TitleRequest request) async {
  final ai = await request.service._providerFactory.createGenkit(
    request.chatProvider,
  );

  return _createTitleStream(ai, request);
}

ActionStream<GenerateResponseChunk<Object?>, GenerateResult<Object?>>
_createTitleStream(Genkit ai, _TitleRequest request) {
  final factory = request.service._providerFactory;

  return ai.generateStream<Object?, Object?>(
    model: factory.getModelReference(request.chatProvider),
    prompt: conversationTitlePrompt(request.firstMessage),
    messages: [_titleSystemMessage()],
  );
}

Message _titleSystemMessage() => Message(
  role: .system,
  content: [TextPart(text: conversationTitleSystemPrompt)],
  metadata: AgentContextProvenance.applicationPrompt.withMetadata(const {}),
);

extension on ChatbotService {
  Stream<ChatResult<ChatMessage>> _streamA2uiMessage(
    ChatA2uiRuntime? runtime,
    ChatA2uiProtocolMessage message,
  ) async* {
    if (runtime == null || !runtime.enabled) return;

    yield const ChatResult<ChatMessage>(
      output: ChatMessage(role: .model),
      metadata: {'a2uiPresent': true},
    );
    runtime.addProtocolMessage(message);
  }

  Stream<ChatResult<ChatMessage>> _streamA2uiIssue(
    ChatA2uiRuntime? runtime,
    ChatA2uiSurfaceIssue issue,
    String? wireSurfaceId,
    String? diagnosticPayloadJson,
  ) async* {
    if (runtime == null || !runtime.enabled) return;

    yield const ChatResult<ChatMessage>(
      output: ChatMessage(role: .model),
      metadata: {'a2uiPresent': true},
    );
    runtime.recordIssue(
      issue,
      surfaceId: wireSurfaceId,
      diagnosticPayloadJson: diagnosticPayloadJson,
    );
  }

  Stream<ChatResult<ChatMessage>> _streamTextEvent(
    String text,
    StringBuffer pendingThinking,
  ) async* {
    if (text.isEmpty) return;
    yield ChatResult<ChatMessage>(
      output: ChatMessage(role: .model, content: text),
      thinking: _takeThinking(pendingThinking),
    );
  }

  String? _takeThinking(StringBuffer pendingThinking) {
    if (pendingThinking.isEmpty) return null;

    final thinking = pendingThinking.toString();
    pendingThinking.clear();

    return thinking;
  }

  ChatResult<ChatMessage> _withA2uiState(
    ChatResult<ChatMessage> result,
    ChatA2uiRuntime? runtime,
  ) {
    if (runtime?.requiresUserAction == true) {
      return result.copyWith(
        metadata: {...result.metadata, 'a2uiRequiresUserAction': true},
      );
    }

    return result;
  }
}

extension on ChatbotService {
  ChatResult<ChatMessage> _finalChatResult(
    GenerateResult<Object?> finalResponse,
  ) {
    final normalized = _normalizeFinalResponse(finalResponse);

    return ChatResult<ChatMessage>(
      output: ChatMessage(role: .model, parts: _toolCallParts(finalResponse)),
      finishReason: normalized.finishReason,
      usage: normalized.usage,
      metadata: normalized.metadata,
    );
  }

  CompletionResult _normalizeFinalResponse(GenerateResult<Object?> response) =>
      normalizeCompletionResult(
        hasToolCalls: response.toolRequests.isNotEmpty,
        providerFinishReason: _providerFinishReason(response),
        promptTokens: _promptTokens(response),
        responseTokens: _responseTokens(response),
        totalTokens: _totalTokens(response),
        cacheReadInputTokens: _cacheReadInputTokens(response),
        cacheCreationInputTokens: _cacheCreationInputTokens(response),
        metadata: _responseMetadata(response),
      );

  List<ToolRequestPart> _toolCallParts(GenerateResult<Object?> response) => [
    for (final request in response.toolRequests)
      ToolRequestPart(toolRequest: request),
  ];

  String? _providerFinishReason(GenerateResult<Object?> response) =>
      response.message == null ? null : response.finishReason.value;

  int? _promptTokens(GenerateResult<Object?> response) =>
      response.usage?.inputTokens;

  int? _responseTokens(GenerateResult<Object?> response) =>
      response.usage?.outputTokens;

  int? _totalTokens(GenerateResult<Object?> response) =>
      response.usage?.totalTokens;

  int? _cacheReadInputTokens(GenerateResult<Object?> response) =>
      _usageMetadataToken(response, 'cacheReadInputTokens');

  int? _cacheCreationInputTokens(GenerateResult<Object?> response) =>
      _usageMetadataToken(response, 'cacheCreationInputTokens');

  int? _usageMetadataToken(GenerateResult<Object?> response, String key) {
    final value = _providerResponseMetadata(response)[key];

    return value is num ? value.toInt() : null;
  }

  Map<String, Object?> _responseMetadata(GenerateResult<Object?> response) {
    return {..._providerResponseMetadata(response)}
      ..remove('cacheReadInputTokens')
      ..remove('cacheCreationInputTokens');
  }

  Map<String, Object?> _providerResponseMetadata(
    GenerateResult<Object?> response,
  ) =>
      response.message?.metadata?.cast<String, Object?>() ??
      const <String, Object?>{};
}

extension on ChatbotService {
  List<Tool<Map<String, Object?>, Object?>>? _defineGenkitTools(
    Genkit ai,
    List<ToolSpec>? tools,
  ) => tools?.map((spec) => _defineGenkitTool(ai, spec)).toList();

  Tool<Map<String, Object?>, Object?> _defineGenkitTool(
    Genkit ai,
    ToolSpec spec,
  ) => ai.defineTool<Map<String, Object?>, Object?>(
    name: spec.name,
    description: spec.description,
    inputSchema: _toolInputSchema(spec),
    fn: (input, context) async {
      throw StateError(
        'Tool "${spec.name}" execution should go through the approval '
        'pipeline, not through Genkit fn',
      );
    },
  );

  SchemanticType<Map<String, Object?>> _toolInputSchema(ToolSpec spec) =>
      SchemanticType.from<Map<String, Object?>>(
        jsonSchema: spec.inputJsonSchema.cast<String, Object?>(),
        parse: (value) => value as Map<String, Object?>,
      );

  Message _toGenkitMessage(ChatMessage message) => Message(
    role: _genkitRole(message),
    content: _genkitContent(message),
    metadata: message.metadata,
  );

  Role _genkitRole(ChatMessage message) => switch (message.role) {
    .system => _trustedGenkitRole(message),
    .user => Role.user,
    .model => Role.model,
    .tool => Role.tool,
  };

  Role _trustedGenkitRole(ChatMessage message) =>
      AgentContextProvenance.fromMetadata(
        Map<String, Object?>.of(message.metadata),
      ).mayUseSystemRole
      ? Role.system
      : Role.user;

  List<Part> _genkitContent(ChatMessage message) => message.parts.isEmpty
      ? [TextPart(text: message.content)]
      : message.parts.map(_toProviderSafePart).toList();

  Part _toProviderSafePart(Part part) => switch (part) {
    ToolRequestPart(:final toolRequest) => ToolRequestPart(
      toolRequest: .new(
        ref: providerSafeToolCallId(toolRequest.ref),
        name: toolRequest.name,
        input: toolRequest.input,
      ),
    ),
    ToolResponsePart(:final toolResponse) => ToolResponsePart(
      toolResponse: .new(
        ref: providerSafeToolCallId(toolResponse.ref),
        name: toolResponse.name,
        output: toolResponse.output,
      ),
    ),
    _ => part,
  };
}
