import 'dart:convert';
import 'dart:io';

import 'package:auravibes_app/services/model_provider_oauth_profiles.dart';
import 'package:auravibes_app/services/openai_siwc_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jose/jose.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('exchanges code and validates signed ID token', () async {
    final result = await _authorizeWithSignedToken();

    expect(result.clientId, 'registered-client');
    expect(result.accountId, 'account-1');
    expect(result.token.scopes, OpenAISiwcService.requiredScopes);
  });

  test('rejects token when required plan scopes are missing', () async {
    await expectLater(
      _authorizeWithSignedToken(scopes: 'openid profile'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects ID token with a different audience', () async {
    await expectLater(
      _authorizeWithSignedToken(claimOverrides: {'aud': 'other-client'}),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects callback without authorization code', () async {
    final client = HttpClient();
    addTearDown(client.close);
    int? callbackStatus;
    final service = OpenAISiwcService(
      openBrowser: (authorizationUri) async {
        final callbackUri =
            Uri.parse(authorizationUri.queryParameters['redirect_uri']!)
                .replace(
                  queryParameters: {
                    'state': authorizationUri.queryParameters['state'],
                  },
                );
        final request = await client.getUrl(callbackUri);
        final response = await request.close();
        callbackStatus = response.statusCode;
        await response.drain<void>();
      },
      resolveHostId: () async => 'urn:uuid:test-host',
    );

    await expectLater(service.authorize(), throwsA(isA<FormatException>()));
    expect(callbackStatus, HttpStatus.badRequest);
  });

  test('rejects callback when registered client changes', () async {
    final client = HttpClient();
    addTearDown(client.close);
    int? callbackStatus;
    final service = OpenAISiwcService(
      openBrowser: (authorizationUri) async {
        final callbackUri =
            Uri.parse(authorizationUri.queryParameters['redirect_uri']!)
                .replace(
                  queryParameters: {
                    'state': authorizationUri.queryParameters['state'],
                    'code': 'authorization-code',
                    'client_id': 'different-client',
                  },
                );
        final request = await client.getUrl(callbackUri);
        final response = await request.close();
        callbackStatus = response.statusCode;
        await response.drain<void>();
      },
      resolveHostId: () async => 'urn:uuid:test-host',
    );

    await expectLater(
      service.authorize(clientId: 'registered-client'),
      throwsA(isA<FormatException>()),
    );
    expect(callbackStatus, HttpStatus.badRequest);
  });

  test('cancels while waiting when caller reports cancellation', () async {
    final service = OpenAISiwcService(
      openBrowser: (_) => Future<void>.value(),
      resolveHostId: () async => 'urn:uuid:test-host',
    );

    await expectLater(
      service.authorize(isCancelled: () => true),
      throwsA(isA<OpenAISiwcCanceledException>()),
    );
  });

  test('reuses a valid host ID from secure storage', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = _FakeSecureStorage();
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((_) async => 'urn:uuid:legacy-host');

    final hostId = await _hostIdUsedByAuthorize(
      storage: storage,
      loadPreferences: () async => preferences,
    );

    expect(hostId, 'urn:uuid:legacy-host');
  });

  test(
    'falls back to shared preferences when secure storage is unavailable',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final storage = _FakeSecureStorage();
      when(() => storage.read(key: any(named: 'key'))).thenAnswer(
        (_) async => throw PlatformException(
          code: '-34018',
          message: 'A required entitlement is not present.',
        ),
      );

      final firstHostId = await _hostIdUsedByAuthorize(
        storage: storage,
        loadPreferences: () async => preferences,
      );

      expect(firstHostId, startsWith('urn:uuid:'));
      expect(
        preferences.getString(OpenAISiwcService.hostIdStorageKey),
        firstHostId,
      );

      final secondHostId = await _hostIdUsedByAuthorize(
        storage: storage,
        loadPreferences: () async => preferences,
      );

      expect(secondHostId, firstHostId);
    },
  );
}

class _FakeSecureStorage extends Mock implements FlutterSecureStorage {}

Future<String> _hostIdUsedByAuthorize({
  required FlutterSecureStorage storage,
  required Future<SharedPreferences> Function() loadPreferences,
}) async {
  final client = HttpClient();
  addTearDown(client.close);
  late String hostId;
  final service = OpenAISiwcService(
    storage: storage,
    loadPreferences: loadPreferences,
    openBrowser: (authorizationUri) async {
      hostId = authorizationUri.queryParameters['ext_agent_host_id']!;
      final callbackUri =
          Uri.parse(authorizationUri.queryParameters['redirect_uri']!).replace(
            queryParameters: {
              'state': authorizationUri.queryParameters['state'],
              'error': 'access_denied',
            },
          );
      final request = await client.getUrl(callbackUri);
      final response = await request.close();
      await response.drain<void>();
    },
  );

  await expectLater(
    service.authorize(),
    throwsA(isA<OpenAISiwcCanceledException>()),
  );

  return hostId;
}

Future<OpenAISiwcAuthorization> _authorizeWithSignedToken({
  String? scopes,
  Map<String, Object?> claimOverrides = const {},
}) {
  final client = HttpClient();
  final signingKey = JsonWebKey.fromJson({
    ...JsonWebKey.generate('RS256').toJson(),
    'kid': 'test-key',
  });
  final publicKey = signingKey.toPublicJson();
  var nonce = '';
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.uri.path.endsWith('/oauth/token')) {
            handler.resolve(
              Response<Object?>(
                data: {
                  'access_token': 'access-token',
                  'refresh_token': 'refresh-token',
                  'id_token': _signedIdToken(signingKey, nonce, claimOverrides),
                  'token_type': 'Bearer',
                  'expires_in': 3600,
                  'scope': scopes ?? OpenAISiwcService.requiredScopes.join(' '),
                },
                requestOptions: options,
              ),
            );

            return;
          }

          handler.resolve(
            Response<Object?>(
              data: {
                'keys': [publicKey],
              },
              requestOptions: options,
            ),
          );
        },
      ),
    );
  final service = OpenAISiwcService(
    dio: dio,
    openBrowser: (authorizationUri) async {
      nonce = authorizationUri.queryParameters['nonce']!;
      final callbackUri =
          Uri.parse(authorizationUri.queryParameters['redirect_uri']!).replace(
            queryParameters: {
              'state': authorizationUri.queryParameters['state'],
              'code': 'authorization-code',
              'client_id': 'registered-client',
            },
          );
      final request = await client.getUrl(callbackUri);
      final response = await request.close();
      await response.drain<void>();
    },
    resolveHostId: () async => 'urn:uuid:test-host',
  );

  addTearDown(client.close);
  addTearDown(dio.close);

  return service.authorize(clientId: 'registered-client');
}

String _signedIdToken(
  JsonWebKey signingKey,
  String nonce,
  Map<String, Object?> claimOverrides,
) {
  final claims = {
    'iss': ModelProviderOAuthProfiles.issuer,
    'aud': 'registered-client',
    'nonce': nonce,
    'exp': DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + 3600,
    'sub': 'account-1',
    ...claimOverrides,
  };
  final builder = JsonWebSignatureBuilder()
    ..jsonContent = claims
    ..setProtectedHeader('kid', 'test-key')
    ..addRecipient(signingKey, algorithm: 'RS256');

  return builder.build().toCompactSerialization();
}
