import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/features/chats/providers/chat_sharing_consent_provider.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_policy.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_turn_sharing_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_turn_usecase.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cloud_turn_provider.g.dart';

@riverpod
Future<CloudTurnUsecase?> cloudTurnUsecase(Ref ref, String workspaceId) async {
  final session = await ref.watch(
    workspaceSessionForRouteProvider(workspaceId).future,
  );
  final cloud = session.cloud;
  if (cloud == null) return null;
  final gateway = await ref.watch(
    cloudWorkspaceStateGatewayProvider(session).future,
  );

  if (gateway == null) return null;
  final chat = CloudChatGateway(gateway);
  final requiresDisclosure = chatSharingRequiresConsent(
    storeMode: AppEnvConfig.storeMode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );
  final sharing = CloudTurnSharingUsecase(
    gateway: chat,
    consent: ref.read(chatSharingConsentProvider),
    workspaceId: '${cloud.cloudWorkspaceId}',
    serverUrl: cloud.serverUrl,
    requiresDisclosure: requiresDisclosure,
  );

  return CloudTurnUsecase(
    chat,
    isSharingAuthorized: sharing.authorize,
    providerGrant: requiresDisclosure ? sharing.providerGrant : null,
  );
}
