import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/features/chats/providers/chat_sharing_consent_provider.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_policy.dart';
import 'package:auravibes_app/features/cloud_accounts/providers/serverpod_client_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  if (!AppEnvConfig.storeMode && !kIsWeb) {
    test(
      'direct provider preserves withdrawal across recreated containers',
      () async {
        SharedPreferences.setMockInitialValues({});
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        ProviderContainer container() => ProviderContainer(
          overrides: [
            cloudAccountsProvider.overrideWith((_) async => []),
            chatSharingPromptProvider.overrideWithValue((_) async => true),
          ],
        );
        final destination = ChatSharingDestination.forCloudDisclosure(
          workspaceId: '7',
          accountId: 'account',
          url: 'https://cloud.example.com',
          recipient: 'OpenAI',
          routeRevision: 'route',
          scopeRevision: 'scope',
          dataCategories: const ['conversation', 'attachments', 'tool_results'],
          consentVersion: 1,
        )!;
        final first = container();
        expect(
          await first
              .read(chatSharingConsentProvider)
              .authorize(destination, interactive: false),
          isTrue,
        );
        await first.read(chatSharingConsentProvider).revokeAll();
        first.dispose();
        final second = container();
        expect(
          await second
              .read(chatSharingConsentProvider)
              .authorize(destination, interactive: false),
          isFalse,
        );
        expect(
          await second
              .read(chatSharingConsentProvider)
              .authorize(destination, interactive: true),
          isTrue,
        );
        second.dispose();
        final third = container();
        addTearDown(third.dispose);
        expect(
          await third
              .read(chatSharingConsentProvider)
              .authorize(destination, interactive: false),
          isTrue,
        );
      },
    );
  }

  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.linux,
  ]) {
    test('provider applies build mode on $platform', () async {
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final destination = ChatSharingDestination.forCloud(
        workspaceId: '7',
        url: 'https://cloud.example.com',
      )!;
      final requiresConsent = chatSharingRequiresConsent(
        storeMode: AppEnvConfig.storeMode,
        isWeb: kIsWeb,
        platform: platform,
      );
      expect(
        await container
            .read(chatSharingConsentProvider)
            .authorize(destination, interactive: false),
        !requiresConsent,
      );
    });
  }
}
