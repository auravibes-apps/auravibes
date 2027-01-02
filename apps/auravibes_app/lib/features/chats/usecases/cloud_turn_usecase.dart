import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/services/cloud_tool_decision_item.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:uuid/v7.dart';

typedef _DecisionRequest = ({
  String conversationId,
  String turnId,
  String toolCallId,
  String argumentsDigest,
  int revision,
  bool approved,
  bool stopAll,
  String? editedArgumentsJson,
});

typedef _DecisionRetryRequest = ({
  String conversationId,
  String turnId,
  String toolCallId,
  String argumentsDigest,
  int revision,
  Future<ConversationMutationResult> Function(int revision) action,
});

class const CloudTurnUsecase(
  final CloudChatGateway _gateway, {
  required final Future<bool> Function(
    String conversationId, {
    required bool interactive,
  })
  _isSharingAuthorized,
  final Future<int?> Function(String conversationId)? _providerGrant,
}) {
  Future<TurnSnapshot> get(String turnId) => _gateway.getTurn(turnId: turnId);

  Future<int?> providerGrantFor(
    String conversationId, {
    bool interactive = false,
  }) async {
    await _requireSharing(conversationId, interactive: interactive);
    final grantId = await _providerGrant?.call(conversationId);
    await _requireSharing(conversationId, interactive: false);
    return grantId;
  }

  Future<ConversationMutationResult> decide(_DecisionRequest request) async {
    int? grantId;
    if (!request.stopAll) {
      await _requireSharing(request.conversationId, interactive: true);
      grantId = await _providerGrant?.call(request.conversationId);
    }
    return await _retryStaleDecision(_decisionRetryRequest(request, grantId));
  }

  Future<SubmitToolDecisionBatchResult> decideBatch(
    List<CloudToolDecisionItem> calls, {
    required bool approved,
  }) async {
    final grants = <String, int>{};
    for (final conversationId
        in calls.map((call) => call.conversationId).toSet()) {
      await _requireSharing(conversationId, interactive: true);
      final grantId = await _providerGrant?.call(conversationId);
      if (grantId != null) grants[conversationId] = grantId;
    }
    for (final conversationId
        in calls.map((call) => call.conversationId).toSet()) {
      await _requireSharing(conversationId, interactive: false);
    }
    if (grants.isEmpty) {
      return await _gateway.submitToolDecisionBatch(
        requestId: _newRequestId(),
        decision: approved ? 'approve' : 'deny',
        calls: calls,
      );
    }
    return await _gateway.submitToolDecisionBatch(
      requestId: _newRequestId(),
      decision: approved ? 'approve' : 'deny',
      calls: calls,
      providerGrantIds: grants,
    );
  }

  Future<ConversationMutationResult> cancel({
    required String turnId,
    required int revision,
  }) => _retryStale(
    turnId,
    revision,
    (expectedRevision) => _gateway.cancelTurn(
      requestId: _newRequestId(),
      turnId: turnId,
      expectedTurnRevision: expectedRevision,
    ),
  );

  Future<ConversationMutationResult> continueConversation(
    String conversationId, {
    String? languageCode,
  }) => _continueConversation(conversationId, languageCode: languageCode);

  Future<ConversationSnapshot> continueSharedConversation({
    required String conversationId,
    required int projectionRevision,
    String languageCode = 'en',
  }) async {
    await _requireSharing(conversationId, interactive: true);
    final grantId = await _providerGrant?.call(conversationId);
    await _requireSharing(conversationId, interactive: false);
    return await _gateway.continueConversation(
      requestId: _newRequestId(),
      conversationId: conversationId,
      expectedProjectionRevision: projectionRevision,
      languageCode: languageCode,
      providerGrantId: grantId,
    );
  }

  Future<ConversationSnapshot> stopSharedConversation({
    required String conversationId,
    required int projectionRevision,
  }) => _gateway.stopConversation(
    requestId: _newRequestId(),
    conversationId: conversationId,
    expectedProjectionRevision: projectionRevision,
  );
}

extension on CloudTurnUsecase {
  _DecisionRetryRequest _decisionRetryRequest(
    _DecisionRequest request,
    int? grantId,
  ) {
    final requestId = _newRequestId();

    return (
      conversationId: request.conversationId,
      turnId: request.turnId,
      toolCallId: request.toolCallId,
      argumentsDigest: request.argumentsDigest,
      revision: request.revision,
      action: (expectedRevision) =>
          _submitDecision(request, requestId, expectedRevision, grantId),
    );
  }

  Future<ConversationMutationResult> _continueConversation(
    String conversationId, {
    String? languageCode,
  }) async {
    await _requireSharing(conversationId, interactive: true);
    final conversation = await _gateway.getConversation(conversationId);
    try {
      return await _continueTurn(
        conversationId,
        conversation.revision,
        languageCode,
      );
    } on CloudAppException catch (error) {
      if (error.code != ConversationErrorCode.staleRevision.name) rethrow;
      final latest = await _gateway.getConversation(conversationId);

      return await _continueTurn(conversationId, latest.revision, languageCode);
    }
  }

  Future<ConversationMutationResult> _continueTurn(
    String conversationId,
    int revision,
    String? languageCode,
  ) async {
    await _requireSharing(conversationId, interactive: false);
    final grantId = await _providerGrant?.call(conversationId);
    return await _gateway.continueTurn(
      requestId: _newRequestId(),
      conversationId: conversationId,
      expectedConversationRevision: revision,
      languageCode: languageCode,
      providerGrantId: grantId,
    );
  }

  Future<ConversationMutationResult> _retryStaleDecision(
    _DecisionRetryRequest request,
  ) async {
    try {
      return await request.action(request.revision);
    } on CloudAppException catch (error) {
      if (error.code != ConversationErrorCode.staleRevision.name) rethrow;
      final revision = await _staleDecisionRevision(request);
      if (revision == null) rethrow;

      return await request.action(revision);
    }
  }

  Future<int?> _staleDecisionRevision(_DecisionRetryRequest request) async {
    final snapshot = await get(request.turnId);
    final call = snapshot.toolCalls
        .where((candidate) => candidate.id == request.toolCallId)
        .firstOrNull;
    if (!_matchesPendingCall(call, request.argumentsDigest)) {
      return null;
    }

    return snapshot.turn.revision;
  }

  Future<ConversationMutationResult> _submitDecision(
    _DecisionRequest request,
    String requestId,
    int expectedRevision,
    int? grantId,
  ) async {
    if (!request.stopAll) {
      await _requireSharing(request.conversationId, interactive: false);
    }
    final decision = (
      requestId: requestId,
      conversationId: request.conversationId,
      turnId: request.turnId,
      toolCallId: request.toolCallId,
      argumentsDigest: request.argumentsDigest,
      expectedTurnRevision: expectedRevision,
      decision: request.approved ? 'approve' : 'deny',
      stopAll: request.stopAll,
      editedArgumentsJson: request.editedArgumentsJson,
    );
    return await (grantId == null
        ? _gateway.submitToolDecision(decision)
        : _gateway.submitToolDecision(decision, providerGrantId: grantId));
  }

  Future<void> _requireSharing(
    String conversationId, {
    required bool interactive,
  }) async {
    if (!await _isSharingAuthorized(conversationId, interactive: interactive)) {
      throw const ChatSharingDeniedException();
    }
  }

  bool _matchesPendingCall(
    ConversationToolCallView? call,
    String argumentsDigest,
  ) =>
      call != null &&
      call.status == 'pending' &&
      call.argumentsDigest == argumentsDigest;

  Future<ConversationMutationResult> _retryStale(
    String turnId,
    int revision,
    Future<ConversationMutationResult> Function(int revision) action,
  ) async {
    try {
      return await action(revision);
    } on CloudAppException catch (error) {
      if (error.code != ConversationErrorCode.staleRevision.name) rethrow;
      final snapshot = await get(turnId);

      return await action(snapshot.turn.revision);
    }
  }
}

String _newRequestId() => const UuidV7().generate();
