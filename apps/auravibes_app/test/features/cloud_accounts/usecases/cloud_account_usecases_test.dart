import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/data/repositories/workspace_repository.dart';
import 'package:auravibes_app/features/chats/services/chat_sharing_grant_store.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/revoke_cloud_chat_sharing_usecase.dart';
import 'package:auravibes_app/features/cloud_accounts/data/serverpod_auth_store.dart';
import 'package:auravibes_app/features/cloud_accounts/usecases/cloud_account_usecases.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthStore extends Mock implements ServerpodAuthStore;

class _MockWorkspaceRepository extends Mock implements WorkspaceRepository;

void main() {
  if (!AppEnvConfig.cloudEnabled) {
    test('local build cannot remove saved cloud accounts', () async {
      final store = _MockAuthStore();
      final repository = _MockWorkspaceRepository();
      var remoteDeleteCalled = false;
      final usecases = CloudAccountUseCases(
        store: store,
        workspaceRepository: repository,
        deleteRemoteAccount: ({required serverUrl, required userId}) {
          remoteDeleteCalled = true;

          return Future<void>.value();
        },
        invalidateAccount: (serverUrl, userId) => fail('Must not invalidate'),
      );

      await expectLater(
        usecases.remove(serverUrl: 'https://example.com', userId: 'saved'),
        throwsStateError,
      );
      await expectLater(
        usecases.deleteAccount(
          serverUrl: 'https://example.com',
          userId: 'saved',
        ),
        throwsStateError,
      );
      verifyZeroInteractions(store);
      verifyZeroInteractions(repository);
      expect(remoteDeleteCalled, isFalse);
    });
  }

  if (!AppEnvConfig.cloudEnabled) return;
  for (final deletionSucceeds in [true, false]) {
    test(
      'confirmed deletion clears only its sharing ledger ($deletionSucceeds)',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        const deleted = (
          serverUrl: 'https://server.example',
          accountId: 'deleted',
        );
        const other = (serverUrl: 'https://server.example', accountId: 'other');
        var accounts = [deleted, other];
        final revoked = <String>[];
        final consent = ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'deleted_account',
          ),
          remoteRevocation: RevokeCloudChatSharingUsecase(
            loadAccounts: () async => accounts,
            revokeAccount: (account) async {
              revoked.add(account.accountId);
            },
          ),
        );
        ChatSharingDestination destination(String id) =>
            ChatSharingDestination.forCloudDisclosure(
              workspaceId: '7',
              accountId: id,
              url: 'https://server.example',
              recipient: 'OpenAI',
              routeRevision: 'route',
              scopeRevision: 'scope',
              dataCategories: const [
                'conversation',
                'attachments',
                'tool_results',
              ],
              consentVersion: 1,
            )!;
        expect(
          await consent.authorize(destination('deleted'), interactive: true),
          isTrue,
        );
        expect(
          await consent.authorize(destination('other'), interactive: true),
          isTrue,
        );
        final store = _MockAuthStore();
        final repository = _MockWorkspaceRepository();
        when(
          () => repository.deleteCloudWorkspaceMirrorsForAccount(
            'deleted',
            serverUrl: 'https://server.example',
          ),
        ).thenAnswer((_) async => 0);
        when(
          () => store.removeAccount(
            serverUrl: 'https://server.example',
            userId: 'deleted',
          ),
        ).thenAnswer((_) async {
          accounts = [other];
        });
        var cleanupCalled = false;
        final usecases = CloudAccountUseCases(
          store: store,
          workspaceRepository: repository,
          deleteRemoteAccount: ({required serverUrl, required userId}) async {
            if (!deletionSucceeds) throw StateError('offline');
          },
          onRemoteAccountDeleted:
              ({required serverUrl, required userId}) async {
                cleanupCalled = true;
                await consent.forgetDeletedCloudAccount((
                  serverUrl: serverUrl,
                  accountId: userId,
                ));
              },
          invalidateAccount: (_, _) {},
        );
        if (deletionSucceeds) {
          await usecases.deleteAccount(
            serverUrl: 'https://server.example',
            userId: 'deleted',
          );
          await consent.revokeAll();
          expect(revoked, ['other']);
          expect(
            await consent.authorize(destination('other'), interactive: true),
            isTrue,
          );
        } else {
          await expectLater(
            usecases.deleteAccount(
              serverUrl: 'https://server.example',
              userId: 'deleted',
            ),
            throwsStateError,
          );
          expect(cleanupCalled, isFalse);
          accounts = [other];
          await expectLater(consent.revokeAll(), throwsStateError);
          expect(
            await consent.authorize(destination('other'), interactive: true),
            isFalse,
          );
        }
      },
    );
  }

  test(
    'removing an approved account cannot hide it from later withdrawal',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const account = (
        serverUrl: 'https://server.example',
        accountId: 'account',
      );
      var accounts = [account];
      var remoteCalls = 0;
      ChatSharingConsent consent() => ChatSharingConsent(
        prompt: (_) async => true,
        grantStore: ChatSharingGrantStore(
          preferences: Future.syncValue(prefs),
          storageKey: 'account_removal',
        ),
        remoteRevocation: RevokeCloudChatSharingUsecase(
          loadAccounts: () async => accounts,
          revokeAccount: (_) async {
            remoteCalls++;
          },
        ),
      );
      final destination = ChatSharingDestination.forCloudDisclosure(
        workspaceId: '7',
        accountId: 'account',
        url: 'https://server.example',
        recipient: 'OpenAI',
        routeRevision: 'route',
        scopeRevision: 'scope',
        dataCategories: const ['conversation', 'attachments', 'tool_results'],
        consentVersion: 1,
      )!;
      expect(await consent().authorize(destination, interactive: true), isTrue);
      final store = _MockAuthStore();
      final repository = _MockWorkspaceRepository();
      when(
        () => repository.deleteCloudWorkspaceMirrorsForAccount(
          'account',
          serverUrl: 'https://server.example',
        ),
      ).thenAnswer((_) async => 1);
      when(
        () => store.removeAccount(
          serverUrl: 'https://server.example',
          userId: 'account',
        ),
      ).thenAnswer((_) async {
        accounts = [];
      });
      final usecases = CloudAccountUseCases(
        store: store,
        workspaceRepository: repository,
        deleteRemoteAccount: ({required serverUrl, required userId}) async {},
        invalidateAccount: (_, _) {},
      );
      await usecases.remove(
        serverUrl: 'https://server.example',
        userId: 'account',
      );
      await expectLater(consent().revokeAll(), throwsStateError);
      expect(
        await consent().authorize(destination, interactive: true),
        isFalse,
      );
      accounts = [account];
      await consent().revokeAll();
      expect(remoteCalls, 1);
    },
  );

  test('account removal disposes canonical account dependencies', () async {
    final store = _MockAuthStore();
    final repository = _MockWorkspaceRepository();
    String? invalidatedIdentity;
    when(
      () => repository.deleteCloudWorkspaceMirrorsForAccount(
        'account',
        serverUrl: 'https://server.example',
      ),
    ).thenAnswer((_) async => 1);
    when(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).thenAnswer((_) => Future.value());
    final usecases = CloudAccountUseCases(
      store: store,
      workspaceRepository: repository,
      deleteRemoteAccount: ({required serverUrl, required userId}) =>
          Future<void>.value(),
      invalidateAccount: (serverUrl, userId) {
        invalidatedIdentity = CloudAccountIdentity.accountIdentity(
          serverUrl,
          userId,
        );
      },
    );

    await usecases.remove(
      serverUrl: 'https://server.example/api',
      userId: 'account',
    );

    expect(
      invalidatedIdentity,
      CloudAccountIdentity.accountIdentity('https://server.example', 'account'),
    );
    verify(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).called(1);
  });

  test('local removal preserves login when mirror cleanup fails', () async {
    final store = _MockAuthStore();
    final repository = _MockWorkspaceRepository();
    var accountInvalidated = false;
    when(
      () => repository.deleteCloudWorkspaceMirrorsForAccount(
        'account',
        serverUrl: 'https://server.example',
      ),
    ).thenThrow(StateError('Mirror cleanup failed'));
    final usecases = CloudAccountUseCases(
      store: store,
      workspaceRepository: repository,
      deleteRemoteAccount: ({required serverUrl, required userId}) =>
          Future<void>.value(),
      invalidateAccount: (serverUrl, userId) {
        accountInvalidated = true;
      },
    );

    await expectLater(
      usecases.remove(
        serverUrl: 'https://server.example/api',
        userId: 'account',
      ),
      throwsA(isA<StateError>()),
    );

    final _ = verifyNever(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    );
    expect(accountInvalidated, isFalse);
  });

  test('account deletion clears login after mirror cleanup failure', () async {
    final store = _MockAuthStore();
    final repository = _MockWorkspaceRepository();
    var accountInvalidated = false;
    when(
      () => repository.deleteCloudWorkspaceMirrorsForAccount(
        'account',
        serverUrl: 'https://server.example',
      ),
    ).thenThrow(StateError('Mirror cleanup failed'));
    when(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).thenAnswer((_) => Future.value());
    final usecases = CloudAccountUseCases(
      store: store,
      workspaceRepository: repository,
      deleteRemoteAccount: ({required serverUrl, required userId}) =>
          Future<void>.value(),
      invalidateAccount: (serverUrl, userId) {
        accountInvalidated = true;
      },
    );

    await expectLater(
      usecases.deleteAccount(
        serverUrl: 'https://server.example/api',
        userId: 'account',
      ),
      throwsA(
        isA<CloudAccountDeletionException>().having(
          (error) => error.localizationKey,
          'localizationKey',
          LocaleKeys.cloud_accounts_delete_local_cleanup_failed,
        ),
      ),
    );

    verify(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).called(1);
    expect(accountInvalidated, isTrue);
  });

  test('remote deletion failure preserves local state for retry', () async {
    final store = _MockAuthStore();
    final repository = _MockWorkspaceRepository();
    var attempts = 0;
    var invalidations = 0;
    when(
      () => repository.deleteCloudWorkspaceMirrorsForAccount(
        'account',
        serverUrl: 'https://server.example',
      ),
    ).thenAnswer((_) async => 1);
    when(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).thenAnswer((_) async {});
    final usecases = CloudAccountUseCases(
      store: store,
      workspaceRepository: repository,
      deleteRemoteAccount: ({required serverUrl, required userId}) async {
        attempts++;
        if (attempts == 1) throw StateError('Remote deletion failed');
      },
      invalidateAccount: (_, _) => invalidations++,
    );

    Future<void> delete() => usecases.deleteAccount(
      serverUrl: 'https://server.example/api',
      userId: 'account',
    );

    await expectLater(delete(), throwsStateError);
    verifyZeroInteractions(store);
    verifyZeroInteractions(repository);
    expect(invalidations, 0);

    await delete();
    expect(attempts, 2);
    expect(invalidations, 1);
    verify(
      () => repository.deleteCloudWorkspaceMirrorsForAccount(
        'account',
        serverUrl: 'https://server.example',
      ),
    ).called(1);
    verify(
      () => store.removeAccount(
        serverUrl: 'https://server.example',
        userId: 'account',
      ),
    ).called(1);
  });
}
