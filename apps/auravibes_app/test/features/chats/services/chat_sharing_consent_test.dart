import 'dart:async';

import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/features/chats/services/chat_sharing_consent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatSharingDestination', () {
    test('normalizes endpoint and strips credentials, query and fragment', () {
      final destination = _require(
        ChatSharingDestination.forModel(
          _config(),
          'HTTPS://User:Pass@Example.ORG:443/proxy/?token=private#frag',
        ),
      );
      final sameDestination = _require(
        ChatSharingDestination.forModel(
          _config(),
          'https://example.org/proxy?other=1',
        ),
      );

      expect(destination.normalizedEndpoint(), 'https://example.org/proxy');
      expect(destination.origin(), 'https://example.org');
      expect(destination.approvalKey(), sameDestination.approvalKey());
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
  });

  group('ChatSharingConsent', () {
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
