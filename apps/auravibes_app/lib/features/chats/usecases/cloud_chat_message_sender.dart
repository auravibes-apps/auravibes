import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/models/chat_draft.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_chat_attachment_usecase.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_capabilities.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:logging/logging.dart';
import 'package:uuid/v7.dart';

typedef LoadCloudChatGateway = Future<CloudChatGateway?> Function();
typedef LoadCloudChatAttachments =
    Future<CloudChatAttachmentUsecase?> Function();
typedef AuthorizeCloudDisclosure = Future<bool> Function(
  String accountId,
  CloudProviderDisclosure disclosure, {
  required bool interactive,
});
typedef _SharingAuthorization = ({int? grantId, Future<bool> Function() check});

final _logger = Logger('cloud_conversation_send');

class const _QueueMessageTarget({
  required final CloudChatGateway chat,
  required final String conversationId,
  required final ConversationSnapshot projection,
  required final _SharingAuthorization authorization,
});

class const _QueueMessageInput({
  required final _QueueMessageTarget target,
  required final _QueueMessagePayload payload,
}) {
  CloudChatGateway get _chat => target.chat;

  String get _conversationId => target.conversationId;

  int get _projectionRevision =>
      target.projection.conversation.projectionRevision;

  String get _content => payload.draft.text;

  List<String> get _attachmentIds => payload.uploadedObjects
      .map((object) => '${object.objectId}')
      .toList(growable: false);

  String? get _metadataJson => payload.draft.metadataJson;
}

class const _QueueMessagePayload({
  required final CloudChatAttachmentUsecase? attachments,
  required final ChatDraft draft,
  required final List<ObjectResult> uploadedObjects,
});

class const CloudChatMessageSender({
  required final LoadCloudChatGateway _gateway,
  required final LoadCloudChatAttachments _attachments,
  required final WorkspaceCapabilities _capabilities,
  required final Future<bool> Function() _authorizeSharing,
  required final Future<bool> Function() _isSharingAuthorized,
  required final void Function(String conversationId) _invalidateMessages,
  final bool _requiresProviderDisclosure = false,
  final AuthorizeCloudDisclosure? _authorizeCloudDisclosure,
}) {
  Future<void> call(String conversationId, ChatDraft draft) async {
    _capabilities.require(
      supported: draft.attachments.isEmpty || _capabilities.attachments,
    );
    if (!_requiresProviderDisclosure && !await _authorizeSharing()) {
      throw const ChatSharingDeniedException();
    }
    final chat = await _loadGateway();
    await _sendDraft(chat, conversationId, draft);
  }
}

extension on CloudChatMessageSender {
  Future<void> _sendDraft(
    CloudChatGateway chat,
    String conversationId,
    ChatDraft draft,
  ) async {
    final input = await _prepareQueueInput(chat, conversationId, draft);
    final snapshot = await _queueMessage(input);
    _invalidateMessages(conversationId);
    await _continueIfReady(
      chat,
      conversationId,
      snapshot,
      draft.languageCode,
      input.target.authorization,
    );
  }

  Future<_QueueMessageInput> _prepareQueueInput(
    CloudChatGateway chat,
    String conversationId,
    ChatDraft draft,
  ) async {
    final projection = await _loadProjection(chat, conversationId);
    final authorization = await _sharingAuthorization(chat, projection);
    await _requireSharing(authorization);
    final payload = await _loadQueuePayload(draft, authorization);

    return .new(
      target: .new(
        chat: chat,
        conversationId: conversationId,
        projection: projection,
        authorization: authorization,
      ),
      payload: payload,
    );
  }

  Future<_QueueMessagePayload> _loadQueuePayload(
    ChatDraft draft,
    _SharingAuthorization authorization,
  ) async {
    final attachments = await _attachments();
    final uploadedObjects = await _uploadAttachments(
      attachments,
      draft,
      authorization,
    );

    return .new(
      attachments: attachments,
      draft: draft,
      uploadedObjects: uploadedObjects,
    );
  }

  Future<CloudChatGateway> _loadGateway() async {
    final gateway = await _gateway();
    if (gateway == null) {
      throw const UnsupportedWorkspaceCapabilityException();
    }

    return gateway;
  }

  Future<ConversationSnapshot> _loadProjection(
    CloudChatGateway chat,
    String conversationId,
  ) async {
    final projection = await chat.getConversationSnapshot(conversationId);
    _logProjection(conversationId, projection);

    return projection;
  }

  void _logProjection(String conversationId, ConversationSnapshot projection) {
    _logger.info(
      'Cloud send snapshot: conversationId=$conversationId, '
      'sequence=${projection.sequence}, '
      'projectionRevision=${projection.conversation.projectionRevision}, '
      'executionState=${projection.conversation.executionState}.',
    );
  }

  Future<List<ObjectResult>> _uploadAttachments(
    CloudChatAttachmentUsecase? attachments,
    ChatDraft draft,
    _SharingAuthorization authorization,
  ) =>
      attachments?.uploadDraftResults(
        attachments: draft.attachments,
        beforeTransfer: () => _requireSharing(authorization),
      ) ??
      Future.syncValue(const []);

  Future<ConversationSnapshot> _queueMessage(_QueueMessageInput input) async {
    try {
      await _requireSharing(input.target.authorization);
      final queued = await _queueMessageWithoutCleanup(input);
      _logQueuedMessage(
        input._conversationId,
        queued,
        input._attachmentIds.length,
      );

      return queued;
    } on Object catch (error, stackTrace) {
      await _deleteUploaded(input);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

extension on CloudChatMessageSender {
  Future<void> _deleteUploaded(_QueueMessageInput input) async {
    await input.payload.attachments?.deleteUploaded(_ownedUploads(input));
  }

  Future<ConversationSnapshot> _queueMessageWithoutCleanup(
    _QueueMessageInput input,
  ) {
    final request = (
      requestId: _newRequestId(),
      conversationId: input._conversationId,
      expectedProjectionRevision: input._projectionRevision,
      clientMessageId: _newRequestId(),
      content: input._content,
      attachmentIds: input._attachmentIds,
      metadataJson: input._metadataJson,
      languageCode: input.payload.draft.languageCode,
    );
    final grantId = input.target.authorization.grantId;
    return grantId == null
        ? input._chat.queueConversationMessage(request)
        : input._chat.queueConversationMessage(
            request,
            providerGrantId: grantId,
          );
  }

  String _newRequestId() => const UuidV7().generate();

  void _logQueuedMessage(
    String conversationId,
    ConversationSnapshot queued,
    int attachmentCount,
  ) {
    _logger.info(
      'Cloud message queued: conversationId=$conversationId, '
      'sequence=${queued.sequence}, '
      'projectionRevision=${queued.conversation.projectionRevision}, '
      'executionState=${queued.conversation.executionState}, '
      'attachmentCount=$attachmentCount.',
    );
  }

  Future<void> _continueIfReady(
    CloudChatGateway chat,
    String conversationId,
    ConversationSnapshot snapshot,
    String? languageCode,
    _SharingAuthorization authorization,
  ) async {
    if (!_shouldContinue(snapshot)) return;

    await _requireSharing(authorization);
    _logExecutionStart(conversationId, snapshot);
    final execution = await _continueConversation(
      chat,
      conversationId,
      snapshot,
      languageCode,
    );
    _logExecutionAcknowledged(conversationId, execution);
  }

  Future<void> _requireSharing(_SharingAuthorization authorization) async {
    if (!await authorization.check()) {
      throw const ChatSharingDeniedException();
    }
  }

  Future<_SharingAuthorization> _sharingAuthorization(
    CloudChatGateway chat,
    ConversationSnapshot projection,
  ) async {
    if (!_requiresProviderDisclosure) {
      return (grantId: null, check: _isSharingAuthorized);
    }
    final selectionId = projection.conversation.modelId;
    final authorize = _authorizeCloudDisclosure;
    if (selectionId == null || authorize == null) {
      throw const ChatSharingDeniedException();
    }
    final resolved = await chat.discloseProvider(selectionId);
    if (resolved == null ||
        !await authorize(
          resolved.accountId,
          resolved.disclosure,
          interactive: true,
        )) {
      throw const ChatSharingDeniedException();
    }
    Future<bool> check() =>
        authorize(resolved.accountId, resolved.disclosure, interactive: false);
    if (!await check()) throw const ChatSharingDeniedException();
    final grantId =
        resolved.disclosure.grantId ??
        (await chat.approveProvider(
          selectionId,
          resolved.disclosure,
          resolved.accountId,
        )).id;
    if (grantId == null || !await check()) {
      throw const ChatSharingDeniedException();
    }
    return (grantId: grantId, check: check);
  }

  bool _shouldContinue(ConversationSnapshot snapshot) {
    final state = snapshot.conversation.executionState;

    return state == 'idle' || state == 'awaitingUserAction';
  }

  void _logExecutionStart(
    String conversationId,
    ConversationSnapshot snapshot,
  ) {
    _logger.info(
      'Cloud execution start requested: '
      'conversationId=$conversationId, '
      'projectionRevision=${snapshot.conversation.projectionRevision}.',
    );
  }

  Future<ConversationSnapshot> _continueConversation(
    CloudChatGateway chat,
    String conversationId,
    ConversationSnapshot snapshot,
    String? languageCode,
  ) => chat.continueConversation(
    requestId: const UuidV7().generate(),
    conversationId: conversationId,
    expectedProjectionRevision: snapshot.conversation.projectionRevision,
    languageCode: languageCode,
  );

  void _logExecutionAcknowledged(
    String conversationId,
    ConversationSnapshot execution,
  ) {
    _logger.info(
      'Cloud execution start acknowledged: '
      'conversationId=$conversationId, sequence=${execution.sequence}, '
      'executionState=${execution.conversation.executionState}, '
      'activeExecutionId=${execution.activeExecution?.id}.',
    );
  }
}

List<ObjectResult> _ownedUploads(_QueueMessageInput input) {
  final existing = input.payload.draft.attachments
      .map((attachment) => attachment.assetId)
      .whereType<String>()
      .toSet();

  return input.payload.uploadedObjects
      .where((object) => !existing.contains('${object.objectId}'))
      .toList();
}
