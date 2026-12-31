import 'dart:async';
import 'dart:convert';

import 'package:auravibes_app/domain/entities/model_connection_entity.dart';
import 'package:auravibes_app/features/models/data/cloud_model_store.dart';
import 'package:auravibes_app/features/models/models/model_provider_verification.dart';
import 'package:auravibes_app/features/models/providers/add_model_provider_state.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/models/usecases/cloud_model_connection_usecases.dart';
import 'package:auravibes_app/services/openrouter_authorization.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:riverpod/riverpod.dart';

class _UnusedCloudActions extends Fake implements CloudModelConnectionUsecases;

void main() {
  test('iOS rejects OpenRouter cloud creation before verification', () async {
    debugDefaultTargetPlatformOverride = .iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final store = CloudModelStore('workspace', _UnusedCloudActions());
    await expectLater(
      store.createModelConnection(
        const ModelConnectionToCreate(
          name: 'OpenRouter',
          workspaceId: 'workspace',
          modelId: 'openrouter',
          key: 'fake',
        ),
      ),
      throwsA(isA<ProviderVerificationRequiredException>()),
    );
  });

  test('iOS isolates authorized keys and rejects manual changes', () async {
    debugDefaultTargetPlatformOverride = .iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final container = ProviderContainer.test(
      overrides: [
        apiModelProvidersProvider.overrideWith((_, _) async => const []),
      ],
    );
    expect(
      await container.read(
        apiModelProvidersProvider(workspaceId: 'workspace').future,
      ),
      isEmpty,
    );
    final provider = addModelProviderStateProvider('workspace');
    var notifications = 0;
    final subscription = container.listen(provider, (_, _) {
      notifications++;
    });
    final notifier = container.read(provider.notifier)
      ..setKey('previous')
      ..setUrl('https://example.org')
      ..setModel('openrouter')
      ..setKey('manual')
      ..setUrl('https://example.org');
    expect(subscription.read().key, isNull);
    expect(notifications, greaterThan(0));
    expect(subscription.read().url, isNull);
    final attempt = OpenRouterAuthorization(
      client: MockClient(
        (_) async => http.Response('{"key":"sk-or-fake"}', 200),
      ),
    );
    expect(await notifier.authorizeOpenRouter(attempt, 'code'), isTrue);
    expect(subscription.read().key, 'sk-or-fake');
    notifier.setModel(null);
    expect(subscription.read().key, isNull);
  });

  test('only native iOS OpenRouter uses this flow', () {
    debugDefaultTargetPlatformOverride = .iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(OpenRouterAuthorization.requires('openrouter'), isTrue);
    expect(OpenRouterAuthorization.requires('openai'), isFalse);
    debugDefaultTargetPlatformOverride = .android;
    expect(OpenRouterAuthorization.requires('openrouter'), isFalse);
  });

  test(
    'one verifier per attempt, no callback, single pinned exchange',
    () async {
      var sent = http.Request('GET', .new());
      final attempt = OpenRouterAuthorization(
        client: MockClient((request) async {
          sent = request;

          return http.Response('{"key":"sk-or-fake"}', 200);
        }),
      );
      final other = OpenRouterAuthorization();
      addTearDown(other.cancel);
      expect(attempt.uri.origin, 'https://openrouter.ai');
      expect(attempt.uri.path, '/auth');
      expect(attempt.uri.queryParameters, isNot(contains('callback_url')));
      expect(attempt.uri, isNot(other.uri));
      expect(await attempt.exchange('example'), 'sk-or-fake');
      expect(await attempt.exchange('example'), isNull);
      expect(sent.followRedirects, isFalse);
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://openrouter.ai/api/v1/auth/keys');
      final body = jsonDecode(sent.body) as Map<String, dynamic>;
      expect(body['code'], 'example');
      expect(body['code_challenge_method'], 'S256');
      final verifier = body['code_verifier'] as String;
      expect(verifier, hasLength(43));
      expect(attempt.uri.toString(), isNot(contains(verifier)));
      expect(
        attempt.uri.queryParameters['code_challenge'],
        base64Url
            .encode(sha256.convert(ascii.encode(verifier)).bytes)
            .replaceAll('=', ''),
      );
    },
  );

  test('cancellation discards a late response', () async {
    final response = Completer<http.Response>();
    final attempt = OpenRouterAuthorization(
      client: MockClient((_) => response.future),
    );
    final result = attempt.exchange('code');
    attempt.cancel();
    response.complete(http.Response('{"key":"sk-or-fake"}', 200));
    expect(await result, isNull);
    expect(await attempt.exchange('code'), isNull);
  });

  test('rejects keys and malformed codes without sending them', () async {
    for (final code in ['', 'sk-or-fake', 'two words', 'a' * 2049]) {
      final attempt = OpenRouterAuthorization(
        client: MockClient((_) => fail('unexpected request')),
      );
      expect(await attempt.exchange(code), isNull);
    }
  });

  test('fails closed on denial, redirects and malformed payloads', () async {
    for (final response in [
      http.Response('{"key":"sk-or-fake"}', 403),
      http.Response('{"key":"sk-or-fake"}', 307),
      http.Response('bad json', 200),
      http.Response('{"key":42}', 200),
    ]) {
      final attempt = OpenRouterAuthorization(
        client: MockClient((_) async => response),
      );
      expect(await attempt.exchange('code'), isNull);
    }
  });
}
