import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/features/chats/services/chat_sharing_grant_store.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_policy.dart';
import 'package:auravibes_app/features/chats/usecases/revoke_cloud_chat_sharing_usecase.dart';
import 'package:auravibes_app/features/cloud_accounts/providers/serverpod_client_provider.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat_sharing_consent_provider.g.dart';

@Riverpod(keepAlive: true)
ChatSharingPrompt chatSharingPrompt(Ref ref) =>
    (_) async => false;

@Riverpod(keepAlive: true)
ChatSharingConsent chatSharingConsent(Ref ref) {
  final requiresConsent = chatSharingRequiresConsent(
    storeMode: AppEnvConfig.storeMode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );
  return ChatSharingConsent(
    prompt: ref.watch(chatSharingPromptProvider),
    requiresConsent: requiresConsent,
    remoteRevocation: RevokeCloudChatSharingUsecase(
      loadAccounts: () async => [
        for (final account in await ref.read(cloudAccountsProvider.future))
          (serverUrl: account.serverUrl, accountId: account.userId),
      ],
      revokeAccount: VerifiedCloudAccountRevocation(
        loadClient: (account) {
          if (!ref.mounted) throw StateError('Sharing settings unavailable');
          return ref.read(serverpodClientForAccountProvider(account).future);
        },
      ).call,
    ),
    grantStore: ChatSharingGrantStore(
      preferences: ref.watch(sharedPreferencesProvider.future),
      storageKey: '${ref.watch(appStorageNamespaceProvider)}_chat_sharing_v1',
    ),
  );
}
