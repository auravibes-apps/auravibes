import 'dart:convert';

import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/database/drift/tables/service_connections.dart';
import 'package:auravibes_app/data/repositories/service_connection_repository.dart';
import 'package:auravibes_app/domain/entities/mcp_transport_type.dart';
import 'package:auravibes_app/domain/entities/service_connection_auth_status.dart';
import 'package:auravibes_app/services/encryption_service.dart';
import 'package:auravibes_app/services/mcp_service/mcp_oauth_exception.dart';
import 'package:auravibes_app/services/model_provider_auth_mode.dart';
import 'package:auravibes_app/services/oauth_credential_service.dart';
import 'package:auravibes_app/services/secret_key_manager.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/database/drift/database_test_utils.dart';

final class _FakeHttpClientAdapter({
  required final Future<ResponseBody> Function(RequestOptions options) onFetch,
}) implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {
    final _ = Object();
  }
}

void main() {
  final _ = TestWidgetsFlutterBinding.ensureInitialized();
  group('OAuthCredentialService', () {
    final database = AppDatabase(
      connection: DatabaseConnection(NativeDatabase.memory()),
    );
    var isFirstTest = true;
    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      if (isFirstTest) {
        isFirstTest = false;

        return;
      }

      await clearAppDatabase(database);
    });
    tearDownAll(database.close);

    Future<_Fixture> createFixture() async {
      final row = await database
          .into(database.workspaces)
          .insertReturning(
            WorkspacesCompanion.insert(name: 'Workspace', type: .local),
          );

      return _Fixture(
        database: database,
        encryption: .new(_FakeSecretKeyManager()),
        workspaceId: row.id,
      );
    }

    test(
      'creates MCP bearer credential without storing auth on MCP row',
      () async {
        final fixture = await createFixture();
        final repository = fixture.serviceConnectionRepository;
        final credentialId = await repository.createMcpServiceConnection(
          workspaceId: fixture.workspaceId,
          profile: const McpServiceConnectionProfile(
            name: 'Server',
            authenticationType: .bearerToken(bearerToken: 'plain-bearer'),
          ),
        );
        if (credentialId == null) fail('Bearer credential was not created.');

        final credential = await (fixture.database.select(
          fixture.database.serviceConnections,
        )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
        final encrypted = credential.encryptedAuthValue;
        if (encrypted == null) fail('Bearer credential was not encrypted.');
        final decrypted = await fixture.encryption.readCredential(encrypted);
        final secret = ServiceConnectionAuthCodec.decodeSecret(decrypted);

        expect(credential.kind, ServiceConnectionKindTable.mcpServer);
        expect(
          credential.authenticationType,
          ServiceAuthenticationTypeTable.bearerToken,
        );
        expect(secret, isA<ServiceConnectionSecretBearerToken>());
        final bearer = secret as ServiceConnectionSecretBearerToken;
        expect(bearer.bearerToken, 'plain-bearer');
        expect(encrypted, isNot(contains('plain-bearer')));
      },
    );

    test('refreshIfNeeded rotates access and refresh tokens once', () async {
      var refreshCalls = 0;
      final dio = Dio()
        ..httpClientAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async {
            refreshCalls++;
            expect(options.followRedirects, isFalse);
            final data = options.data;
            final body = data is FormData
                ? {for (final field in data.fields) field.key: field.value}
                : Map<String, dynamic>.from(data as Map);
            expect(body['resource'], 'https://api.githubcopilot.com/mcp/');

            return ResponseBody.fromString(
              jsonEncode({
                'access_token': 'next-access',
                'refresh_token': 'next-refresh',
                'expires_in': 3600,
                'token_type': 'Bearer',
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          },
        );
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
        dio: dio,
      );
      final credentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: .new(
              name: 'Server',
              authenticationType: McpAuthenticationType.oauth(
                token: .new(
                  accessToken: 'old-access',
                  issuedAt: DateTime.now().subtract(const Duration(hours: 2)),
                  refreshToken: 'old-refresh',
                  expiresIn: 1,
                ),
                clientId: 'client-id',
                authorizationEndpoint: 'https://1.1.1.1/authorize',
                tokenEndpoint: 'https://1.1.1.1/token',
                resource: 'https://api.githubcopilot.com/mcp/',
              ),
            ),
          );
      if (credentialId == null) fail('OAuth credential was not created.');

      final results = await Future.wait([
        service.refreshIfNeeded(credentialId),
        service.refreshIfNeeded(credentialId),
      ]);

      expect(results.map((token) => token.accessToken), [
        'next-access',
        'next-access',
      ]);
      expect(refreshCalls, 1);
      final row = await (fixture.database.select(
        fixture.database.serviceConnections,
      )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
      final encrypted = row.encryptedAuthValue;
      if (encrypted == null) fail('OAuth credential was not encrypted.');
      final secret = ServiceConnectionAuthCodec.decodeSecret(
        await fixture.encryption.readCredential(encrypted),
      );
      expect(secret, isA<ServiceConnectionSecretOAuth2>());
      expect(
        (secret as ServiceConnectionSecretOAuth2).refreshToken,
        'next-refresh',
      );
    });

    test('rejects an unexpected ChatGPT token endpoint before HTTP', () async {
      var called = false;
      final dio = Dio()
        ..httpClientAdapter = _FakeHttpClientAdapter(
          onFetch: (_) async {
            called = true;
            throw StateError('Unexpected HTTP request');
          },
        );
      final fixture = await createFixture();
      final credentialId = await _insertOAuthCredential(
        fixture,
        secret: const ServiceConnectionSecretOAuth2(
          accessToken: 'access',
          refreshToken: 'refresh',
        ),
        metadata: const ServiceConnectionMetadata(
          tokenEndpoint: 'https://1.1.1.1/token',
        ),
        serviceId: 'openai-codex',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
        dio: dio,
      );
      await expectLater(
        service.forceRefresh(credentialId),
        throwsA(isA<FormatException>()),
      );
      expect(called, isFalse);
    });

    test('refreshes and persists a ChatGPT OAuth credential', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async {
            expect(
              options.uri.toString(),
              ModelProviderOAuthProfiles.tokenEndpoint,
            );
            expect(options.followRedirects, isFalse);

            return ResponseBody.fromString(
              jsonEncode({
                'access_token': 'new-access',
                'refresh_token': 'new-refresh',
                'expires_in': 3600,
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          },
        );
      final fixture = await createFixture();
      final credentialId = await _insertOAuthCredential(
        fixture,
        secret: const ServiceConnectionSecretOAuth2(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
        ),
        metadata: const ServiceConnectionMetadata(
          tokenEndpoint: ModelProviderOAuthProfiles.tokenEndpoint,
        ),
        serviceId: 'openai-codex',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
        dio: dio,
      );
      expect(await service.getValidAccessToken(credentialId), 'new-access');
      final secret = await fixture.serviceConnectionRepository.readSecret(
        credentialId,
      ) as ServiceConnectionSecretOAuth2;
      expect(secret.refreshToken, 'new-refresh');
      expect(await service.getValidAccessToken(credentialId), 'new-access');
    });

    test('token updates preserve existing refresh token', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );
      final credentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: .new(
              name: 'Server',
              authenticationType: McpAuthenticationType.oauth(
                token: .new(
                  accessToken: 'old-access',
                  issuedAt: DateTime.now(),
                  refreshToken: 'stable-refresh',
                  expiresIn: 3600,
                ),
                clientId: 'client-id',
                authorizationEndpoint: 'https://1.1.1.1/authorize',
                tokenEndpoint: 'https://1.1.1.1/token',
              ),
            ),
          );
      if (credentialId == null) fail('OAuth credential was not created.');

      await service.persistOAuthTokenUpdate(
        serviceConnectionId: credentialId,
        token: .new(
          accessToken: 'updated-access',
          issuedAt: DateTime.now(),
          expiresIn: 3600,
        ),
      );

      final row = await (fixture.database.select(
        fixture.database.serviceConnections,
      )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
      final encrypted = row.encryptedAuthValue;
      if (encrypted == null) fail('OAuth credential was not encrypted.');
      final secret = ServiceConnectionAuthCodec.decodeSecret(
        await fixture.encryption.readCredential(encrypted),
      );

      expect(secret, isA<ServiceConnectionSecretOAuth2>());
      expect(
        (secret as ServiceConnectionSecretOAuth2).accessToken,
        'updated-access',
      );
      expect(secret.refreshToken, 'stable-refresh');
    });

    test(
      'resolveMcpAuthentication handles empty and disabled credentials',
      () async {
        final fixture = await createFixture();
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
        );
        final credentialId = await fixture.serviceConnectionRepository
            .createMcpServiceConnection(
              workspaceId: fixture.workspaceId,
              profile: const McpServiceConnectionProfile(
                name: 'Server',
                authenticationType: .bearerToken(bearerToken: 'plain-bearer'),
              ),
            );
        if (credentialId == null) fail('Bearer credential was not created.');
        final _ =
            await (fixture.database.update(
              fixture.database.serviceConnections,
            )..where((tbl) => tbl.id.equals(credentialId))).write(
              const ServiceConnectionsCompanion(isEnabled: .new(false)),
            );

        final empty = await service.resolveMcpAuthentication('');
        final disabled = await service.resolveMcpAuthentication(credentialId);

        expect(empty, isA<McpAuthenticationTypeNone>());
        expect(disabled, isA<McpAuthenticationTypeNone>());
      },
    );

    test('resolveMcpAuthentication returns bearer token auth', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );
      final credentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: const McpServiceConnectionProfile(
              name: 'Server',
              authenticationType: .bearerToken(bearerToken: 'plain-bearer'),
            ),
          );
      if (credentialId == null) fail('Bearer credential was not created.');

      final auth = await service.resolveMcpAuthentication(credentialId);

      expect(auth, isA<McpAuthenticationTypeBearerToken>());
      expect(
        (auth as McpAuthenticationTypeBearerToken).bearerToken,
        'plain-bearer',
      );
    });

    test(
      'resolveMcpAuthentication returns OAuth auth without refreshing',
      () async {
        final fixture = await createFixture();
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
        );
        final credentialId = await fixture.serviceConnectionRepository
            .createMcpServiceConnection(
              workspaceId: fixture.workspaceId,
              profile: .new(
                name: 'Server',
                authenticationType: McpAuthenticationType.oauth(
                  token: .new(
                    accessToken: 'access-token',
                    issuedAt: DateTime.now(),
                    refreshToken: 'refresh-token',
                    expiresIn: 3600,
                  ),
                  clientId: 'client-id',
                  authorizationEndpoint: 'https://1.1.1.1/authorize',
                  tokenEndpoint: 'https://1.1.1.1/token',
                  resource: 'https://api.githubcopilot.com/mcp/',
                ),
              ),
            );
        if (credentialId == null) fail('OAuth credential was not created.');

        final auth = await service.resolveMcpAuthentication(credentialId);

        expect(auth, isA<McpAuthenticationTypeOAuth>());
        final oauth = auth as McpAuthenticationTypeOAuth;
        expect(oauth.token.accessToken, 'access-token');
        expect(oauth.clientId, 'client-id');
        expect(oauth.authorizationEndpoint, 'https://1.1.1.1/authorize');
        expect(oauth.tokenEndpoint, 'https://1.1.1.1/token');
        expect(oauth.resource, 'https://api.githubcopilot.com/mcp/');
        final testAuth = await service.resolveMcpAuthenticationForTest(
          credentialId,
        );
        expect(
          (testAuth as McpAuthenticationTypeOAuth).token.accessToken,
          'access-token',
        );
      },
    );

    test(
      'self-test refuses expired OAuth without refreshing or saving',
      () async {
        final fixture = await createFixture();
        var requests = 0;
        final dio = Dio()
          ..httpClientAdapter = _FakeHttpClientAdapter(
            onFetch: (_) async {
              requests++;

              return ResponseBody.fromString('{}', 500);
            },
          );
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
          dio: dio,
        );
        final credentialId = await _insertOAuthCredential(
          fixture,
          secret: const ServiceConnectionSecretOAuth2(
            accessToken: 'expired-access',
            refreshToken: 'refresh-secret',
          ),
          metadata: const ServiceConnectionMetadata(
            clientId: 'client-id',
            authorizationEndpoint: 'https://1.1.1.1/authorize',
            tokenEndpoint: 'https://1.1.1.1/token',
          ),
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        final before = await fixture.serviceConnectionRepository.getById(
          credentialId,
        );

        await expectLater(
          service.resolveMcpAuthenticationForTest(credentialId),
          throwsA(isA<McpOAuthException>()),
        );

        final after = await fixture.serviceConnectionRepository.getById(
          credentialId,
        );
        expect(requests, 0);
        expect(after?.authStatus, before?.authStatus);
        expect(after?.lastAuthError, before?.lastAuthError);
        expect(after?.updatedAt, before?.updatedAt);
      },
    );

    test('getValidAccessToken returns non-expired token', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );
      final credentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: .new(
              name: 'Server',
              authenticationType: McpAuthenticationType.oauth(
                token: .new(
                  accessToken: 'access-token',
                  issuedAt: DateTime.now(),
                  refreshToken: 'refresh-token',
                  expiresIn: 3600,
                ),
                clientId: 'client-id',
                authorizationEndpoint: 'https://1.1.1.1/authorize',
                tokenEndpoint: 'https://1.1.1.1/token',
              ),
            ),
          );
      if (credentialId == null) fail('OAuth credential was not created.');

      final accessToken = await service.getValidAccessToken(credentialId);

      expect(accessToken, 'access-token');
    });

    test('getValidAccessToken accepts non-expiring OAuth tokens', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );
      final credentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: .new(
              name: 'Server',
              authenticationType: McpAuthenticationType.oauth(
                token: .new(
                  accessToken: 'access-token',
                  issuedAt: DateTime.now(),
                ),
                clientId: 'client-id',
                authorizationEndpoint: 'https://1.1.1.1/authorize',
                tokenEndpoint: 'https://1.1.1.1/token',
                resource: 'https://api.githubcopilot.com/mcp/',
              ),
            ),
          );
      if (credentialId == null) fail('OAuth credential was not created.');

      expect(await service.getValidAccessToken(credentialId), 'access-token');
    });

    test('forceRefresh marks reauth when refresh config is missing', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );
      final credentialId = await _insertOAuthCredential(
        fixture,
        secret: const ServiceConnectionSecretOAuth2(accessToken: 'access'),
        metadata: const ServiceConnectionMetadata(),
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      await expectLater(
        service.forceRefresh(credentialId),
        throwsA(isA<FormatException>()),
      );

      final row = await (fixture.database.select(
        fixture.database.serviceConnections,
      )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
      expect(row.authStatus, ServiceConnectionAuthStatus.needsReauth);
      expect(row.lastAuthError, 'Missing OAuth refresh configuration.');
    });

    test(
      'forceRefresh marks reauth when provider rejects refresh token',
      () async {
        final dio = Dio()
          ..httpClientAdapter = _FakeHttpClientAdapter(
            onFetch: (_) async {
              return ResponseBody.fromString(
                jsonEncode({'error': 'invalid_grant'}),
                400,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            },
          );
        final fixture = await createFixture();
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
          dio: dio,
        );
        final credentialId = await _insertOAuthCredential(
          fixture,
          secret: const ServiceConnectionSecretOAuth2(
            accessToken: 'access',
            refreshToken: 'refresh',
          ),
          metadata: const ServiceConnectionMetadata(
            tokenEndpoint: 'https://1.1.1.1/token',
          ),
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );

        await expectLater(
          service.forceRefresh(credentialId),
          throwsA(isA<DioException>()),
        );

        final row = await (fixture.database.select(
          fixture.database.serviceConnections,
        )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
        expect(row.authStatus, ServiceConnectionAuthStatus.needsReauth);
        expect(row.lastAuthError, 'OAuth refresh token was rejected.');
      },
    );

    test(
      'forceRefresh rethrows provider errors without marking reauth',
      () async {
        final dio = Dio()
          ..httpClientAdapter = _FakeHttpClientAdapter(
            onFetch: (_) async {
              return ResponseBody.fromString(
                jsonEncode({'error': 'temporarily_unavailable'}),
                503,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            },
          );
        final fixture = await createFixture();
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
          dio: dio,
        );
        final credentialId = await _insertOAuthCredential(
          fixture,
          secret: const ServiceConnectionSecretOAuth2(
            accessToken: 'access',
            refreshToken: 'refresh',
          ),
          metadata: const ServiceConnectionMetadata(
            tokenEndpoint: 'https://1.1.1.1/token',
          ),
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );

        await expectLater(
          service.forceRefresh(credentialId),
          throwsA(isA<DioException>()),
        );

        final row = await (fixture.database.select(
          fixture.database.serviceConnections,
        )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
        expect(row.authStatus, isNull);
        expect(row.lastAuthError, isNull);
      },
    );

    test(
      'forceRefresh stores a generic error for invalid token responses',
      () async {
        final dio = Dio()
          ..httpClientAdapter = _FakeHttpClientAdapter(
            onFetch: (_) async {
              return ResponseBody.fromString(
                jsonEncode({'access_token': 123}),
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            },
          );
        final fixture = await createFixture();
        final service = OAuthCredentialService(
          fixture.serviceConnectionRepository,
          dio: dio,
        );
        final credentialId = await _insertOAuthCredential(
          fixture,
          secret: const ServiceConnectionSecretOAuth2(
            accessToken: 'access',
            refreshToken: 'refresh',
          ),
          metadata: const ServiceConnectionMetadata(
            tokenEndpoint: 'https://1.1.1.1/token',
          ),
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );

        await expectLater(
          service.forceRefresh(credentialId),
          throwsA(isA<FormatException>()),
        );

        final row = await (fixture.database.select(
          fixture.database.serviceConnections,
        )..where((tbl) => tbl.id.equals(credentialId))).getSingle();
        expect(row.authStatus, ServiceConnectionAuthStatus.needsReauth);
        expect(row.lastAuthError, 'OAuth refresh response was invalid.');
      },
    );

    test('getValidAccessToken throws when connection is missing', () async {
      final fixture = await createFixture();
      final service = OAuthCredentialService(
        fixture.serviceConnectionRepository,
      );

      await expectLater(
        service.getValidAccessToken('missing'),
        throwsA(isA<StateError>()),
      );
    });

    test('deleteMcpServiceConnection removes only MCP credentials', () async {
      final fixture = await createFixture();
      final mcpCredentialId = await fixture.serviceConnectionRepository
          .createMcpServiceConnection(
            workspaceId: fixture.workspaceId,
            profile: const McpServiceConnectionProfile(
              name: 'Server',
              authenticationType: .bearerToken(bearerToken: 'plain-bearer'),
            ),
          );
      if (mcpCredentialId == null) fail('Bearer credential was not created.');
      final modelCredential = await fixture.database
          .into(fixture.database.serviceConnections)
          .insertReturning(
            ServiceConnectionsCompanion.insert(
              name: 'Model',
              serviceId: 'openai',
              kind: .modelProvider,
              authenticationType: .apiKey,
              encryptedAuthValue: const Value('encrypted'),
              workspaceId: fixture.workspaceId,
            ),
          );

      await fixture.serviceConnectionRepository.deleteOwnedMcpCredential(
        mcpCredentialId,
      );
      await fixture.serviceConnectionRepository.deleteOwnedMcpCredential(
        modelCredential.id,
      );

      final rows = await fixture.database
          .select(fixture.database.serviceConnections)
          .get();

      expect(rows.map((row) => row.id), [modelCredential.id]);
    });
  });
}

Future<String> _insertOAuthCredential(
  _Fixture fixture, {
  required ServiceConnectionSecretOAuth2 secret,
  required ServiceConnectionMetadata metadata,
  String serviceId = 'oauth',
  DateTime? expiresAt,
}) async {
  final encrypted = await fixture.encryption.encrypt(
    ServiceConnectionAuthCodec.encodeSecret(secret),
  );
  final row = await fixture.database
      .into(fixture.database.serviceConnections)
      .insertReturning(
        ServiceConnectionsCompanion.insert(
          name: 'OAuth',
          serviceId: serviceId,
          kind: .mcpServer,
          authenticationType: .oauth2,
          encryptedAuthValue: .new(encrypted),
          metadataJson: .new(
            ServiceConnectionAuthCodec.encodeMetadata(metadata),
          ),
          expiresAt: .new(expiresAt),
          workspaceId: fixture.workspaceId,
        ),
      );

  return row.id;
}

class const _Fixture({
  required final AppDatabase database,
  required final EncryptionService encryption,
  required final String workspaceId,
}) {
  ServiceConnectionRepository get serviceConnectionRepository {
    return ServiceConnectionRepository(database, encryption);
  }
}

class _FakeSecretKeyManager() extends SecretKeyManager {
  this : super();

  @override
  Future<SecretKey> getOrCreateSecretKey() async {
    return SecretKey(List<int>.generate(32, (i) => i));
  }
}
