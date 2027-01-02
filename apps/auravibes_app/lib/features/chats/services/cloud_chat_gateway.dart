import 'package:auravibes_app/features/chats/services/cloud_tool_decision_item.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_state_gateway.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';

typedef _SubmitToolDecisionRequest = ({
  String requestId,
  String conversationId,
  String turnId,
  String toolCallId,
  String argumentsDigest,
  int expectedTurnRevision,
  String decision,
  bool stopAll,
  String? editedArgumentsJson,
});

typedef _QueueConversationMessageRequest = ({
  String requestId,
  String conversationId,
  int expectedProjectionRevision,
  String clientMessageId,
  String content,
  List<String> attachmentIds,
  String? metadataJson,
  String? languageCode,
});

typedef _StartTurnRequest = ({
  String requestId,
  String conversationId,
  int expectedConversationRevision,
  String clientMessageId,
  String content,
  List<String> attachmentIds,
  String? modelSelectionId,
  String? agentId,
  String? languageCode,
});

typedef _BeginUploadRequest = ({
  String requestId,
  String purpose,
  String displayName,
  String mimeType,
  int sizeBytes,
  String checksumSha256,
});

abstract class _CloudChatGatewayBase {
  new(
    this._stateGateway,
    this._subscribeConversation,
    this._getConversationSnapshot,
  );

  final CloudWorkspaceStateGateway _stateGateway;
  final Stream<ConversationStreamEvent> Function(
    ConversationSubscribeRequest request,
  )?
  _subscribeConversation;
  final Future<ConversationSnapshot> Function(String conversationId)?
  _getConversationSnapshot;

  int get _workspaceId => _stateGateway.workspace.cloudWorkspaceId;

  Client get _client => _stateGateway.client;
}

class CloudChatGateway extends _CloudChatGatewayBase
    with _CloudChatGatewayConversationApi, _CloudChatGatewayTurnApi {
  new(CloudWorkspaceStateGateway stateGateway)
    : super(stateGateway, null, null);

  Future<({String accountId, CloudProviderDisclosure disclosure})?>
  discloseProvider(String selectionId) async {
    final account = await _client.account.currentUser();
    if (account.userId != _stateGateway.workspace.accountId) return null;
    final disclosure = await _client.cloudSharing.disclose(
      _workspaceId,
      selectionId,
      account.userId,
    );
    return disclosure == null
        ? null
        : (accountId: account.userId, disclosure: disclosure);
  }

  Future<CloudProviderGrant> approveProvider(
    String selectionId,
    CloudProviderDisclosure disclosure,
    String accountId,
  ) => _client.cloudSharing.approve(
    _workspaceId,
    selectionId,
    disclosure.routeRevision,
    disclosure.scopeRevision,
    disclosure.consentVersion,
    accountId,
  );

  factory forConversationTesting({
    required CloudWorkspaceStateGateway stateGateway,
    required Stream<ConversationStreamEvent> Function(
      ConversationSubscribeRequest request,
    )
    subscribeConversation,
    required Future<ConversationSnapshot> Function(String conversationId)
    getConversationSnapshot,
  }) => CloudChatGateway._forConversationTesting(
    stateGateway,
    subscribeConversation,
    getConversationSnapshot,
  );

  new _forConversationTesting(
    super._stateGateway,
    super._subscribeConversation,
    super._getConversationSnapshot,
  );

  Stream<ConversationStreamEvent> subscribeConversation(
    String conversationId, {
    required int afterSequence,
  }) {
    if (_stateGateway.isDisposed()) return const Stream.empty();
    final request = ConversationSubscribeRequest(
      workspaceId: _workspaceId,
      conversationId: conversationId,
      afterSequence: afterSequence,
      a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
    );

    return _subscribeConversation?.call(request) ??
        _client.conversation.subscribeConversation(request);
  }
}

mixin _CloudChatGatewayConversationApi on _CloudChatGatewayBase {
  Future<ConversationSnapshot> continueConversation({
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    String? languageCode,
    int? providerGrantId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.continueConversation(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedProjectionRevision: expectedProjectionRevision,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
        languageCode: languageCode,
        providerGrantId: providerGrantId,
      ),
    ),
  );

  Future<ConversationSnapshot> queueConversationMessage(
    _QueueConversationMessageRequest request, {
    int? providerGrantId,
  }) => _guardConversation(
    () => _client.conversation.queueConversationMessage(
      _queueConversationMessageRequest(
        _workspaceId,
        request,
        providerGrantId: providerGrantId,
      ),
    ),
  );

  Future<ConversationMutationResult> submitToolDecision(
    _SubmitToolDecisionRequest request, {
    int? providerGrantId,
  }) => _guardConversation(
    () => _client.conversation.submitToolDecision(
      _submitToolDecisionRequest(
        _workspaceId,
        request,
        providerGrantId: providerGrantId,
      ),
    ),
  );

  Future<SubmitToolDecisionBatchResult> submitToolDecisionBatch({
    required String requestId,
    required String decision,
    required List<CloudToolDecisionItem> calls,
    Map<String, int> providerGrantIds = const {},
  }) => _guardConversation(
    () => _client.conversation.submitToolDecisionBatch(
      _submitToolDecisionBatchRequest(
        requestId: requestId,
        decision: decision,
        calls: calls,
        providerGrantIds: providerGrantIds,
      ),
    ),
  );

  SubmitToolDecisionBatchRequest _submitToolDecisionBatchRequest({
    required String requestId,
    required String decision,
    required List<CloudToolDecisionItem> calls,
    required Map<String, int> providerGrantIds,
  }) => .new(
    workspaceId: _workspaceId,
    requestId: requestId,
    decision: decision,
    calls: _submitToolDecisionBatchCalls(calls, providerGrantIds),
    a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
  );

  List<SubmitToolDecisionBatchCall> _submitToolDecisionBatchCalls(
    List<CloudToolDecisionItem> calls,
    Map<String, int> providerGrantIds,
  ) => [
    for (final call in calls)
      SubmitToolDecisionBatchCall(
        conversationId: call.conversationId,
        providerGrantId: providerGrantIds[call.conversationId],
        turnId: call.turnId,
        toolCallId: call.toolCallId,
        argumentsDigest: call.argumentsDigest,
        expectedTurnRevision: call.expectedTurnRevision,
        editedArgumentsJson: call.editedArgumentsJson,
      ),
  ];

  Future<ConversationSummary> getConversation(String conversationId) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.get(
          .new(workspaceId: _workspaceId, conversationId: conversationId),
        ),
      );

  Future<ConversationSnapshot> restoreCompactionCheckpoint({
    required String requestId,
    required String conversationId,
    required String checkpointMessageId,
    required int expectedConversationRevision,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.restoreCompactionCheckpoint(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        checkpointMessageId: checkpointMessageId,
        expectedConversationRevision: expectedConversationRevision,
      ),
    ),
  );

  Future<ConversationSummary> updateConversation(
    UpdateConversationRequest request,
  ) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.update(
      request.copyWith(workspaceId: _workspaceId),
    ),
  );

  Future<ConversationSummary> forkConversation(
    ForkConversationRequest request,
  ) => CloudAppErrors.guardCall(
    .conversation,
    () =>
        _client.conversation.fork(request.copyWith(workspaceId: _workspaceId)),
  );
}

mixin _CloudChatGatewayTurnApi on _CloudChatGatewayBase {
  Future<ConversationMutationResult> continueTurn({
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
    String? languageCode,
    int? providerGrantId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.continueTurn(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedConversationRevision: expectedConversationRevision,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
        languageCode: languageCode,
        providerGrantId: providerGrantId,
      ),
    ),
  );

  Future<TurnSnapshot> getTurn({required String turnId}) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.getTurn(
          .new(
            workspaceId: _workspaceId,
            turnId: turnId,
            a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
          ),
        ),
      );

  Future<ConversationSnapshot> getConversationSnapshot(String conversationId) =>
      _getConversationSnapshot?.call(conversationId) ??
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.getConversationSnapshot(
          .new(
            workspaceId: _workspaceId,
            conversationId: conversationId,
            a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
          ),
        ),
      );
}

Future<T> _guardConversation<T>(Future<T> Function() call) =>
    CloudAppErrors.guardCall(.conversation, call);

Future<T> _guardObject<T>(Future<T> Function() call) =>
    CloudAppErrors.guardCall(.object, call);

SubmitToolDecisionRequest _submitToolDecisionRequest(
  int workspaceId,
  _SubmitToolDecisionRequest request, {
  int? providerGrantId,
}) => .new(
  workspaceId: workspaceId,
  providerGrantId: providerGrantId,
  requestId: request.requestId,
  conversationId: request.conversationId,
  turnId: request.turnId,
  toolCallId: request.toolCallId,
  argumentsDigest: request.argumentsDigest,
  expectedTurnRevision: request.expectedTurnRevision,
  decision: request.decision,
  stopAll: request.stopAll,
  editedArgumentsJson: request.editedArgumentsJson,
  a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
);

QueueConversationMessageRequest _queueConversationMessageRequest(
  int workspaceId,
  _QueueConversationMessageRequest request, {
  int? providerGrantId,
}) => .new(
  workspaceId: workspaceId,
  providerGrantId: providerGrantId,
  requestId: request.requestId,
  conversationId: request.conversationId,
  expectedProjectionRevision: request.expectedProjectionRevision,
  clientMessageId: request.clientMessageId,
  content: request.content,
  attachmentIds: request.attachmentIds,
  metadataJson: request.metadataJson,
  languageCode: request.languageCode,
  a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
);

StartTurnRequest _startTurnRequest(
  int workspaceId,
  _StartTurnRequest request,
) => .new(
  workspaceId: workspaceId,
  requestId: request.requestId,
  conversationId: request.conversationId,
  expectedConversationRevision: request.expectedConversationRevision,
  clientMessageId: request.clientMessageId,
  content: request.content,
  attachmentIds: request.attachmentIds,
  modelSelectionId: request.modelSelectionId,
  agentId: request.agentId,
  languageCode: request.languageCode,
  a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
);

BeginUploadRequest _beginUploadRequest(
  int workspaceId,
  _BeginUploadRequest request,
) => .new(
  workspaceId: workspaceId,
  requestId: request.requestId,
  purpose: request.purpose,
  displayName: request.displayName,
  mimeType: request.mimeType,
  sizeBytes: request.sizeBytes,
  checksumSha256: request.checksumSha256,
);

extension CloudChatGatewayConversationBaseOps on CloudChatGateway {
  Future<ConversationSnapshot> stopConversation({
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.stopConversation(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedProjectionRevision: expectedProjectionRevision,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
      ),
    ),
  );

  Future<ConversationMutationResult> submitToolDecision(
    _SubmitToolDecisionRequest request,
  ) => _guardConversation(
    () => _client.conversation.submitToolDecision(
      _submitToolDecisionRequest(_workspaceId, request),
    ),
  );
  Future<ConversationMutationResult> cancelTurn({
    required String requestId,
    required String turnId,
    required int expectedTurnRevision,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.cancelTurn(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        turnId: turnId,
        expectedTurnRevision: expectedTurnRevision,
      ),
    ),
  );
  Future<ConversationMutationResult> compactConversation({
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
    int? providerGrantId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.compact(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedConversationRevision: expectedConversationRevision,
        providerGrantId: providerGrantId,
      ),
    ),
  );
  Future<ConversationSummary> createConversation(
    CreateConversationRequest request,
  ) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.create(
      request.copyWith(workspaceId: _workspaceId),
    ),
  );
  Future<List<ConversationSummary>> listConversations({
    int limit = 100,
    String? search,
    int offset = 0,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.list(
      .new(
        workspaceId: _workspaceId,
        limit: limit,
        search: search,
        offset: offset,
      ),
    ),
  );
  Future<ConversationSummary> getConversation(String conversationId) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.get(
          .new(workspaceId: _workspaceId, conversationId: conversationId),
        ),
      );
  Future<List<ConversationMessageView>> listConversationMessages(
    String conversationId, {
    int limit = 500,
    String? messageId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.listMessages(
      .new(
        workspaceId: _workspaceId,
        conversationId: conversationId,
        limit: limit,
        messageId: messageId,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
      ),
    ),
  );
  Future<List<ConversationMessageSearchResult>> searchMessages({
    required String query,
    required int limit,
    required int offset,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.searchMessages(
      .new(
        workspaceId: _workspaceId,
        query: query,
        limit: limit,
        offset: offset,
      ),
    ),
  );
  Future<ConversationSummary> updateConversation(
    UpdateConversationRequest request,
  ) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.update(
      request.copyWith(workspaceId: _workspaceId),
    ),
  );
}

extension CloudChatGatewayMessageBookmarkOps on CloudChatGateway {
  Future<void> bookmarkMessage({
    required String requestId,
    required String conversationId,
    required String sourceConversationId,
    required String messageId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.bookmarkMessage(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        sourceConversationId: sourceConversationId,
        messageId: messageId,
      ),
    ),
  );

  Future<void> unbookmarkMessage({
    required String requestId,
    required String conversationId,
    required String sourceConversationId,
    required String messageId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.unbookmarkMessage(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        sourceConversationId: sourceConversationId,
        messageId: messageId,
      ),
    ),
  );

  Future<List<MessageBookmarkView>> listMessageBookmarks() =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.listMessageBookmarks(
          .new(workspaceId: _workspaceId),
        ),
      );
}

extension CloudChatGatewayBackgroundWorkOps on CloudChatGateway {
  Future<BackgroundWorkView> detachToolCall({
    required String requestId,
    required String conversationId,
    required String toolCallId,
  }) async {
    try {
      return await _guardedDetachToolCall(
        requestId: requestId,
        conversationId: conversationId,
        toolCallId: toolCallId,
      );
    } on CloudAppException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        _backgroundWorkDetachmentError(error),
        stackTrace,
      );
    }
  }

  Future<BackgroundWorkView> _guardedDetachToolCall({
    required String requestId,
    required String conversationId,
    required String toolCallId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.detachToolCall(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        toolCallId: toolCallId,
      ),
    ),
  );

  Future<List<BackgroundWorkView>> listBackgroundWorks(String conversationId) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.listBackgroundWorks(
          .new(workspaceId: _workspaceId, conversationId: conversationId),
        ),
      );

  Future<BackgroundWorkView> stopBackgroundWork({
    required String requestId,
    required String conversationId,
    required String workId,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.stopBackgroundWork(
      .new(
        requestId: requestId,
        workspaceId: _workspaceId,
        conversationId: conversationId,
        workId: workId,
      ),
    ),
  );
}

CloudAppException _backgroundWorkDetachmentError(CloudAppException error) {
  if (error.code != ConversationErrorCode.turnConflict.name) return error;

  return CloudAppException(
    localizationKey:
        'chats_screens.chat_conversation.background_work.'
        'detachment_unavailable',
    context: .conversation,
    code: error.code,
  );
}

extension CloudChatGatewayConversationOperations on CloudChatGateway {
  Future<ConversationSnapshot> continueConversation({
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    String? languageCode,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.continueConversation(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedProjectionRevision: expectedProjectionRevision,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
        languageCode: languageCode,
      ),
    ),
  );

  Future<ConversationSnapshot> queueConversationMessage(
    _QueueConversationMessageRequest request,
  ) => _guardConversation(
    () => _client.conversation.queueConversationMessage(
      _queueConversationMessageRequest(_workspaceId, request),
    ),
  );

  Future<void> deleteConversation(DeleteConversationRequest request) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.delete(
          request.copyWith(workspaceId: _workspaceId),
        ),
      );
}

extension CloudChatGatewayTurnOperations on CloudChatGateway {
  Future<StartTurnResult> startTurn(_StartTurnRequest request) =>
      _guardConversation(
        () => _client.conversation.startTurn(
          _startTurnRequest(_workspaceId, request),
        ),
      );

  Future<ConversationMutationResult> continueTurn({
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
    String? languageCode,
  }) => CloudAppErrors.guardCall(
    .conversation,
    () => _client.conversation.continueTurn(
      .new(
        workspaceId: _workspaceId,
        requestId: requestId,
        conversationId: conversationId,
        expectedConversationRevision: expectedConversationRevision,
        a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
        languageCode: languageCode,
      ),
    ),
  );

  Future<TurnSnapshot> getTurn({required String turnId}) =>
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.getTurn(
          .new(
            workspaceId: _workspaceId,
            turnId: turnId,
            a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
          ),
        ),
      );

  Future<ConversationSnapshot> getConversationSnapshot(String conversationId) =>
      _getConversationSnapshot?.call(conversationId) ??
      CloudAppErrors.guardCall(
        .conversation,
        () => _client.conversation.getConversationSnapshot(
          .new(
            workspaceId: _workspaceId,
            conversationId: conversationId,
            a2uiSupportedComponents: supportedA2uiChatComponents.toList(),
          ),
        ),
      );

  Future<BeginUploadResult> beginUpload(_BeginUploadRequest request) =>
      _guardObject(
        () => _client.object.beginUpload(
          _beginUploadRequest(_workspaceId, request),
        ),
      );

  Future<ObjectResult> completeUpload({required int objectId}) =>
      CloudAppErrors.guardCall(
        .object,
        () => _client.object.completeUpload(
          .new(workspaceId: _workspaceId, objectId: objectId),
        ),
      );

  Future<GetDownloadResult> getDownload({required int objectId}) =>
      CloudAppErrors.guardCall(
        .object,
        () => _client.object.getDownload(
          .new(workspaceId: _workspaceId, objectId: objectId),
        ),
      );

  Future<ObjectResult> describeObject({required int objectId}) =>
      CloudAppErrors.guardCall(
        .object,
        () => _client.object.describe(
          .new(workspaceId: _workspaceId, objectId: objectId),
        ),
      );

  Future<void> deleteObject({
    required int objectId,
    required String requestId,
    required int expectedRevision,
  }) => CloudAppErrors.guardCall(
    .object,
    () => _client.object.delete(
      .new(
        workspaceId: _workspaceId,
        objectId: objectId,
        requestId: requestId,
        expectedRevision: expectedRevision,
      ),
    ),
  );
}
