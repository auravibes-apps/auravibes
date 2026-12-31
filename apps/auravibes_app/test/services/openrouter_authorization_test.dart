import 'dart:async';
import 'dart:convert';

import 'package:auravibes_app/features/models/providers/add_model_provider_state.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/services/openrouter_authorization.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:riverpod/riverpod.dart';

Future<ProviderContainer> _container() async {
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

  return container;
}

void main() {
  test('native mobile and desktop platforms support local OAuth', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(OpenRouterAuthorization.supportsOAuth('openrouter'), isTrue);
    for (final platform in [
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        OpenRouterAuthorization.supportsOAuth('openrouter'),
        isTrue,
        reason: '$platform',
      );
    }
    expect(OpenRouterAuthorization.supportsOAuth('openai'), isFalse);
    expect(OpenRouterAuthorization.isOpenRouter('openrouter'), isTrue);
    expect(OpenRouterAuthorization.isOpenRouter('openai'), isFalse);
  });

  test('OpenRouter accepts manual API keys and edits on iOS', () async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = .iOS;
    final container = await _container();
    final provider = addModelProviderStateProvider('workspace');
    final notifier = container.read(provider.notifier)
      ..setKey('ignored')
      ..setUrl('https://example.org')
      ..setModel('openrouter');
    expect(container.read(provider).key, isNull);
    expect(container.read(provider).url, isNull);
    notifier
      ..setKey('manual')
      ..setUrl('https://example.org');
    expect(container.read(provider).key, 'manual');
    expect(container.read(provider).url, 'https://example.org');
    expect(container.read(provider).useOpenRouterOAuth, isFalse);
    notifier.setModel(null);
    expect(container.read(provider).key, isNull);
  });

  test('OAuth method clears manual credentials and exchanges a key', () async {
    final container = await _container();
    final provider = addModelProviderStateProvider('workspace');
    final notifier = container.read(provider.notifier)
      ..setModel('openrouter')
      ..setKey('manual')
      ..setUrl('https://example.org')
      ..setOpenRouterOAuth(true);
    expect(container.read(provider).key, isNull);
    expect(container.read(provider).url, isNull);
    notifier
      ..setKey('manual')
      ..setUrl('https://example.org');
    expect(container.read(provider).key, isNull);
    expect(container.read(provider).url, isNull);
    final attempt = OpenRouterAuthorization(
      client: MockClient(
        (_) async => http.Response('{"key":"sk-or-fake"}', 200),
      ),
    );
    expect(await notifier.authorizeOpenRouter(attempt, 'code'), isTrue);
    expect(container.read(provider).key, 'sk-or-fake');
    expect(container.read(provider).url, isNull);
    notifier.setOpenRouterOAuth(false);
    expect(container.read(provider).useOpenRouterOAuth, isFalse);
    expect(container.read(provider).key, isNull);
    notifier.setKey('manual');
    expect(container.read(provider).key, 'manual');
  });

  test('late OAuth response does not overwrite method switch', () async {
    final response = Completer<http.Response>();
    final attempt = OpenRouterAuthorization(
      client: MockClient((_) => response.future),
    );
    final container = await _container();
    final provider = addModelProviderStateProvider('workspace');
    final notifier = container.read(provider.notifier)
      ..setModel('openrouter')
      ..setOpenRouterOAuth(true);
    final pending = notifier.authorizeOpenRouter(attempt, 'code');
    notifier
      ..setOpenRouterOAuth(false)
      ..setKey('manual');
    response.complete(http.Response('{"key":"sk-or-late"}', 200));
    expect(await pending, isFalse);
    expect(container.read(provider).key, 'manual');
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
