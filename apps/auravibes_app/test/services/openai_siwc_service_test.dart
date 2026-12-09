import 'dart:convert';
import 'dart:io';

import 'package:auravibes_app/services/openai_siwc_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'styles callback page and returns to app where app links are supported',
    () async {
      final client = HttpClient();
      addTearDown(client.close);
      var callbackPage = '';
      final service = OpenAISiwcService(
        openBrowser: (authorizationUri) async {
          final callbackUri =
              Uri.parse(authorizationUri.queryParameters['redirect_uri']!)
                  .replace(
                    queryParameters: {
                      'state': authorizationUri.queryParameters['state'],
                      'error': 'access_denied',
                    },
                  );
          final request = await client.getUrl(callbackUri);
          final response = await request.close();
          callbackPage = await response.transform(utf8.decoder).join();
        },
        resolveHostId: () async => 'urn:uuid:test-host',
      );

      await expectLater(
        service.authorize(),
        throwsA(isA<OpenAISiwcCanceledException>()),
      );

      expect(callbackPage, contains('place-items: center'));
      expect(callbackPage, contains('font-family:'));
      final supportsAppScheme =
          Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
      expect(
        callbackPage.contains('href="auravibes://auth/return"'),
        supportsAppScheme,
      );
      expect(callbackPage.contains('window.location.href'), supportsAppScheme);
      expect(callbackPage.contains('manual_return'), !supportsAppScheme);
    },
  );

  test('builds the official SIWC authorization request', () {
    final service = OpenAISiwcService(
      openBrowser: (_) => Future<void>.value(),
      resolveHostId: () async => 'urn:uuid:host-1',
    );
    final uri = service.buildAuthorizeUri((
      clientId: null,
      redirectUri: 'http://127.0.0.1:1234/auth/callback',
      state: 'state',
      nonce: 'nonce',
      codeChallenge: 'challenge',
      hostId: 'urn:uuid:host-1',
      idTokenHint: null,
    ));

    expect(uri.origin, 'https://auth.openai.com');
    expect(uri.path, '/api/accounts/authorize');
    expect(uri.queryParameters['client_id'], 'dynamic_agent_client');
    expect(
      uri.queryParameters['redirect_uri'],
      'http://127.0.0.1:1234/auth/callback',
    );
    expect(uri.queryParameters['code_challenge_method'], 'S256');
    expect(uri.queryParameters['resource'], 'https://api.openai.com/v1');
    expect(uri.queryParameters['ext_agent_host_id'], 'urn:uuid:host-1');
    expect(
      uri.queryParameters['scope']!.split(' '),
      containsAll(OpenAISiwcService.requiredScopes),
    );
  });

  test('reuses a registered client ID for reauthorization', () {
    final service = OpenAISiwcService(openBrowser: (_) => Future<void>.value());
    final uri = service.buildAuthorizeUri((
      clientId: 'oaiapp_registered',
      redirectUri: 'http://127.0.0.1:1234/auth/callback',
      state: 'state',
      nonce: 'nonce',
      codeChallenge: 'challenge',
      hostId: 'urn:uuid:host-1',
      idTokenHint: null,
    ));

    expect(uri.queryParameters['client_id'], 'oaiapp_registered');
  });
}
