import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:auravibes_app/domain/entities/mcp_transport_type.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/services/log_redaction.dart';
import 'package:auravibes_app/services/model_provider_oauth_profiles.dart';
import 'package:auravibes_app/utils/open_system_browser.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jose/jose.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

final _logger = Logger('openai_siwc');

typedef OpenAISiwcAuthorization = ({
  OAuthTokenEntity token,
  String clientId,
  String accountId,
});

class OpenAISiwcService {
  static const issuer = 'https://auth.openai.com';
  static const authorizationEndpoint = '$issuer/api/accounts/authorize';
  static const tokenEndpoint = '$issuer/api/accounts/oauth/token';
  static const jwksEndpoint = '$issuer/.well-known/jwks.json';
  static const resource = 'https://api.openai.com/v1';
  static const dynamicClientId = 'dynamic_agent_client';
  static const hostIdStorageKey = 'openai-siwc-host-id';
  static const redirectPath = '/auth/callback';
  static const appReturnUri = 'auravibes://auth/return';
  static const callbackTimeout = Duration(minutes: 5);
  static const requiredScopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
    'resource.invoke',
    'chatgpt.tokens.use.direct',
  ];

  new({
    Dio? dio,
    FlutterSecureStorage? storage,
    Future<void> Function(Uri uri)? openBrowser,
    this.resolveHostId,
  }) : _dio = dio ?? Dio(),
       _storage =
           storage ??
           const FlutterSecureStorage(
             iOptions: .new(accessibility: .first_unlock_this_device),
           ),
       _openBrowser = openBrowser ?? OpenSystemBrowser.call;

  final Future<String> Function()? resolveHostId;
  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Future<void> Function(Uri uri) _openBrowser;
  Future<String>? _hostId;

  Future<OpenAISiwcAuthorization> authorize({
    String? clientId,
    String? idTokenHint,
    bool Function()? isCancelled,
  }) async {
    var stage = 'load host ID';
    HttpServer? server;
    try {
      final hostId = await _getHostId();
      stage = 'start callback listener';
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final redirectUri = Uri(
        scheme: 'http',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
        path: redirectPath,
      );
      final state = _randomUrlSafe(32);
      final nonce = _randomUrlSafe(32);
      final verifier = _randomUrlSafe(64);
      final challenge = base64Url
          .encode(sha256.convert(utf8.encode(verifier)).bytes)
          .replaceAll('=', '');
      final callback = _listenForCallback(server, state, clientId);
      final response = _waitForCallback(callback, isCancelled);
      _logger.info(
        'SIWC started: platform=${Platform.operatingSystem}, '
        'callback=loopback:${server.port}.',
      );
      stage = 'open authorization page';
      await _openBrowser(
        buildAuthorizeUri(
          clientId: clientId,
          redirectUri: redirectUri.toString(),
          state: state,
          nonce: nonce,
          codeChallenge: challenge,
          hostId: hostId,
          idTokenHint: idTokenHint,
        ),
      );
      stage = 'wait for callback';
      final result = await response;
      final issuedClientId = clientId ?? result.clientId;
      _logger.info('SIWC callback received.');
      stage = 'exchange authorization code';
      final token = await _exchangeCode(
        code: result.code,
        clientId: issuedClientId,
        redirectUri: redirectUri.toString(),
        verifier: verifier,
      );
      final idToken = token.idToken;
      if (idToken == null) {
        throw const FormatException('OpenAI ID token is missing.');
      }
      stage = 'validate ID token';
      final accountId = await _validateIdToken(
        idToken,
        clientId: issuedClientId,
        nonce: nonce,
      );
      _requireScopes(token.scopes);
      _logger.info('SIWC sign-in completed.');

      return (token: token, clientId: issuedClientId, accountId: accountId);
    } on OpenAISiwcCanceledException {
      _logger.info('SIWC canceled at $stage.');
      rethrow;
    } catch (error, stackTrace) {
      _logger.severe(
        'SIWC failed at $stage: ${_safeError(error)}.',
        error,
        stackTrace,
      );
      rethrow;
    } finally {
      final _ = await server?.close(force: true);
    }
  }

  Uri buildAuthorizeUri({
    required String? clientId,
    required String redirectUri,
    required String state,
    required String nonce,
    required String codeChallenge,
    required String hostId,
    String? idTokenHint,
  }) => Uri.parse(authorizationEndpoint).replace(
    queryParameters: {
      'client_id': clientId ?? dynamicClientId,
      'response_type': 'code',
      'redirect_uri': redirectUri,
      'scope': requiredScopes.join(' '),
      'resource': resource,
      'state': state,
      'nonce': nonce,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      'ext_agent_host_id': hostId,
      'agent_name_hint': 'AuraVibes',
      'id_token_hint': ?idTokenHint,
    },
  );

  Future<String> _getHostId() =>
      _hostId ??= resolveHostId?.call() ?? _loadOrCreateHostId();

  Future<String> _loadOrCreateHostId() async {
    final existing = await _storage.read(key: hostIdStorageKey);
    if (existing != null && existing.startsWith('urn:uuid:')) return existing;
    final hostId = 'urn:uuid:${const Uuid().v4()}';
    await _storage.write(key: hostIdStorageKey, value: hostId);

    return hostId;
  }

  Future<_AuthorizationCallback> _listenForCallback(
    HttpServer server,
    String state,
    String? existingClientId,
  ) async {
    await for (final request in server) {
      final uri = request.uri;
      if (uri.path != redirectPath) {
        await _writeResponse(
          request,
          HttpStatus.notFound,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
        );
        continue;
      }
      if (!_constantTimeEquals(uri.queryParameters['state'] ?? '', state)) {
        await _writeResponse(
          request,
          HttpStatus.badRequest,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
        );
        continue;
      }
      final error = uri.queryParameters['error'];
      if (error != null) {
        final canceled = error == 'access_denied';
        await _writeResponse(
          request,
          canceled ? HttpStatus.ok : HttpStatus.badRequest,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
          returnToApp: true,
        );
        if (error == 'access_denied') {
          throw const OpenAISiwcCanceledException();
        }
        throw FormatException('OpenAI authorization failed: $error');
      }
      final code = uri.queryParameters['code'];
      final callbackClientId = uri.queryParameters['client_id'];
      if (code == null || code.isEmpty) {
        await _writeResponse(
          request,
          HttpStatus.badRequest,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
        );
        throw const FormatException('OpenAI authorization code is missing.');
      }
      if (existingClientId != null &&
          callbackClientId != null &&
          callbackClientId != existingClientId) {
        await _writeResponse(
          request,
          HttpStatus.badRequest,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
        );
        throw const FormatException('OpenAI client registration changed.');
      }
      final issuedClientId = callbackClientId ?? existingClientId;
      if (issuedClientId == null ||
          issuedClientId.isEmpty ||
          issuedClientId == dynamicClientId) {
        await _writeResponse(
          request,
          HttpStatus.badRequest,
          title: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_title
              .tr(),
          message: LocaleKeys
              .models_screens_add_provider_oauth_callback_error_message
              .tr(),
        );
        throw const FormatException('OpenAI client registration is missing.');
      }
      await _writeResponse(
        request,
        HttpStatus.ok,
        title: LocaleKeys
            .models_screens_add_provider_oauth_callback_success_title
            .tr(),
        message: LocaleKeys
            .models_screens_add_provider_oauth_callback_success_message
            .tr(),
        returnToApp: true,
      );

      return _AuthorizationCallback(code: code, clientId: issuedClientId);
    }
    throw const FormatException('OpenAI authorization callback ended.');
  }

  Future<_AuthorizationCallback> _waitForCallback(
    Future<_AuthorizationCallback> callback,
    bool Function()? isCancelled,
  ) async {
    if (isCancelled == null) return await callback.timeout(callbackTimeout);
    final result = Completer<_AuthorizationCallback>();
    final timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (isCancelled() && !result.isCompleted) {
        result.completeError(const OpenAISiwcCanceledException());
      }
    });
    unawaited(() async {
      try {
        final value = await callback;
        if (!result.isCompleted) result.complete(value);
      } on Object catch (error, stackTrace) {
        if (!result.isCompleted) result.completeError(error, stackTrace);
      }
    }());
    try {
      return await result.future.timeout(callbackTimeout);
    } finally {
      timer.cancel();
    }
  }

  Future<OAuthTokenEntity> _exchangeCode({
    required String code,
    required String clientId,
    required String redirectUri,
    required String verifier,
  }) async {
    final response = await _dio.post<Object?>(
      tokenEndpoint,
      data: {
        'grant_type': 'authorization_code',
        'client_id': clientId,
        'code': code,
        'code_verifier': verifier,
        'redirect_uri': redirectUri,
        'resource': resource,
      },
      options: .new(
        responseType: .json,
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('OpenAI token response is invalid.');
    }
    final accessToken = data['access_token'];
    final refreshToken = data['refresh_token'];
    final idToken = data['id_token'];
    final tokenType = data['token_type'];
    final expiresIn = data['expires_in'];
    final scope = data['scope'];
    if (accessToken is! String ||
        refreshToken is! String ||
        idToken is! String ||
        tokenType is! String ||
        expiresIn is! int ||
        scope is! String) {
      throw const FormatException('OpenAI token response is incomplete.');
    }

    return OAuthTokenEntity(
      accessToken: accessToken,
      issuedAt: DateTime.now().toUtc(),
      refreshToken: refreshToken,
      idToken: idToken,
      expiresIn: expiresIn,
      tokenType: tokenType,
      scopes: scope.split(' ').where((value) => value.isNotEmpty).toList(),
    );
  }

  Future<String> _validateIdToken(
    String token, {
    required String clientId,
    required String nonce,
  }) async {
    final signature = JsonWebSignature.fromCompactSerialization(token);
    if (signature.commonProtectedHeader.algorithm != 'RS256') {
      throw const FormatException('OpenAI ID token algorithm is invalid.');
    }
    final response = await _dio.get<Object?>(jwksEndpoint);
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('OpenAI signing keys response is invalid.');
    }
    final payload = await signature.getPayload(
      JsonWebKeyStore()..addKeySet(.fromJson(data)),
      allowedAlgorithms: const ['RS256'],
    );
    final claims = payload.jsonContent;
    if (claims is! Map<String, dynamic>) {
      throw const FormatException('OpenAI ID token claims are invalid.');
    }
    final audiences = claims['aud'];
    final validAudience =
        audiences == clientId ||
        audiences is List && audiences.contains(clientId);
    final authorizedParty = claims['azp'];
    if (claims['iss'] != ModelProviderOAuthProfiles.issuer ||
        !validAudience ||
        (authorizedParty != null && authorizedParty != clientId) ||
        claims['nonce'] != nonce ||
        !_isUnexpired(claims['exp'])) {
      throw const FormatException('OpenAI ID token validation failed.');
    }
    final accountId = claims['sub'];
    if (accountId is! String || accountId.isEmpty) {
      throw const FormatException('OpenAI account identity is missing.');
    }

    return accountId;
  }

  void _requireScopes(List<String>? scopes) {
    if (scopes == null || !scopes.toSet().containsAll(requiredScopes)) {
      throw const FormatException(
        'ChatGPT plan access was not granted. Sign in and allow plan usage.',
      );
    }
  }

  Future<void> _writeResponse(
    HttpRequest request,
    int statusCode, {
    required String title,
    required String message,
    bool returnToApp = false,
  }) async {
    request.response.statusCode = statusCode;
    request.response.headers.contentType = .html;
    request.response.write(_callbackPage(title, message, returnToApp));
    final _ = await request.response.close();
  }

  String _callbackPage(String title, String message, bool returnToApp) {
    final escapedTitle = htmlEscape.convert(title);
    final escapedMessage = htmlEscape.convert(message);
    final supportsAppScheme =
        Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
    const returnUri = OpenAISiwcService.appReturnUri;
    final jsReturnUri = jsonEncode(returnUri);
    final autoReturn = returnToApp && supportsAppScheme
        ? '<script>window.setTimeout(() => { window.location.href = $jsReturnUri; }, 900);</script>'
        : '';
    final returnButton = supportsAppScheme
        ? '<a href="$returnUri">${htmlEscape.convert(LocaleKeys.models_screens_add_provider_oauth_callback_return_button.tr())}</a>'
        : '';
    final fallbackMessage = supportsAppScheme
        ? LocaleKeys.models_screens_add_provider_oauth_callback_fallback.tr()
        : LocaleKeys.models_screens_add_provider_oauth_callback_manual_return
              .tr();

    return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="light dark">
  <title>$escapedTitle &middot; AuraVibes</title>
  <style>
    :root { font-family: "Avenir Next", "Segoe UI", sans-serif; color: #1d2923; background: #edf2ef; }
    * { box-sizing: border-box; }
    body { min-height: 100vh; margin: 0; padding: 24px; display: grid; place-items: center; }
    main { width: min(100%, 420px); text-align: center; }
    h1 { margin: 0; font-size: clamp(25px, 6vw, 32px); line-height: 1.2; letter-spacing: -0.025em; }
    p { margin: 16px 0 24px; color: #526159; font-size: 16px; line-height: 1.55; }
    a { min-height: 48px; display: inline-flex; align-items: center; justify-content: center; padding: 0 22px; border-radius: 12px; background: #245b47; color: white; font-weight: 600; text-decoration: none; }
    a:focus-visible { outline: 3px solid #172f24; outline-offset: 3px; }
    .fallback { margin: 18px 0 0; font-size: 14px; }
    @media (prefers-color-scheme: dark) {
      :root { color: #edf5ef; background: #18231d; }
      p { color: #c0cdc4; }
      a { background: #a8d2b8; color: #17271d; }
      a:focus-visible { outline-color: #e4f4e9; }
    }
  </style>
</head>
<body>
  <main>
    <h1>$escapedTitle</h1>
    <p>$escapedMessage</p>
    $returnButton
    <p class="fallback">${htmlEscape.convert(fallbackMessage)}</p>
  </main>
  $autoReturn
</body>
</html>
''';
  }
}

String _safeError(Object error) => switch (error) {
  DioException(:final type, :final response) =>
    'DioException type=$type status=${response?.statusCode}',
  FormatException(:final message) => LogRedaction.redact(message),
  _ => LogRedaction.redact(error.toString()),
};

class const _AuthorizationCallback({
  required final String code,
  required final String clientId,
});

class const OpenAISiwcCanceledException() implements Exception;

String _randomUrlSafe(int byteCount) => base64Url
    .encode(List<int>.generate(byteCount, (_) => Random.secure().nextInt(256)))
    .replaceAll('=', '');

bool _constantTimeEquals(String left, String right) {
  final leftBytes = utf8.encode(left);
  final rightBytes = utf8.encode(right);
  var difference = leftBytes.length ^ rightBytes.length;
  final length = max(leftBytes.length, rightBytes.length);
  for (var index = 0; index < length; index++) {
    final leftByte = index < leftBytes.length ? leftBytes[index] : 0;
    final rightByte = index < rightBytes.length ? rightBytes[index] : 0;
    difference |= leftByte ^ rightByte;
  }

  return difference == 0;
}

bool _isUnexpired(Object? value) =>
    value is num &&
    value > DateTime.now().toUtc().millisecondsSinceEpoch / 1000;
