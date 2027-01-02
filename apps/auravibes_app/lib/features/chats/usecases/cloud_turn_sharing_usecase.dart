import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';

class const CloudTurnSharingUsecase({
  required final CloudChatGateway gateway,
  required final ChatSharingConsent consent,
  required final String workspaceId,
  required final String serverUrl,
  required final bool requiresDisclosure,
}) {
  Future<bool> authorize(
    String conversationId, {
    required bool interactive,
  }) async {
    if (requiresDisclosure) {
      await _resolve(conversationId, interactive: interactive);
      return true;
    }
    final destination = ChatSharingDestination.forCloud(
      workspaceId: workspaceId,
      url: serverUrl,
    );
    return destination != null &&
        await consent.authorize(destination, interactive: interactive);
  }

  Future<int?> providerGrant(String conversationId) async {
    final current = await _resolve(conversationId);
    final id =
        current.disclosure.grantId ??
        (await gateway.approveProvider(
          current.selectionId,
          current.disclosure,
          current.accountId,
        )).id;
    if (id == null) throw const ChatSharingDeniedException();
    await _resolve(conversationId);
    return id;
  }

  Future<
    ({String selectionId, String accountId, CloudProviderDisclosure disclosure})
  >
  _resolve(String conversationId, {bool interactive = false}) async {
    final snapshot = await gateway.getConversationSnapshot(conversationId);
    final selectionId = snapshot.conversation.modelId;
    if (selectionId == null) throw const ChatSharingDeniedException();
    final resolved = await gateway.discloseProvider(selectionId);
    if (resolved == null) throw const ChatSharingDeniedException();
    final disclosure = resolved.disclosure;
    final destination = ChatSharingDestination.forCloudDisclosure(
      workspaceId: workspaceId,
      url: serverUrl,
      accountId: resolved.accountId,
      recipient: disclosure.recipient,
      recipientRoute: disclosure.recipientRoute,
      downstreamRecipientUnknown: disclosure.downstreamRecipientUnknown,
      routeRevision: disclosure.routeRevision,
      scopeRevision: disclosure.scopeRevision,
      dataCategories: disclosure.dataCategories,
      consentVersion: disclosure.consentVersion,
    );
    if (destination == null ||
        !await consent.authorize(destination, interactive: interactive)) {
      throw const ChatSharingDeniedException();
    }
    return (
      selectionId: selectionId,
      accountId: resolved.accountId,
      disclosure: disclosure,
    );
  }
}
