// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_app/features/chats/providers/chat_sharing_consent_provider.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/service_connections/providers/service_connection_repository_provider.dart';
import 'package:auravibes_app/services/oauth_credential_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chatbot_service_provider.g.dart';

/// Provider that creates a ChatbotService without tools.
/// For title generation and similar tasks.
@Riverpod(keepAlive: true)
ChatbotService chatbotService(Ref ref) {
  return ChatbotService(
    serviceConnectionRepository: ref.watch(serviceConnectionRepositoryProvider),
    authorizeModelSharing: ref.watch(chatSharingConsentProvider).authorizeModel,
    oauthCredentialService: ref.watch(oauthCredentialServiceProvider),
  );
}
