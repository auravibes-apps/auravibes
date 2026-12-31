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
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jose/jose.dart';
import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

final _logger = Logger('openai_siwc');

typedef OpenAISiwcAuthorization = ({
  OAuthTokenEntity token,
  String clientId,
  String accountId,
});

typedef OpenAISiwcAuthorizeRequest = ({
  String? clientId,
  String redirectUri,
  String state,
  String nonce,
  String codeChallenge,
  String hostId,
  String? idTokenHint,
});

class _AuthorizationContext {
  new({
    required this.hostId,
    required this.options,
    required this.redirectUri,
    required this.pkce,
    required this.response,
    required this.progress,
  });

  final String hostId;
  final _AuthorizationOptions options;
  final Uri redirectUri;
  final _PkceValues pkce;
  final Future<_AuthorizationCallback> response;
  final _AuthorizationProgress progress;
}

typedef _AuthorizationOptions = ({
  String? clientId,
  String? idTokenHint,
  bool Function()? isCancelled,
});

typedef _PkceValues = ({
  String state,
  String nonce,
  String verifier,
  String challenge,
});

typedef _OAuthTokenFields = ({
  String accessToken,
  String refreshToken,
  String idToken,
  String tokenType,
  int expiresIn,
  String scope,
});

class _AuthorizationProgress {
  String stage = 'load host ID';
  HttpServer? server;
}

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
    Future<SharedPreferences> Function()? loadPreferences,
    Future<void> Function(Uri uri)? openBrowser,
    this.resolveHostId,
  }) : _dio = dio ?? Dio(),
       _storage =
           storage ??
           const FlutterSecureStorage(
             iOptions: .new(accessibility: .first_unlock_this_device),
           ),
       _loadPreferences = loadPreferences ?? SharedPreferences.getInstance,
       _openBrowser = openBrowser ?? OpenSystemBrowser.call;

  final Future<String> Function()? resolveHostId;
  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Future<SharedPreferences> Function() _loadPreferences;
  final Future<void> Function(Uri uri) _openBrowser;
  Future<String>? _hostId;

  Future<OpenAISiwcAuthorization> authorize({
    String? clientId,
    String? idTokenHint,
    bool Function()? isCancelled,
  }) async {
    final progress = _AuthorizationProgress();
    try {
      final options = (
        clientId: clientId,
        idTokenHint: idTokenHint,
        isCancelled: isCancelled,
      );

      return await _runAuthorization(options, progress);
    } finally {
      final _ = await progress.server?.close(force: true);
    }
  }

  Uri buildAuthorizeUri(OpenAISiwcAuthorizeRequest request) =>
      Uri.parse(authorizationEndpoint).replace(
        queryParameters: {
          'client_id': request.clientId ?? dynamicClientId,
          'response_type': 'code',
          'redirect_uri': request.redirectUri,
          'scope': requiredScopes.join(' '),
          'resource': resource,
          'state': request.state,
          'nonce': request.nonce,
          'code_challenge': request.codeChallenge,
          'code_challenge_method': 'S256',
          'ext_agent_host_id': request.hostId,
          'agent_name_hint': 'AuraVibes',
          'id_token_hint': ?request.idTokenHint,
        },
      );
}

void _logAuthorizationCanceled(String stage) =>
    _logger.info('SIWC canceled at $stage.');

void _logAuthorizationFailure(
  String stage,
  Object error,
  StackTrace stackTrace,
) => _logger.severe(
  'SIWC failed at $stage: ${_safeError(error)}.',
  error,
  stackTrace,
);

void _logAuthorizationError(String stage, Object error, StackTrace stackTrace) {
  if (error is OpenAISiwcCanceledException) {
    _logAuthorizationCanceled(stage);

    return;
  }

  _logAuthorizationFailure(stage, error, stackTrace);
}

extension OpenAISiwcAuthorizationRunner on OpenAISiwcService {
  Future<OpenAISiwcAuthorization> _runAuthorization(
    _AuthorizationOptions options,
    _AuthorizationProgress progress,
  ) async {
    try {
      return await _performAuthorization(options, progress);
    } catch (error, stackTrace) {
      _logAuthorizationError(progress.stage, error, stackTrace);
      rethrow;
    }
  }

  Future<OpenAISiwcAuthorization> _performAuthorization(
    _AuthorizationOptions options,
    _AuthorizationProgress progress,
  ) async {
    final context = await _AuthorizationContextFactory(this)
        .start(options, progress);
    final result = await _receiveAuthorizationCallback(context);

    return await _completeAuthorization(result, context);
  }
}

class _AuthorizationContextFactory {
  new(this._service);

  final OpenAISiwcService _service;

  Future<_AuthorizationContext> start(
    _AuthorizationOptions options,
    _AuthorizationProgress progress,
  ) async {
    progress.stage = 'load host ID';
    final hostId = await _service._getHostId();
    progress.stage = 'start callback listener';

    return await _createAuthorizationContext(hostId, options, progress);
  }

  Future<_AuthorizationContext> _createAuthorizationContext(
    String hostId,
    _AuthorizationOptions options,
    _AuthorizationProgress progress,
  ) async {
    final server = await _bindCallbackServer(progress);
    final pkce = _createPkceValues();
    final response = _authorizationCallback(server, pkce, options);

    return _AuthorizationContext(
      hostId: hostId,
      options: options,
      redirectUri: _callbackRedirectUri(server),
      pkce: pkce,
      response: response,
      progress: progress,
    );
  }

  Future<_AuthorizationCallback> _authorizationCallback(
    HttpServer server,
    _PkceValues pkce,
    _AuthorizationOptions options,
  ) {
    final callback = _OpenAISiwcCallbackHandler().listen(
      server,
      pkce.state,
      options.clientId,
    );
    _logCallbackListenerStarted(server);

    return _service._waitForCallback(callback, options.isCancelled);
  }

  Uri _callbackRedirectUri(HttpServer server) => Uri(
    scheme: 'http',
    host: InternetAddress.loopbackIPv4.address,
    port: server.port,
    path: OpenAISiwcService.redirectPath,
  );

  void _logCallbackListenerStarted(HttpServer server) => _logger.info(
    'SIWC started: platform=${Platform.operatingSystem}, '
    'callback=loopback:${server.port}.',
  );

  Future<HttpServer> _bindCallbackServer(
    _AuthorizationProgress progress,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    progress.server = server;

    return server;
  }

  _PkceValues _createPkceValues() {
    final state = _randomUrlSafe(32);
    final nonce = _randomUrlSafe(32);
    final verifier = _randomUrlSafe(64);
    final challenge = base64Url
        .encode(sha256.convert(utf8.encode(verifier)).bytes)
        .replaceAll('=', '');

    return (
      state: state,
      nonce: nonce,
      verifier: verifier,
      challenge: challenge,
    );
  }
}

extension OpenAISiwcAuthorizationCallback on OpenAISiwcService {
  Future<_AuthorizationCallback> _receiveAuthorizationCallback(
    _AuthorizationContext context,
  ) async {
    context.progress.stage = 'open authorization page';
    await _openBrowser(_authorizationUri(context));
    context.progress.stage = 'wait for callback';

    return await _awaitAuthorizationCallback(context.response);
  }

  Uri _authorizationUri(_AuthorizationContext context) => buildAuthorizeUri((
    clientId: context.options.clientId,
    redirectUri: context.redirectUri.toString(),
    state: context.pkce.state,
    nonce: context.pkce.nonce,
    codeChallenge: context.pkce.challenge,
    hostId: context.hostId,
    idTokenHint: context.options.idTokenHint,
  ));

  Future<_AuthorizationCallback> _awaitAuthorizationCallback(
    Future<_AuthorizationCallback> response,
  ) async {
    final result = await response;
    _logger.info('SIWC callback received.');

    return result;
  }
}

extension OpenAISiwcAuthorizationCompletion on OpenAISiwcService {
  Future<OpenAISiwcAuthorization> _completeAuthorization(
    _AuthorizationCallback result,
    _AuthorizationContext context,
  ) async {
    final issuedClientId = context.options.clientId ?? result.clientId;
    final token = await _exchangeAuthorizationCode(
      result,
      context,
      issuedClientId,
    );
    final accountId = await _validateAuthorizationToken(
      token,
      context,
      issuedClientId,
    );
    _logger.info('SIWC sign-in completed.');

    return (token: token, clientId: issuedClientId, accountId: accountId);
  }

  Future<OAuthTokenEntity> _exchangeAuthorizationCode(
    _AuthorizationCallback result,
    _AuthorizationContext context,
    String clientId,
  ) {
    context.progress.stage = 'exchange authorization code';

    return _exchangeCode(
      code: result.code,
      clientId: clientId,
      redirectUri: context.redirectUri.toString(),
      verifier: context.pkce.verifier,
    );
  }

  Future<String> _validateAuthorizationToken(
    OAuthTokenEntity token,
    _AuthorizationContext context,
    String clientId,
  ) async {
    final idToken = token.idToken;
    if (idToken == null) {
      throw const FormatException('OpenAI ID token is missing.');
    }
    context.progress.stage = 'validate ID token';
    final accountId = await _validateIdToken(
      idToken,
      clientId: clientId,
      nonce: context.pkce.nonce,
    );
    _requireScopes(token.scopes);

    return accountId;
  }

  Future<String> _getHostId() => _hostId ??=
      resolveHostId?.call() ?? _loadOrCreateHostId(_storage, _loadPreferences);
}

Future<String> _loadOrCreateHostId(
  FlutterSecureStorage storage,
  Future<SharedPreferences> Function() loadPreferences,
) async {
  final secureHostId = _validHostId(await _readSecureHostId(storage));
  if (secureHostId != null) return secureHostId;

  final preferences = await loadPreferences();
  final storedHostId = _validHostId(
    preferences.getString(OpenAISiwcService.hostIdStorageKey),
  );
  if (storedHostId != null) return storedHostId;

  return await _createHostId(preferences);
}

Future<String?> _readSecureHostId(FlutterSecureStorage storage) async {
  try {
    return await storage.read(key: OpenAISiwcService.hostIdStorageKey);
  } on PlatformException {
    // Host ID is non-secret and sent in the authorize URL; keychain may be
    // unavailable.
    return null;
  }
}

Future<String> _createHostId(SharedPreferences preferences) async {
  final hostId = 'urn:uuid:${const Uuid().v4()}';
  final _ = await preferences.setString(
    OpenAISiwcService.hostIdStorageKey,
    hostId,
  );

  return hostId;
}

String? _validHostId(String? value) =>
    value != null && value.startsWith('urn:uuid:') ? value : null;

class _OpenAISiwcCallbackHandler {
  Future<_AuthorizationCallback> listen(
    HttpServer server,
    String state,
    String? existingClientId,
  ) async {
    await for (final request in server) {
      final callback = await _handleCallbackRequest(
        request,
        state,
        existingClientId,
      );
      if (callback != null) return callback;
    }
    throw const FormatException('OpenAI authorization callback ended.');
  }

  Future<_AuthorizationCallback?> _handleCallbackRequest(
    HttpRequest request,
    String state,
    String? existingClientId,
  ) async {
    final uri = request.uri;
    if (!await _isValidCallbackRequest(request, uri, state)) return null;

    return await _handleAuthorizedRequest(request, uri, existingClientId);
  }

  Future<_AuthorizationCallback?> _handleAuthorizedRequest(
    HttpRequest request,
    Uri uri,
    String? existingClientId,
  ) async {
    final error = uri.queryParameters['error'];
    if (error != null) return await _handleCallbackError(request, error);

    return await _completeCodeCallback(request, uri, existingClientId);
  }

  Future<_AuthorizationCallback> _completeCodeCallback(
    HttpRequest request,
    Uri uri,
    String? existingClientId,
  ) async {
    final code = await _authorizationCode(request, uri.queryParameters['code']);
    final clientId = await _callbackClientId(
      request,
      uri.queryParameters['client_id'],
      existingClientId,
    );
    await _writeCallbackSuccess(request);

    return _AuthorizationCallback(code: code, clientId: clientId);
  }

  Future<bool> _isValidCallbackRequest(
    HttpRequest request,
    Uri uri,
    String state,
  ) async {
    if (uri.path != OpenAISiwcService.redirectPath) {
      await _writeCallbackError(request, HttpStatus.notFound);

      return false;
    }
    if (_constantTimeEquals(uri.queryParameters['state'] ?? '', state)) {
      return true;
    }
    await _writeCallbackError(request, HttpStatus.badRequest);

    return false;
  }

  Future<String> _authorizationCode(HttpRequest request, String? code) async {
    if (code != null && code.isNotEmpty) return code;
    await _writeCallbackError(request, HttpStatus.badRequest);
    throw const FormatException('OpenAI authorization code is missing.');
  }

  Future<void> _writeCallbackSuccess(HttpRequest request) =>
      _writeCallbackResponse(request, (
        statusCode: HttpStatus.ok,
        title: LocaleKeys
            .models_screens_add_provider_oauth_callback_success_title
            .tr(),
        message: LocaleKeys
            .models_screens_add_provider_oauth_callback_success_message
            .tr(),
        returnToApp: true,
      ));

  Future<_AuthorizationCallback?> _handleCallbackError(
    HttpRequest request,
    String error,
  ) async {
    final canceled = error == 'access_denied';
    await _writeCallbackError(
      request,
      canceled ? HttpStatus.ok : HttpStatus.badRequest,
      returnToApp: true,
    );
    if (canceled) throw const OpenAISiwcCanceledException();
    throw FormatException('OpenAI authorization failed: $error');
  }

  Future<String> _callbackClientId(
    HttpRequest request,
    String? callbackClientId,
    String? existingClientId,
  ) async {
    if (_clientRegistrationChanged(existingClientId, callbackClientId)) {
      await _writeCallbackError(request, HttpStatus.badRequest);
      throw const FormatException('OpenAI client registration changed.');
    }
    final issuedClientId = callbackClientId ?? existingClientId;
    if (issuedClientId == null || !_isUsableClientId(issuedClientId)) {
      await _writeCallbackError(request, HttpStatus.badRequest);
      throw const FormatException('OpenAI client registration is missing.');
    }

    return issuedClientId;
  }

  Future<void> _writeCallbackError(
    HttpRequest request,
    int statusCode, {
    bool returnToApp = false,
  }) => _writeCallbackResponse(request, (
    statusCode: statusCode,
    title: LocaleKeys.models_screens_add_provider_oauth_callback_error_title
        .tr(),
    message: LocaleKeys.models_screens_add_provider_oauth_callback_error_message
        .tr(),
    returnToApp: returnToApp,
  ));
}

extension OpenAISiwcAuthorizationFlow on OpenAISiwcService {
  Future<_AuthorizationCallback> _waitForCallback(
    Future<_AuthorizationCallback> callback,
    bool Function()? isCancelled,
  ) {
    if (isCancelled == null) {
      return callback.timeout(OpenAISiwcService.callbackTimeout);
    }

    return _waitForCallbackWithCancellation(callback, isCancelled);
  }
}

Future<_AuthorizationCallback> _waitForCallbackWithCancellation(
  Future<_AuthorizationCallback> callback,
  bool Function() isCancelled,
) {
  final result = Completer<_AuthorizationCallback>();
  final timer = Timer.periodic(
    const Duration(milliseconds: 100),
    (_) => _completeOnCancellation(result, isCancelled),
  );
  unawaited(_forwardCallbackResult(callback, result));

  return _awaitCallbackResult(result, timer);
}

Future<_AuthorizationCallback> _awaitCallbackResult(
  Completer<_AuthorizationCallback> result,
  Timer timer,
) async {
  try {
    return await result.future.timeout(OpenAISiwcService.callbackTimeout);
  } finally {
    timer.cancel();
  }
}

extension OpenAISiwcTokenExchange on OpenAISiwcService {
  Future<OAuthTokenEntity> _exchangeCode({
    required String code,
    required String clientId,
    required String redirectUri,
    required String verifier,
  }) async {
    final response = await _dio.post<Object?>(
      OpenAISiwcService.tokenEndpoint,
      data: {
        'grant_type': 'authorization_code',
        'client_id': clientId,
        'code': code,
        'code_verifier': verifier,
        'redirect_uri': redirectUri,
        'resource': OpenAISiwcService.resource,
      },
      options: .new(
        responseType: .json,
        contentType: Headers.formUrlEncodedContentType,
      ),
    );

    return _parseOAuthTokenResponse(response.data);
  }

  Future<String> _validateIdToken(
    String token, {
    required String clientId,
    required String nonce,
  }) async {
    final claims = await _verifiedIdTokenClaims(token);

    return _validatedAccountId(claims, clientId, nonce);
  }

  Future<Map<String, dynamic>> _verifiedIdTokenClaims(String token) async {
    final signature = JsonWebSignature.fromCompactSerialization(token);
    if (signature.commonProtectedHeader.algorithm != 'RS256') {
      throw const FormatException('OpenAI ID token algorithm is invalid.');
    }
    final payload = await _verifiedPayload(signature);
    if (payload.jsonContent is! Map<String, dynamic>) {
      throw const FormatException('OpenAI ID token claims are invalid.');
    }

    return payload.jsonContent as Map<String, dynamic>;
  }

  Future<JosePayload> _verifiedPayload(JsonWebSignature signature) async {
    final response = await _dio.get<Object?>(OpenAISiwcService.jwksEndpoint);
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('OpenAI signing keys response is invalid.');
    }

    return await signature.getPayload(
      JsonWebKeyStore()..addKeySet(.fromJson(data)),
      allowedAlgorithms: const ['RS256'],
    );
  }

  String _validatedAccountId(
    Map<String, dynamic> claims,
    String clientId,
    String nonce,
  ) {
    if (!_hasExpectedIdTokenClaims(claims, clientId, nonce)) {
      throw const FormatException('OpenAI ID token validation failed.');
    }
    final accountId = claims['sub'];
    if (accountId is! String || accountId.isEmpty) {
      throw const FormatException('OpenAI account identity is missing.');
    }

    return accountId;
  }

  bool _hasExpectedIdTokenClaims(
    Map<String, dynamic> claims,
    String clientId,
    String nonce,
  ) {
    final audiences = claims['aud'];
    final validAudience =
        audiences == clientId ||
        audiences is List && audiences.contains(clientId);
    final authorizedParty = claims['azp'];

    return claims['iss'] == ModelProviderOAuthProfiles.issuer &&
        validAudience &&
        (authorizedParty == null || authorizedParty == clientId) &&
        claims['nonce'] == nonce &&
        _isUnexpired(claims['exp']);
  }

  void _requireScopes(List<String>? scopes) {
    if (scopes == null ||
        !scopes.toSet().containsAll(OpenAISiwcService.requiredScopes)) {
      throw const FormatException(
        'ChatGPT plan access was not granted. Sign in and allow plan usage.',
      );
    }
  }
}

Future<void> _forwardCallbackResult(
  Future<_AuthorizationCallback> callback,
  Completer<_AuthorizationCallback> result,
) async {
  try {
    final value = await callback;
    if (!result.isCompleted) result.complete(value);
  } on Object catch (error, stackTrace) {
    if (!result.isCompleted) result.completeError(error, stackTrace);
  }
}

void _completeOnCancellation(
  Completer<_AuthorizationCallback> result,
  bool Function() isCancelled,
) {
  if (isCancelled() && !result.isCompleted) {
    result.completeError(const OpenAISiwcCanceledException());
  }
}

OAuthTokenEntity _parseOAuthTokenResponse(Object? data) {
  final fields = _oauthTokenFields(data);

  return _oauthTokenFromFields(fields);
}

OAuthTokenEntity _oauthTokenFromFields(_OAuthTokenFields fields) =>
    OAuthTokenEntity(
      accessToken: fields.accessToken,
      issuedAt: DateTime.now().toUtc(),
      refreshToken: fields.refreshToken,
      idToken: fields.idToken,
      expiresIn: fields.expiresIn,
      tokenType: fields.tokenType,
      scopes: _oauthScopes(fields.scope),
    );

List<String> _oauthScopes(String scope) =>
    scope.split(' ').where((value) => value.isNotEmpty).toList();

_OAuthTokenFields _oauthTokenFields(Object? data) {
  final fields = _oauthTokenMap(data);
  if (!_hasRequiredOAuthStrings(fields) || !_hasOAuthExpiry(fields)) {
    throw const FormatException('OpenAI token response is incomplete.');
  }

  return _typedOAuthTokenFields(fields);
}

Map<String, dynamic> _oauthTokenMap(Object? data) {
  if (data is Map<String, dynamic>) return data;
  throw const FormatException('OpenAI token response is invalid.');
}

_OAuthTokenFields _typedOAuthTokenFields(Map<String, dynamic> data) => (
  accessToken: data['access_token'] as String,
  refreshToken: data['refresh_token'] as String,
  idToken: data['id_token'] as String,
  tokenType: data['token_type'] as String,
  expiresIn: data['expires_in'] as int,
  scope: data['scope'] as String,
);

bool _hasRequiredOAuthStrings(Map<String, dynamic> data) =>
    data['access_token'] is String &&
    data['refresh_token'] is String &&
    data['id_token'] is String &&
    data['token_type'] is String &&
    data['scope'] is String;

bool _hasOAuthExpiry(Map<String, dynamic> data) => data['expires_in'] is int;

typedef _CallbackResponse = ({
  int statusCode,
  String title,
  String message,
  bool returnToApp,
});

Future<void> _writeCallbackResponse(
  HttpRequest request,
  _CallbackResponse response,
) async {
  request.response.statusCode = response.statusCode;
  request.response.headers.contentType = .html;
  request.response.write(_callbackPage(response));
  final _ = await request.response.close();
}

String _callbackPage(_CallbackResponse response) {
  final supportsAppScheme =
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  final page = _callbackPageTemplate
      .replaceAll('{{title}}', htmlEscape.convert(response.title))
      .replaceAll('{{message}}', htmlEscape.convert(response.message));

  return _callbackPageActions(page, response, supportsAppScheme);
}

String _callbackPageActions(
  String page,
  _CallbackResponse response,
  bool supportsAppScheme,
) => page
    .replaceAll('{{returnButton}}', _callbackReturnButton(supportsAppScheme))
    .replaceAll('{{fallback}}', _callbackFallback(supportsAppScheme))
    .replaceAll(
      '{{autoReturn}}',
      _callbackRedirect(
        response.returnToApp && supportsAppScheme,
        OpenAISiwcService.appReturnUri,
      ),
    );

bool _clientRegistrationChanged(
  String? existingClientId,
  String? callbackClientId,
) =>
    existingClientId != null &&
    callbackClientId != null &&
    callbackClientId != existingClientId;

bool _isUsableClientId(String clientId) =>
    clientId.isNotEmpty && clientId != OpenAISiwcService.dynamicClientId;

String _callbackReturnButton(bool supportsAppScheme) => supportsAppScheme
    ? '<a href="${OpenAISiwcService.appReturnUri}">${htmlEscape.convert(LocaleKeys.models_screens_add_provider_oauth_callback_return_button.tr())}</a>'
    : '';

String _callbackFallback(bool supportsAppScheme) {
  if (supportsAppScheme) {
    return htmlEscape.convert(
      LocaleKeys.models_screens_add_provider_oauth_callback_fallback.tr(),
    );
  }

  return htmlEscape.convert(
    LocaleKeys.models_screens_add_provider_oauth_callback_manual_return.tr(),
  );
}

String _callbackRedirect(bool returnToApp, String returnUri) => returnToApp
    ? '<script>window.setTimeout(() => { window.location.href = ${jsonEncode(returnUri)}; }, 900);</script>'
    : '';

const _callbackPageTemplate = '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="light dark">
  <title>{{title}} &middot; AuraVibes</title>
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
    <h1>{{title}}</h1>
    <p>{{message}}</p>
    {{returnButton}}
    <p class="fallback">{{fallback}}</p>
  </main>
  {{autoReturn}}
</body>
</html>
''';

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
  return _constantTimeBytesEqual(utf8.encode(left), utf8.encode(right));
}

bool _constantTimeBytesEqual(List<int> leftBytes, List<int> rightBytes) {
  var difference = leftBytes.length ^ rightBytes.length;
  difference |= _paddedByteDifference(leftBytes, rightBytes);

  return difference == 0;
}

int _paddedByteDifference(List<int> leftBytes, List<int> rightBytes) {
  var difference = 0;
  final length = max(leftBytes.length, rightBytes.length);
  for (var index = 0; index < length; index++) {
    difference |=
        (index < leftBytes.length ? leftBytes[index] : 0) ^
        (index < rightBytes.length ? rightBytes[index] : 0);
  }

  return difference;
}

bool _isUnexpired(Object? value) =>
    value is num &&
    value > DateTime.now().toUtc().millisecondsSinceEpoch / 1000;
