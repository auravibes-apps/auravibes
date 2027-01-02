import 'dart:async';

import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/features/chats/services/chat_sharing_grant_store.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/revoke_cloud_chat_sharing_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ChatSharingDestination', () {
    test('keeps routing changes distinct without exposing URL secrets', () {
      final destination = _require(
        ChatSharingDestination.forModel(
          _config(),
          'HTTPS://User:Pass@Example.ORG:443/proxy/?token=private#frag',
        ),
      );
      final sameDestination = _require(
        ChatSharingDestination.forModel(
          _config(),
          'https://example.org/proxy?token=private#other',
        ),
      );

      expect(destination.normalizedEndpoint(), 'https://example.org/proxy');
      expect(destination.origin(), 'https://example.org');
      expect(destination.approvalKey(), sameDestination.approvalKey());
      final changedQuery = _require(
        ChatSharingDestination.forModel(
          _config(),
          'https://example.org/proxy?token=other',
        ),
      );
      expect(destination.approvalKey(), isNot(changedQuery.approvalKey()));
      expect(destination.approvalKey(), isNot(contains('token')));
      expect(destination.approvalKey(), isNot(contains('Pass')));
    });

    test('approval key changes with identity and endpoint path', () {
      final baseKey = _require(
        ChatSharingDestination.forModel(_config(), 'https://api.openai.com/v1'),
      ).approvalKey();
      final changedDestinations = [
        _require(
          ChatSharingDestination.forModel(
            _config(workspaceId: 'workspace-2'),
            'https://api.openai.com/v1',
          ),
        ),
        _require(
          ChatSharingDestination.forModel(
            _config(providerId: 'provider-2'),
            'https://api.openai.com/v1',
          ),
        ),
        _require(
          ChatSharingDestination.forModel(
            _config(connectionId: 'connection-2'),
            'https://api.openai.com/v1',
          ),
        ),
        _require(
          ChatSharingDestination.forModel(
            _config(modelId: 'model-2'),
            'https://api.openai.com/v1',
          ),
        ),
        _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v2',
          ),
        ),
      ];

      for (final destination in changedDestinations) {
        expect(destination.approvalKey(), isNot(baseKey));
      }
    });

    test('rejects non-http destinations', () {
      expect(
        ChatSharingDestination.forModel(_config(), 'ftp://example.org'),
        isNull,
      );
      expect(
        ChatSharingDestination.forCloud(workspaceId: '7', url: 'not a url'),
        isNull,
      );
    });

    test('cloud disclosure keys bind account, route, scope and revocation', () {
      ChatSharingDestination? destination({
        String accountId = 'account-1',
        String route = 'route-1',
        String scope = 'scope-1',
        int version = 1,
        List<String> categories = const [
          'conversation',
          'attachments',
          'tool_results',
        ],
      }) => ChatSharingDestination.forCloudDisclosure(
        workspaceId: 'workspace',
        accountId: accountId,
        url: 'https://cloud.example.com',
        recipient: 'OpenAI',
        routeRevision: route,
        scopeRevision: scope,
        dataCategories: categories,
        consentVersion: version,
      );
      final key = _require(destination()).approvalKey();
      for (final changed in [
        destination(accountId: 'account-2'),
        destination(route: 'route-2'),
        destination(scope: 'scope-2'),
        destination(version: 2),
      ]) {
        expect(_require(changed).approvalKey(), isNot(key));
      }
      expect(key, isNot(contains('account-1')));
      expect(destination(accountId: ''), isNull);
      expect(
        destination(
          categories: ['conversation', 'attachments', 'new_category'],
        ),
        isNull,
      );
    });
  });

  group('ChatSharingConsent', () {
    test(
      'in-flight account cleanup blocks cloud but permits local sharing',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = _PausedCleanupStore(
          await SharedPreferences.getInstance(),
        );
        final consent = ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: store,
        );
        final cloud = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://example.com',
          ),
        );
        final local = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        final cleanup = consent.forgetDeletedCloudAccount((
          serverUrl: 'https://example.com',
          accountId: 'deleted',
        ));
        await store.started.future;
        expect(await consent.authorize(cloud, interactive: true), isFalse);
        expect(await consent.authorize(local, interactive: true), isTrue);
        store.finished.complete();
        await cleanup;
        expect(await consent.authorize(cloud, interactive: true), isTrue);
      },
    );

    test('failed account cleanup blocks cloud sharing until retry', () async {
      SharedPreferences.setMockInitialValues({});
      final store = _FailingGrantStore(await SharedPreferences.getInstance())
        ..failForget = true;
      final consent = ChatSharingConsent(
        prompt: (_) async => true,
        grantStore: store,
      );
      const account = (serverUrl: 'https://example.com', accountId: 'deleted');
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://example.com',
        ),
      );
      await expectLater(
        consent.forgetDeletedCloudAccount(account),
        throwsStateError,
      );
      expect(await consent.authorize(destination, interactive: true), isFalse);
      store.failForget = false;
      await consent.forgetDeletedCloudAccount(account);
      expect(await consent.authorize(destination, interactive: true), isTrue);
    });

    test('account cleanup invalidates an earlier pending approval', () async {
      final promptStarted = Completer<void>();
      final promptResult = Completer<bool>();
      final consent = ChatSharingConsent(
        prompt: (_) {
          promptStarted.complete();
          return promptResult.future;
        },
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://example.com',
        ),
      );
      final approval = consent.authorize(destination, interactive: true);
      await promptStarted.future;
      await consent.forgetDeletedCloudAccount((
        serverUrl: 'https://example.com',
        accountId: 'deleted',
      ));
      promptResult.complete(true);
      expect(await approval, isFalse);
    });

    test('successful withdrawal and account cleanup unblock sharing', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final remoteStarted = Completer<void>();
      final remoteDone = Completer<void>();
      final consent = ChatSharingConsent(
        prompt: (_) async => true,
        revokeRemote: () {
          remoteStarted.complete();
          return remoteDone.future;
        },
        grantStore: ChatSharingGrantStore(
          preferences: Future.syncValue(prefs),
          storageKey: 'concurrent_delete',
        ),
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://example.com',
        ),
      );
      final withdrawal = consent.revokeAll();
      await remoteStarted.future;
      final cleanup = consent.forgetDeletedCloudAccount((
        serverUrl: 'https://example.com',
        accountId: 'deleted',
      ));
      expect(await consent.authorize(destination, interactive: true), isFalse);
      remoteDone.complete();
      await Future.wait([withdrawal, cleanup]);
      expect(await consent.authorize(destination, interactive: true), isTrue);
    });

    test(
      'cloud approval fails when its account ledger cannot be written',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = _FailingGrantStore(await SharedPreferences.getInstance())
          ..failAdd = true;
        final destination = _require(
          ChatSharingDestination.forCloudDisclosure(
            workspaceId: '7',
            accountId: 'account',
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
          ),
        );
        final consent = ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: store,
        );
        await expectLater(
          consent.authorize(destination, interactive: true),
          throwsStateError,
        );
        expect(
          await consent.authorize(destination, interactive: false),
          isFalse,
        );
      },
    );

    test(
      'withdrawal retains an approved account removed before the request',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        const account = (
          serverUrl: 'https://one.example',
          accountId: 'removed-user',
        );
        var accounts = [account];
        var remoteCalls = 0;
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'removed_account',
          ),
          remoteRevocation: RevokeCloudChatSharingUsecase(
            loadAccounts: () async => accounts,
            revokeAccount: (_) async {
              remoteCalls++;
            },
          ),
        );
        final destination = _require(
          ChatSharingDestination.forCloudDisclosure(
            workspaceId: '7',
            accountId: 'removed-user',
            url: 'https://one.example',
            recipient: 'OpenAI',
            routeRevision: 'route',
            scopeRevision: 'scope',
            dataCategories: const [
              'conversation',
              'attachments',
              'tool_results',
            ],
            consentVersion: 1,
          ),
        );
        expect(
          await consent().authorize(destination, interactive: true),
          isTrue,
        );
        expect(
          prefs.getStringList('removed_account')!.join(),
          isNot(contains('removed-user')),
        );
        accounts = [];
        await expectLater(consent().revokeAll(), throwsStateError);
        expect(
          await consent().authorize(destination, interactive: true),
          isFalse,
        );
        expect(remoteCalls, 0);
        accounts = [account];
        await consent().revokeAll();
        expect(remoteCalls, 1);
        expect(
          await consent().authorize(destination, interactive: false),
          isFalse,
        );
      },
    );

    test(
      'cloud sharing stays blocked while the account index is loading',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final loading = Completer<List<CloudSharingAccount>>();
        final started = Completer<void>();
        final remote = RevokeCloudChatSharingUsecase(
          loadAccounts: () {
            started.complete();
            return loading.future;
          },
          revokeAccount: (_) async {},
        );
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async => true,
          remoteRevocation: remote,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'loading_snapshot',
          ),
        );
        final destination = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://one.example',
          ),
        );
        final pending = consent().revokeAll();
        await started.future;
        expect(
          await consent().authorize(destination, interactive: true),
          isFalse,
        );
        loading.complete([]);
        await pending;
      },
    );

    test(
      'concurrent withdrawals retain the earlier account snapshot',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final firstLoad = Completer<List<CloudSharingAccount>>();
        final started = Completer<void>();
        const one = (serverUrl: 'https://one.example', accountId: 'one');
        const two = (serverUrl: 'https://two.example', accountId: 'two');
        var loads = 0;
        final consent = ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'concurrent_snapshot',
          ),
          remoteRevocation: RevokeCloudChatSharingUsecase(
            loadAccounts: () {
              loads++;
              if (loads == 1) {
                started.complete();
                return firstLoad.future;
              }
              return Future.syncValue([two]);
            },
            revokeAccount: (account) async {
              if (account == one) throw StateError('offline');
            },
          ),
        );
        final first = expectLater(consent.revokeAll(), throwsStateError);
        await started.future;
        final second = expectLater(consent.revokeAll(), throwsStateError);
        firstLoad.complete([one, two]);
        await Future.wait([first, second]);
        final destination = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://two.example',
          ),
        );
        expect(
          await consent.authorize(destination, interactive: true),
          isFalse,
        );
      },
    );

    test(
      'unknown account snapshot requires explicit recovery confirmation',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        var indexAvailable = false;
        var revocations = 0;
        final remote = RevokeCloudChatSharingUsecase(
          loadAccounts: () async {
            if (!indexAvailable) throw StateError('index unavailable');
            return [(serverUrl: 'https://one.example', accountId: 'one')];
          },
          revokeAccount: (_) async {
            revocations++;
          },
        );
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async => true,
          remoteRevocation: remote,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'unknown_snapshot',
          ),
        );
        final destination = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://one.example',
          ),
        );
        await expectLater(consent().revokeAll(), throwsStateError);
        indexAvailable = true;
        await expectLater(
          consent().revokeAll(),
          throwsA(isA<CloudSharingSnapshotUnknownException>()),
        );
        expect(
          await consent().authorize(destination, interactive: true),
          isFalse,
        );
        await consent().revokeAll(accountsRestored: true);
        expect(
          await consent().authorize(destination, interactive: true),
          isTrue,
        );
        expect(revocations, 2);
      },
    );

    test(
      'removed cloud account remains pending until reauthenticated',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        const one = (serverUrl: 'https://one.example', accountId: 'one');
        const two = (serverUrl: 'https://two.example', accountId: 'two');
        var accounts = [one, two];
        var offline = true;
        final remote = RevokeCloudChatSharingUsecase(
          loadAccounts: () async => accounts,
          revokeAccount: (account) async {
            if (account == one && offline) throw StateError('offline');
          },
        );
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async => true,
          remoteRevocation: remote,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'snapshot',
          ),
        );
        final destination = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://one.example',
          ),
        );
        await expectLater(consent().revokeAll(), throwsStateError);
        expect(
          prefs.getStringList('snapshot')!.join(),
          isNot(contains('one.example')),
        );
        accounts = [two];
        offline = false;
        await expectLater(consent().revokeAll(), throwsStateError);
        expect(
          await consent().authorize(destination, interactive: true),
          isFalse,
        );
        accounts = [one, two];
        await consent().revokeAll();
        expect(
          await consent().authorize(destination, interactive: true),
          isTrue,
        );
      },
    );

    test(
      'failure clearing cloud pending state stays blocked after restart',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = _FailingGrantStore(prefs)..failComplete = true;
        final destination = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://cloud.example.com',
          ),
        );
        ChatSharingConsent consent() => ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async => true,
          revokeRemote: () async {},
          grantStore: store,
        );
        await expectLater(consent().revokeAll(), throwsStateError);
        expect(
          await consent().authorize(destination, interactive: true),
          isFalse,
        );
        store.failComplete = false;
        await consent().revokeAll();
        expect(
          await consent().authorize(destination, interactive: true),
          isTrue,
        );
      },
    );

    for (final requiresConsent in [false, true]) {
      test(
        'pending cloud withdrawal survives recreation with consent=$requiresConsent',
        () async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          var offline = true;
          var prompts = 0;
          final attempts = <String>[];
          final remote = RevokeCloudChatSharingUsecase(
            loadAccounts: () async => [
              (serverUrl: 'https://one.example', accountId: 'one'),
              (serverUrl: 'https://two.example', accountId: 'two'),
            ],
            revokeAccount: (account) async {
              attempts.add(account.accountId);
              if (account.accountId == 'one' && offline) {
                throw StateError('offline');
              }
            },
          );
          ChatSharingConsent consent() => ChatSharingConsent(
            requiresConsent: requiresConsent,
            prompt: (_) async {
              prompts++;
              return true;
            },
            revokeRemote: remote.call,
            grantStore: ChatSharingGrantStore(
              preferences: Future.syncValue(prefs),
              storageKey: 'pending_cloud',
            ),
          );
          final destination = _require(
            ChatSharingDestination.forCloud(
              workspaceId: '7',
              url: 'https://one.example',
            ),
          );
          await expectLater(consent().revokeAll(), throwsStateError);
          final restarted = consent();
          expect(
            await restarted.authorize(destination, interactive: true),
            isFalse,
          );
          expect(prompts, 0);
          expect(attempts, ['one', 'two']);
          offline = false;
          await restarted.revokeAll();
          expect(attempts, ['one', 'two', 'one', 'two']);
          expect(
            await consent().authorize(destination, interactive: false),
            isFalse,
          );
          expect(
            await consent().authorize(destination, interactive: true),
            isTrue,
          );
        },
      );
    }

    test('a concurrent direct-mode read cannot bypass withdrawal', () async {
      SharedPreferences.setMockInitialValues({});
      final store = _PausedOptOutStore(await SharedPreferences.getInstance());
      final consent = ChatSharingConsent(
        requiresConsent: false,
        prompt: (_) async => true,
        grantStore: store,
      );
      final destination = _require(
        ChatSharingDestination.forModel(_config(), 'https://api.openai.com/v1'),
      );
      final pending = consent.authorize(destination, interactive: false);
      await consent.revokeAll();
      store.read.complete(false);
      expect(await pending, isFalse);
    });
    test(
      'direct withdrawal survives restart and reapproval is scoped',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        var prompts = 0;
        ChatSharingConsent consent() => ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async {
            prompts++;
            return true;
          },
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'direct_grants',
          ),
        );
        final first = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        final other = _require(
          ChatSharingDestination.forModel(
            _config(workspaceId: 'other'),
            'https://api.openai.com/v1',
          ),
        );
        expect(await consent().authorize(first, interactive: false), isTrue);
        expect(prefs.getStringList('direct_grants'), isNull);
        await consent().revokeAll();
        expect(await consent().authorize(first, interactive: false), isFalse);
        expect(await consent().authorize(first, interactive: true), isTrue);
        expect(await consent().authorize(first, interactive: false), isTrue);
        expect(await consent().authorize(other, interactive: false), isFalse);
        expect(prompts, 1);
      },
    );

    test(
      'direct consent fails closed when withdrawal state cannot be read',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = _FailingGrantStore(await SharedPreferences.getInstance())
          ..failRead = true;
        final consent = ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async => true,
          grantStore: store,
        );
        final destination = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        await expectLater(
          consent.authorize(destination, interactive: false),
          throwsStateError,
        );
      },
    );

    test('malformed saved state cannot bypass direct withdrawal', () async {
      for (final malformed in [
        <String>[],
        ['unexpected'],
        ['@cloud-withdrawal-pending-v1'],
        ['@withdrawn-v1', '@cloud-snapshot-unknown-v1'],
      ]) {
        SharedPreferences.setMockInitialValues({'direct_grants': malformed});
        final prefs = await SharedPreferences.getInstance();
        final consent = ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async => true,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'direct_grants',
          ),
        );
        final destination = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        await expectLater(
          consent.authorize(destination, interactive: false),
          throwsFormatException,
        );
      }
    });

    test(
      'failed direct withdrawal blocks sharing until a successful retry',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = _FailingGrantStore(prefs)..failClear = true;
        final consent = ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async => true,
          grantStore: store,
        );
        final destination = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        await expectLater(consent.revokeAll(), throwsStateError);
        expect(
          await consent.authorize(destination, interactive: false),
          isFalse,
        );
        store.failClear = false;
        await consent.revokeAll();
        final restarted = ChatSharingConsent(
          requiresConsent: false,
          prompt: (_) async => true,
          grantStore: store,
        );
        expect(
          await restarted.authorize(destination, interactive: false),
          isFalse,
        );
      },
    );

    test(
      'verified cloud approval survives restart but not server revocation',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async => true,
          grantStore: ChatSharingGrantStore(
            preferences: Future.syncValue(prefs),
            storageKey: 'cloud_grants',
          ),
        );
        ChatSharingDestination destination(int version) => _require(
          ChatSharingDestination.forCloudDisclosure(
            workspaceId: '7',
            accountId: 'private-account',
            url: 'https://cloud.example.com',
            recipient: 'OpenAI',
            routeRevision: 'route',
            scopeRevision: 'scope',
            dataCategories: const [
              'conversation',
              'attachments',
              'tool_results',
            ],
            consentVersion: version,
          ),
        );
        expect(
          await consent().authorize(destination(1), interactive: true),
          isTrue,
        );
        expect(
          await consent().authorize(destination(1), interactive: false),
          isTrue,
        );
        expect(
          await consent().authorize(destination(2), interactive: false),
          isFalse,
        );
        expect(
          prefs.getStringList('cloud_grants')!.join(),
          isNot(contains('private-account')),
        );
        await consent().revokeAll();
        expect(
          await consent().authorize(destination(1), interactive: false),
          isFalse,
        );
      },
    );

    test('blocks future sharing until cloud withdrawal succeeds', () async {
      final pending = Completer<void>();
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );
      var fail = true;
      final consent = ChatSharingConsent(
        prompt: (_) async => true,
        revokeRemote: () => fail ? pending.future : Future.value(),
      );
      expect(await consent.authorize(destination, interactive: true), isTrue);
      final revocation = consent.revokeAll();
      expect(await consent.authorize(destination, interactive: true), isFalse);
      pending.completeError(StateError('offline'));
      await expectLater(revocation, throwsStateError);
      expect(await consent.authorize(destination, interactive: true), isFalse);
      final local = _require(
        ChatSharingDestination.forModel(_config(), 'https://api.openai.com/v1'),
      );
      expect(await consent.authorize(local, interactive: true), isTrue);
      fail = false;
      await consent.revokeAll();
      expect(await consent.authorize(destination, interactive: false), isFalse);
    });

    test('direct mode skips the prompt without creating an approval', () async {
      var prompts = 0;
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );
      final consent = ChatSharingConsent(
        prompt: (_) async {
          prompts++;
          return false;
        },
        requiresConsent: false,
      );
      expect(await consent.authorize(destination, interactive: true), isTrue);
      expect(await consent.authorize(destination, interactive: false), isTrue);
      expect(prompts, 0);
      await consent.revokeAll();
      expect(await consent.authorize(destination, interactive: false), isFalse);
      expect(await consent.authorize(destination, interactive: true), isFalse);
      expect(prompts, 1);
    });

    test(
      'known direct provider grants survive recreation and revocation',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        ChatSharingGrantStore store() => ChatSharingGrantStore(
          preferences: Future.syncValue(prefs),
          storageKey: 'test_grants',
        );
        var prompts = 0;
        ChatSharingConsent consent() => ChatSharingConsent(
          prompt: (_) async {
            prompts++;
            return true;
          },
          grantStore: store(),
        );
        final destination = _require(
          ChatSharingDestination.forModel(
            _config(),
            'https://api.openai.com/v1',
          ),
        );
        final first = consent();
        expect(await first.authorize(destination, interactive: true), isTrue);
        final recreated = consent();
        expect(
          await recreated.authorize(destination, interactive: false),
          isTrue,
        );
        expect(prompts, 1);
        final stored = prefs.getStringList('test_grants')!;
        expect(stored.single, isNot(contains('workspace-1')));
        expect(stored.single, isNot(contains('openai')));
        await recreated.revokeAll();
        expect(
          await consent().authorize(destination, interactive: false),
          isFalse,
        );
      },
    );

    test('custom query routes only retain session permission', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ChatSharingConsent consent() => ChatSharingConsent(
        prompt: (_) async => true,
        grantStore: ChatSharingGrantStore(
          preferences: Future.syncValue(prefs),
          storageKey: 'test_grants',
        ),
      );
      final destination = _require(
        ChatSharingDestination.forModel(
          _config(),
          'https://example.org/v1?tenant=private',
        ),
      );
      final first = consent();
      expect(await first.authorize(destination, interactive: true), isTrue);
      expect(await first.authorize(destination, interactive: false), isTrue);
      expect(
        await consent().authorize(destination, interactive: false),
        isFalse,
      );
      expect(prefs.getStringList('test_grants'), isNull);
    });

    test('failed persistence or withdrawal never authorizes sharing', () async {
      SharedPreferences.setMockInitialValues({});
      final store = _FailingGrantStore(await SharedPreferences.getInstance());
      final destination = _require(
        ChatSharingDestination.forModel(_config(), 'https://api.openai.com/v1'),
      );
      final consent = ChatSharingConsent(
        prompt: (_) async => true,
        grantStore: store,
      );
      store.failAdd = true;
      await expectLater(
        consent.authorize(destination, interactive: true),
        throwsStateError,
      );
      expect(await consent.authorize(destination, interactive: false), isFalse);
      store.failAdd = false;
      expect(await consent.authorize(destination, interactive: true), isTrue);
      store.failClear = true;
      await expectLater(consent.revokeAll(), throwsStateError);
      expect(await consent.authorize(destination, interactive: false), isFalse);
      store.failClear = false;
      await consent.revokeAll();
      expect(await consent.authorize(destination, interactive: false), isFalse);
    });

    test('attempts remote withdrawal even if local clearing fails', () async {
      SharedPreferences.setMockInitialValues({});
      final store = _FailingGrantStore(await SharedPreferences.getInstance())
        ..failClear = true;
      var remoteCalls = 0;
      final consent = ChatSharingConsent(
        prompt: (_) async => true,
        grantStore: store,
        revokeRemote: () async {
          remoteCalls++;
        },
      );
      await expectLater(consent.revokeAll(), throwsStateError);
      expect(remoteCalls, 1);
    });

    test(
      'revocation clears grants and prevents an open prompt from granting',
      () async {
        final pending = Completer<bool>();
        var prompts = 0;
        final consent = ChatSharingConsent(
          prompt: (_) {
            prompts++;
            return prompts == 1 ? Future.syncValue(true) : pending.future;
          },
        );
        final first = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '7',
            url: 'https://cloud.example.com',
          ),
        );
        final second = _require(
          ChatSharingDestination.forCloud(
            workspaceId: '8',
            url: 'https://cloud.example.com',
          ),
        );

        expect(await consent.authorize(first, interactive: true), isTrue);
        final inFlight = consent.authorize(second, interactive: true);
        consent.revokeAll();
        pending.complete(true);
        expect(await inFlight, isFalse);
        expect(await consent.authorize(first, interactive: false), isFalse);
        expect(await consent.authorize(second, interactive: false), isFalse);
      },
    );

    test('a revoked prompt cannot remove the replacement prompt', () async {
      final oldPrompt = Completer<bool>();
      final newPrompt = Completer<bool>();
      var count = 0;
      final consent = ChatSharingConsent(
        prompt: (_) {
          count++;
          return count == 1 ? oldPrompt.future : newPrompt.future;
        },
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );

      final oldRequest = consent.authorize(destination, interactive: true);
      consent.revokeAll();
      final newRequest = consent.authorize(destination, interactive: true);
      oldPrompt.complete(true);
      expect(await oldRequest, isFalse);
      final concurrent = consent.authorize(destination, interactive: true);
      expect(count, 2);
      newPrompt.complete(true);
      expect(await Future.wait([newRequest, concurrent]), [true, true]);
    });

    test('concurrent requests for one key share the prompt', () async {
      final response = Completer<bool>();
      var prompts = 0;
      final consent = ChatSharingConsent(
        prompt: (_) {
          prompts++;

          return response.future;
        },
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );

      final first = consent.authorize(destination, interactive: true);
      final second = consent.authorize(destination, interactive: true);
      expect(prompts, 1);

      response.complete(true);
      expect(await Future.wait([first, second]), [true, true]);
      expect(await consent.authorize(destination, interactive: false), isTrue);
      expect(prompts, 1);
    });

    test('non-interactive requests deny without prompting', () async {
      var prompts = 0;
      final consent = ChatSharingConsent(
        prompt: (_) async {
          prompts++;

          return true;
        },
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );

      expect(await consent.authorize(destination, interactive: false), isFalse);
      expect(prompts, 0);
    });

    test('approval is session-only and denial is not remembered', () async {
      var prompts = 0;
      final approved = ChatSharingConsent(
        prompt: (_) async {
          prompts++;

          return true;
        },
      );
      final destination = _require(
        ChatSharingDestination.forCloud(
          workspaceId: '7',
          url: 'https://cloud.example.com',
        ),
      );

      expect(await approved.authorize(destination, interactive: true), isTrue);
      expect(await approved.authorize(destination, interactive: true), isTrue);
      expect(prompts, 1);

      final freshSession = ChatSharingConsent(
        prompt: (_) async {
          prompts++;

          return false;
        },
      );
      expect(
        await freshSession.authorize(destination, interactive: true),
        isFalse,
      );
      expect(
        await freshSession.authorize(destination, interactive: true),
        isFalse,
      );
      expect(prompts, 3);
    });
  });
}

T _require<T>(T? value) =>
    value ?? (throw StateError('Expected a chat sharing destination'));

class _PausedCleanupStore extends ChatSharingGrantStore {
  new(SharedPreferences preferences)
    : super(
        preferences: Future.syncValue(preferences),
        storageKey: 'test_grants',
      );

  final started = Completer<void>();
  final finished = Completer<void>();

  @override
  Future<void> removeDeletedCloudAccount(String account) {
    started.complete();
    return finished.future;
  }
}

class _PausedOptOutStore extends ChatSharingGrantStore {
  new(SharedPreferences preferences)
    : super(
        preferences: Future.syncValue(preferences),
        storageKey: 'test_grants',
      );

  final read = Completer<bool>();

  @override
  Future<bool> isOptedOut() => read.future;
}

class _FailingGrantStore extends ChatSharingGrantStore {
  new(SharedPreferences preferences)
    : super(
        preferences: Future.syncValue(preferences),
        storageKey: 'test_grants',
      );

  bool failAdd = false;
  bool failClear = false;
  bool failRead = false;
  bool failComplete = false;
  bool failForget = false;

  @override
  Future<bool> isOptedOut() =>
      failRead ? Future.error(StateError('read failed')) : super.isOptedOut();

  @override
  Future<void> add(String key, {String? cloudAccount}) => failAdd
      ? Future.error(StateError('write failed'))
      : super.add(key, cloudAccount: cloudAccount);

  @override
  Future<void> clear({
    bool cloudPending = false,
    Set<String> cloudAccounts = const {},
    bool cloudSnapshotUnknown = false,
  }) => failClear
      ? Future.error(StateError('clear failed'))
      : super.clear(
          cloudPending: cloudPending,
          cloudAccounts: cloudAccounts,
          cloudSnapshotUnknown: cloudSnapshotUnknown,
        );

  @override
  Future<void> completeCloudWithdrawal() => failComplete
      ? Future.error(StateError('completion failed'))
      : super.completeCloudWithdrawal();

  @override
  Future<void> removeDeletedCloudAccount(String account) => failForget
      ? Future.error(StateError('cleanup failed'))
      : super.removeDeletedCloudAccount(account);
}

WorkspaceModelSelectionWithConnectionEntity _config({
  String workspaceId = 'workspace-1',
  String providerId = 'provider-1',
  String connectionId = 'connection-1',
  String modelId = 'model-1',
}) => WorkspaceModelSelectionWithConnectionEntity(
  workspaceModelSelection: .new(
    id: 'selection-1',
    modelId: modelId,
    createdAt: .new(2025),
    updatedAt: .new(2025),
    modelConnectionId: connectionId,
  ),
  modelConnection: .new(
    id: connectionId,
    name: 'Test Connection',
    modelId: modelId,
    createdAt: .new(2025),
    updatedAt: .new(2025),
    workspaceId: workspaceId,
    hasKey: true,
  ),
  modelsProvider: .new(id: providerId, name: 'Test Provider', type: .openai),
);
