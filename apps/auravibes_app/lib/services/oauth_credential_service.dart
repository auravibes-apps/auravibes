import 'dart:async';

import 'package:auravibes_app/data/repositories/service_connection_repository.dart';
import 'package:auravibes_app/domain/entities/mcp_transport_type.dart';
import 'package:auravibes_app/domain/entities/service_connection_auth_status.dart';
import 'package:auravibes_app/domain/entities/service_connection_entity.dart';
import 'package:auravibes_app/features/service_connections/providers/service_connection_repository_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/services/mcp_service/oauth_authentication_canceled_exception.dart';
import 'package:auravibes_app/services/model_provider_auth_mode.dart';
import 'package:auravibes_app/services/provider_eligibility.dart';
import 'package:auravibes_app/services/url/public_url_guard.dart';
import 'package:dio/dio.dart';
import 'package:riverpod/riverpod.dart';

class OAuthCredentialService {
  new(this._serviceConnectionRepository, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            .new(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 10),
            ),
          );

  final ServiceConnectionRepository _serviceConnectionRepository;
  final Dio _dio;
  final Map<String, Future<OAuthTokenEntity>> _refreshes = {};

  Future<McpAuthenticationType> resolveMcpAuthentication(
    String? serviceConnectionId,
  ) => _resolveMcpAuthentication(serviceConnectionId, refresh: true);

  /// Reads a saved MCP credential without refreshing or persisting it.
  Future<McpAuthenticationType> resolveMcpAuthenticationForTest(
    String? serviceConnectionId,
  ) => _resolveMcpAuthentication(serviceConnectionId, refresh: false);

  Future<String> getValidAccessToken(String serviceConnectionId) async {
    final token = await refreshIfNeeded(serviceConnectionId);

    return token.accessToken;
  }

  Future<OAuthTokenEntity> refreshIfNeeded(String serviceConnectionId) async {
    final context = await _loadCachedTokenContext(serviceConnectionId);
    if (_tokenStillValid(context.row.expiresAt)) {
      return _cachedToken(context.row, context.secret, context.scopes);
    }

    return await forceRefresh(serviceConnectionId);
  }

  Future<OAuthTokenEntity> forceRefresh(String serviceConnectionId) {
    final existing = _refreshes[serviceConnectionId];
    if (existing != null) return existing;

    final refresh = _forceRefresh(serviceConnectionId);
    _refreshes[serviceConnectionId] = refresh;

    return refresh.whenComplete(() {
      final _ = _refreshes.remove(serviceConnectionId);
    });
  }

  Future<void> persistOAuthTokenUpdate({
    required String serviceConnectionId,
    required OAuthTokenEntity token,
  }) async {
    final row = await _requiredServiceConnection(serviceConnectionId);
    await _serviceConnectionRepository.updateOAuthToken(
      id: row.id,
      token: token,
    );
  }

  Future<void> markReauthRequired(
    String serviceConnectionId, {
    String error = '',
  }) async {
    await _serviceConnectionRepository.markReauthRequired(
      serviceConnectionId,
      error: error.isEmpty ? null : error,
    );
  }

  Future<McpAuthenticationType> _resolveMcpAuthentication(
    String? serviceConnectionId, {
    required bool refresh,
  }) async {
    if (serviceConnectionId == null || serviceConnectionId.isEmpty) {
      return const McpAuthenticationType.none();
    }

    final row = await _serviceConnectionRepository.getById(serviceConnectionId);
    if (row == null || !row.isEnabled) {
      return const McpAuthenticationType.none();
    }

    return await _resolveRowAuthentication(
      row,
      serviceConnectionId,
      refresh: refresh,
    );
  }
}

typedef _OAuthRefreshContext = ({
  ServiceConnectionEntity row,
  ServiceConnectionMetadata metadata,
  String refreshToken,
  String? clientSecret,
});

typedef _OAuthRefreshRequest = ({
  Uri tokenUri,
  String refreshToken,
  String? clientId,
  String? clientSecret,
  String? resource,
  List<String> previousScopes,
});

typedef _OAuthCachedTokenContext = ({
  ServiceConnectionEntity row,
  ServiceConnectionSecretOAuth2 secret,
  List<String> scopes,
});

extension _OAuthCredentialAuthentication on OAuthCredentialService {
  Future<McpAuthenticationType> _resolveRowAuthentication(
    ServiceConnectionEntity row,
    String serviceConnectionId, {
    required bool refresh,
  }) => switch (row.authenticationType) {
    .none => Future.syncValue(const McpAuthenticationType.none()),
    .apiKey => _headerAuthentication(row.id),
    .bearerToken => _bearerAuthentication(row.id),
    .oauth2 => _oauthAuthentication(row, serviceConnectionId, refresh: refresh),
  };

  Future<McpAuthenticationType> _bearerAuthentication(String id) async {
    final secret = await _serviceConnectionRepository.readSecret(id);
    if (secret is! ServiceConnectionSecretBearerToken) {
      throw const FormatException('Invalid bearer credential payload.');
    }

    return McpAuthenticationType.bearerToken(bearerToken: secret.bearerToken);
  }

  Future<McpAuthenticationType> _headerAuthentication(String id) async {
    final secret = await _serviceConnectionRepository.readSecret(id);
    if (secret is! ServiceConnectionSecretHttpHeaders) {
      return const McpAuthenticationType.none();
    }

    return McpAuthenticationType.httpHeaders(headers: secret.headers);
  }

  Future<McpAuthenticationType> _oauthAuthentication(
    ServiceConnectionEntity row,
    String serviceConnectionId, {
    required bool refresh,
  }) async {
    final token = refresh
        ? await refreshIfNeeded(serviceConnectionId)
        : await _cachedTokenWithoutRefresh(row);

    return _oauthAuthenticationFromToken(row, token);
  }

  McpAuthenticationType _oauthAuthenticationFromToken(
    ServiceConnectionEntity row,
    OAuthTokenEntity token,
  ) {
    final metadata = ServiceConnectionAuthCodec.decodeMetadata(
      row.metadataJson,
    );

    return McpAuthenticationType.oauth(
      token: token,
      clientId: _requiredMetadataValue(metadata.clientId),
      authorizationEndpoint: _requiredMetadataValue(
        metadata.authorizationEndpoint,
      ),
      tokenEndpoint: _requiredMetadataValue(metadata.tokenEndpoint),
      resource: metadata.resource,
    );
  }

  Future<OAuthTokenEntity> _cachedTokenWithoutRefresh(
    ServiceConnectionEntity row,
  ) async {
    if (!_tokenStillValid(row.expiresAt)) {
      throw const McpOAuthException(LocaleKeys.mcp_modal_oauth_expired);
    }
    final secret = await _serviceConnectionRepository.readSecret(row.id);
    if (secret is! ServiceConnectionSecretOAuth2) {
      throw const FormatException('Credential is not OAuth2.');
    }
    final scopes = ServiceConnectionAuthCodec.decodeMetadata(row.metadataJson)
        .scopes;

    return _cachedToken(row, secret, scopes);
  }

  String _requiredMetadataValue(String? value) {
    if (value != null && value.isNotEmpty) return value;

    throw const McpOAuthException(LocaleKeys.mcp_modal_oauth_configuration);
  }
}

extension _OAuthCredentialCachedTokenOperations on OAuthCredentialService {
  Future<_OAuthCachedTokenContext> _loadCachedTokenContext(String id) async {
    final row = await _requiredServiceConnection(id);
    final secret = await _serviceConnectionRepository.readSecret(row.id);
    if (secret is! ServiceConnectionSecretOAuth2) {
      throw const FormatException('Credential is not OAuth2.');
    }

    return (
      row: row,
      secret: secret,
      scopes: ServiceConnectionAuthCodec.decodeMetadata(row.metadataJson)
          .scopes,
    );
  }

  bool _tokenStillValid(DateTime? expiresAt) =>
      expiresAt == null ||
      DateTime.now().isBefore(expiresAt.subtract(const Duration(minutes: 5)));

  OAuthTokenEntity _cachedToken(
    ServiceConnectionEntity row,
    ServiceConnectionSecretOAuth2 secret,
    List<String> scopes,
  ) {
    final issuedAt = row.lastRefreshedAt ?? row.updatedAt;

    return ServiceConnectionAuthCodec.tokenFromSecret(
      secret: secret,
      issuedAt: issuedAt,
      expiresIn: _expiresIn(row.expiresAt, issuedAt),
      scopes: scopes,
    );
  }

  int? _expiresIn(DateTime? expiresAt, DateTime issuedAt) =>
      expiresAt?.difference(issuedAt).inSeconds;
}

extension _OAuthCredentialRefresh on OAuthCredentialService {
  Future<OAuthTokenEntity> _forceRefresh(String serviceConnectionId) async {
    final context = await _loadRefreshContext(serviceConnectionId);
    try {
      return await _performRefresh(context);
    } on DioException catch (error) {
      await _handleDioRefreshFailure(serviceConnectionId, error);
      rethrow;
    } on FormatException {
      await markReauthRequired(
        serviceConnectionId,
        error: 'OAuth refresh response was invalid.',
      );
      rethrow;
    }
  }

  Future<OAuthTokenEntity> _performRefresh(_OAuthRefreshContext context) async {
    final token = await _requestRefreshToken(await _refreshRequest(context));
    await _persistRefreshedToken(context.row.id, token);

    return token;
  }

  Future<void> _persistRefreshedToken(String id, OAuthTokenEntity token) =>
      _serviceConnectionRepository.updateOAuthToken(id: id, token: token);

  Future<void> _handleDioRefreshFailure(
    String serviceConnectionId,
    DioException error,
  ) async {
    if (!_isInvalidGrant(error)) return;
    await markReauthRequired(
      serviceConnectionId,
      error: 'OAuth refresh token was rejected.',
    );
  }
}

extension _OAuthCredentialTokenRequests on OAuthCredentialService {
  Future<OAuthTokenEntity> _requestRefreshToken(
    _OAuthRefreshRequest request,
  ) async {
    final response = await _postRefreshToken(request);
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid OAuth refresh response.');
    }

    return _tokenFromRefreshResponse(
      data,
      previousRefreshToken: request.refreshToken,
      previousScopes: request.previousScopes,
    );
  }

  Future<Response<Object?>> _postRefreshToken(_OAuthRefreshRequest request) =>
      _dio.post<Object?>(
        request.tokenUri.toString(),
        data: _refreshTokenData(request),
        options: _refreshTokenOptions(),
      );

  Map<String, String> _refreshTokenData(_OAuthRefreshRequest request) => {
    'grant_type': 'refresh_token',
    'refresh_token': request.refreshToken,
    if (request.clientId case final value? when value.isNotEmpty)
      'client_id': value,
    if (request.clientSecret case final value? when value.isNotEmpty)
      'client_secret': value,
    if (request.resource case final value? when value.isNotEmpty)
      'resource': value,
  };

  Options _refreshTokenOptions() => .new(
    followRedirects: false,
    responseType: ResponseType.json,
    contentType: Headers.formUrlEncodedContentType,
  );

  OAuthTokenEntity _tokenFromRefreshResponse(
    Map<String, dynamic> data, {
    required String previousRefreshToken,
    required List<String> previousScopes,
  }) => _refreshTokenEntity(
    data,
    previousRefreshToken,
    _refreshScopes(data['scope'], previousScopes),
  );

  OAuthTokenEntity _refreshTokenEntity(
    Map<String, dynamic> data,
    String previousRefreshToken,
    List<String> scopes,
  ) {
    final values = _refreshTokenValues(data, previousRefreshToken);

    return OAuthTokenEntity(
      accessToken: _requiredRefreshAccessToken(data),
      issuedAt: .now(),
      refreshToken: values.refreshToken,
      idToken: values.idToken,
      expiresIn: values.expiresIn,
      tokenType: values.tokenType,
      scopes: scopes,
    );
  }

  String _requiredRefreshAccessToken(Map<String, dynamic> data) {
    final accessToken = data['access_token'];
    if (accessToken is String && accessToken.isNotEmpty) return accessToken;

    throw const FormatException('Invalid OAuth refresh access token.');
  }

  List<String> _refreshScopes(Object? value, List<String> fallback) =>
      switch (value) {
        final String scope when scope.isNotEmpty => scope.split(' '),
        _ => fallback,
      };
}

extension _OAuthCredentialRefreshContext on OAuthCredentialService {
  Future<_OAuthRefreshContext> _loadRefreshContext(String id) async {
    final row = await _requiredServiceConnection(id);
    final secret = await _oauthSecret(row.id);
    final decoded = ServiceConnectionAuthCodec.decodeMetadata(row.metadataJson);

    return (
      row: row,
      metadata: decoded,
      refreshToken: await _requiredRefreshToken(id, secret, decoded),
      clientSecret: secret.clientSecret,
    );
  }

  Future<ServiceConnectionSecretOAuth2> _oauthSecret(String id) async {
    final secret = await _serviceConnectionRepository.readSecret(id);
    if (secret is ServiceConnectionSecretOAuth2) return secret;

    throw const FormatException('Credential is not OAuth2.');
  }

  Future<String> _requiredRefreshToken(
    String id,
    ServiceConnectionSecretOAuth2 secret,
    ServiceConnectionMetadata metadata,
  ) async {
    final refreshToken = secret.refreshToken;
    if (refreshToken != null &&
        refreshToken.isNotEmpty &&
        metadata.tokenEndpoint != null) {
      return refreshToken;
    }

    await markReauthRequired(id, error: 'Missing OAuth refresh configuration.');
    throw const FormatException('Missing OAuth refresh configuration.');
  }

  Future<_OAuthRefreshRequest> _refreshRequest(
    _OAuthRefreshContext context,
  ) async {
    final metadata = context.metadata;
    final tokenEndpoint = metadata.tokenEndpoint;
    if (ProviderEligibility.restricted &&
        ModelProviderOAuthProfiles.isCodexProvider(metadata.provider) &&
        tokenEndpoint != ModelProviderOAuthProfiles.tokenEndpoint) {
      throw const FormatException('Unexpected ChatGPT token endpoint.');
    }
    if (tokenEndpoint == null) {
      throw const FormatException('Missing OAuth token endpoint.');
    }

    return _refreshRequestWithUri(
      context,
      metadata,
      await PublicUrlGuard.requireHttpsUri(tokenEndpoint),
    );
  }

  _OAuthRefreshRequest _refreshRequestWithUri(
    _OAuthRefreshContext context,
    ServiceConnectionMetadata metadata,
    Uri tokenUri,
  ) => (
    tokenUri: tokenUri,
    refreshToken: context.refreshToken,
    clientId: metadata.clientId,
    clientSecret: context.clientSecret,
    resource: metadata.resource,
    previousScopes: metadata.scopes,
  );

  Future<ServiceConnectionEntity> _requiredServiceConnection(String id) async {
    final row = await _serviceConnectionRepository.getById(id);
    if (row == null) throw StateError('Service connection not found: $id');

    return row;
  }

  bool _isInvalidGrant(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] == 'invalid_grant') return true;

    return false;
  }
}

({String refreshToken, String? idToken, int? expiresIn, String? tokenType})
_refreshTokenValues(Map<String, dynamic> data, String previousRefreshToken) => (
  refreshToken: data['refresh_token'] as String? ?? previousRefreshToken,
  idToken: data['id_token'] as String?,
  expiresIn: data['expires_in'] as int?,
  tokenType: data['token_type'] as String?,
);

// coverage:ignore-start
// Required: Riverpod provider wiring is exercised through integration callers.
final oauthCredentialServiceProvider = Provider<OAuthCredentialService>((ref) {
  return OAuthCredentialService(ref.watch(serviceConnectionRepositoryProvider));
});
// coverage:ignore-end
