import 'dart:async';
import 'dart:convert';

import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/services/chat_sharing_grant_store.dart';
import 'package:auravibes_app/features/chats/usecases/revoke_cloud_chat_sharing_usecase.dart';
import 'package:crypto/crypto.dart';

typedef ChatSharingPrompt = Future<bool> Function(
  ChatSharingDestination destination,
);

class const CloudSharingSnapshotUnknownException() implements Exception;

class ChatSharingConsent({
  required final ChatSharingPrompt prompt,
  final ChatSharingGrantStore? grantStore,
  final bool requiresConsent = true,
  final Future<void> Function()? revokeRemote,
  final RevokeCloudChatSharingUsecase? remoteRevocation,
}) {
  final _approved = <String>{};
  final _inFlight = <String, Future<bool>>{};
  final _pendingAccountCleanups = <String>{};
  var _revision = 0;
  var _withdrawalRevision = 0;
  var _localRevocationPending = false;
  var _cloudRevocationPending = false;
  var _explicitlyRevoked = false;
  Future<void> _revocations = Future.value();

  Future<void> authorizeModel(
    WorkspaceModelSelectionWithConnectionEntity config,
    String url, {
    required bool interactive,
  }) async {
    final destination = ChatSharingDestination.forModel(config, url);
    if (destination == null ||
        !await authorize(destination, interactive: interactive)) {
      throw const ChatSharingDeniedException();
    }
  }

  Future<void> forgetDeletedCloudAccount(CloudSharingAccount account) {
    _revision++;
    _approved.clear();
    _inFlight.clear();
    final fingerprint = cloudSharingAccountFingerprint(account);
    final _ = _pendingAccountCleanups.add(fingerprint);
    final previous = _revocations;
    final completed = Completer<void>();
    _revocations = completed.future;
    return () async {
      try {
        await previous;
        await grantStore?.removeDeletedCloudAccount(fingerprint);
        final _ = _pendingAccountCleanups.remove(fingerprint);
      } finally {
        completed.complete();
      }
    }();
  }

  Future<void> revokeAll({bool accountsRestored = false}) {
    _revision++;
    _withdrawalRevision++;
    _approved.clear();
    _inFlight.clear();
    _explicitlyRevoked = true;
    final store = grantStore;
    if (store == null && revokeRemote == null && remoteRevocation == null) {
      _localRevocationPending = false;
      _cloudRevocationPending = false;
      return Future.value();
    }
    _localRevocationPending = store != null;
    _cloudRevocationPending = revokeRemote != null || remoteRevocation != null;
    final revision = _withdrawalRevision;
    final previous = _revocations;
    final completed = Completer<void>();
    _revocations = completed.future;
    return () async {
      try {
        await previous;
        await _clearGrants(store, revokeRemote, revision, accountsRestored);
      } finally {
        completed.complete();
      }
    }();
  }

  Future<void> _clearGrants(
    ChatSharingGrantStore? store,
    Future<void> Function()? revokeRemote,
    int revision,
    bool accountsRestored,
  ) async {
    Object? failure;
    StackTrace? failureStack;
    var snapshot = <String>{};
    var unknown = false;
    List<CloudSharingAccount>? accounts;
    final remote = remoteRevocation;
    if (remote != null) {
      try {
        final previous = await store?.beginCloudWithdrawal();
        snapshot = previous?.accounts ?? {};
        unknown = (previous?.unknown ?? false) && !accountsRestored;
        accounts = await remote.loadAccounts();
        snapshot.addAll(accounts.map(cloudSharingAccountFingerprint));
      } on Object catch (error, stackTrace) {
        failure = error;
        failureStack = stackTrace;
        unknown = true;
      }
    }
    try {
      if (store != null) {
        await store.clear(
          cloudPending: revokeRemote != null || remote != null,
          cloudAccounts: snapshot,
          cloudSnapshotUnknown: unknown,
        );
      }
      if (revision == _withdrawalRevision) _localRevocationPending = false;
    } on Object catch (error, stackTrace) {
      failure = error;
      failureStack = stackTrace;
    }
    try {
      if (revokeRemote != null) await revokeRemote();
      if (remote != null && accounts != null) {
        await remote.revokeAccounts(accounts);
        final present = accounts.map(cloudSharingAccountFingerprint).toSet();
        if (unknown) throw const CloudSharingSnapshotUnknownException();
        if (!present.containsAll(snapshot)) {
          throw StateError('Cloud accounts require reauthentication');
        }
      }
      if (failure == null &&
          store != null &&
          (revokeRemote != null || remote != null) &&
          revision == _withdrawalRevision) {
        await store.completeCloudWithdrawal();
      }
      if (revision == _withdrawalRevision) _cloudRevocationPending = false;
    } on Object catch (error, stackTrace) {
      failure ??= error;
      failureStack ??= stackTrace;
    }
    if (failure != null && failureStack != null) {
      Error.throwWithStackTrace(failure, failureStack);
    }
  }

  Future<bool> authorize(
    ChatSharingDestination destination, {
    required bool interactive,
  }) async {
    final store = grantStore;
    final persistentKey = destination.persistentKey();
    final key = store != null && persistentKey != null
        ? persistentKey
        : destination.approvalKey();
    final revision = _revision;
    if (_localRevocationPending ||
        (_cloudRevocationPending &&
            destination is CloudChatSharingDestination) ||
        (_pendingAccountCleanups.isNotEmpty &&
            destination is CloudChatSharingDestination)) {
      return false;
    }
    if (store != null && destination is CloudChatSharingDestination) {
      final pending = await store.isCloudWithdrawalPending();
      if (revision != _revision || pending) return false;
    }
    if (!requiresConsent && !_explicitlyRevoked) {
      if (store == null) return true;
      final optedOut = await store.isOptedOut();
      if (revision != _revision) return false;
      if (!optedOut) return true;
    }
    if (store != null && persistentKey != null) {
      if (await store.contains(persistentKey)) {
        if (revision != _revision) return false;
        if (destination case CloudChatSharingDestination(
          :final accountFingerprint?,
        )) {
          await store.add(persistentKey, cloudAccount: accountFingerprint);
        }
        return revision == _revision;
      }
      if (revision != _revision) return false;
    } else if (_approved.contains(key)) {
      return true;
    }
    if (!interactive) return false;

    return await (_inFlight[key] ?? _startPrompt(key, destination));
  }

  Future<bool> _startPrompt(String key, ChatSharingDestination destination) {
    final revision = _revision;
    final future = _promptAndRemember(key, destination).whenComplete(() {
      if (revision == _revision) {
        final _ = _inFlight.remove(key);
      }
    });
    _inFlight[key] = future;

    return future;
  }

  Future<bool> _promptAndRemember(
    String key,
    ChatSharingDestination destination,
  ) async {
    final revision = _revision;
    final allowed = await Future<bool>.sync(() => prompt(destination));
    if (allowed && revision == _revision) {
      final store = grantStore;
      final persistentKey = destination.persistentKey();
      if (store != null && persistentKey != null) {
        await store.add(
          persistentKey,
          cloudAccount: destination is CloudChatSharingDestination
              ? destination.accountFingerprint
              : null,
        );
        if (revision != _revision) return false;
      } else {
        final _ = _approved.add(key);
      }

      return true;
    }

    return false;
  }
}

sealed class const ChatSharingDestination({
  required final String workspaceId,
  required final String providerName,
  required final Uri endpoint,
  required final String routeFingerprint,
}) {
  String approvalKey();

  String? persistentKey() => null;

  String origin() => endpoint.origin;

  String normalizedEndpoint() => endpoint.toString();

  static ChatSharingDestination? forModel(
    WorkspaceModelSelectionWithConnectionEntity config,
    String url,
  ) {
    final endpoint = _normalizeEndpoint(url);
    if (endpoint == null) return null;

    return LocalChatSharingDestination(
      workspaceId: config.modelConnection.workspaceId,
      providerName: config.modelsProvider.name,
      endpoint: endpoint,
      routeFingerprint: _routeFingerprint(url, endpoint),
      providerId: config.modelsProvider.id,
      connectionId: config.modelConnection.id,
      modelId: config.workspaceModelSelection.modelId,
      persistentRecipient: _trustedRecipient(config, url, endpoint),
    );
  }

  static ChatSharingDestination? forCloud({
    required String workspaceId,
    required String url,
  }) {
    final endpoint = _normalizeEndpoint(url);
    if (endpoint == null) return null;

    return CloudChatSharingDestination(
      workspaceId: workspaceId,
      providerName: endpoint.host,
      endpoint: endpoint,
      routeFingerprint: _routeFingerprint(url, endpoint),
    );
  }

  static ChatSharingDestination? forCloudDisclosure({
    required String workspaceId,
    required String accountId,
    required String url,
    required String recipient,
    required String routeRevision,
    required String scopeRevision,
    required List<String> dataCategories,
    required int consentVersion,
    String? recipientRoute,
    bool downstreamRecipientUnknown = false,
  }) {
    final endpoint = _normalizeEndpoint(url);
    final route = Uri.tryParse(recipientRoute ?? '');
    const supportedCategories = {'conversation', 'attachments', 'tool_results'};
    final categories = dataCategories.toSet();
    if (endpoint == null ||
        workspaceId.isEmpty ||
        accountId.isEmpty ||
        (downstreamRecipientUnknown
            ? route == null ||
                  !route.isScheme('https') ||
                  route.host != recipient ||
                  route.userInfo.isNotEmpty ||
                  route.hasQuery ||
                  route.hasFragment
            : !{'OpenAI', 'Anthropic'}.contains(recipient)) ||
        routeRevision.isEmpty ||
        scopeRevision.isEmpty ||
        consentVersion < 0 ||
        categories.length != supportedCategories.length ||
        dataCategories.length != supportedCategories.length ||
        !categories.containsAll(supportedCategories)) {
      return null;
    }
    final sortedCategories = categories.toList()..sort();
    final identity = jsonEncode([
      _routeFingerprint(url, endpoint),
      workspaceId,
      accountId,
      recipient,
      recipientRoute,
      downstreamRecipientUnknown,
      routeRevision,
      scopeRevision,
      sortedCategories,
      consentVersion,
    ]);
    return CloudChatSharingDestination(
      workspaceId: workspaceId,
      providerName: endpoint.host,
      endpoint: endpoint,
      routeFingerprint: sha256.convert(utf8.encode(identity)).toString(),
      recipient: recipient,
      recipientRoute: recipientRoute,
      downstreamRecipientUnknown: downstreamRecipientUnknown,
      accountFingerprint: cloudSharingAccountFingerprint((
        serverUrl: endpoint.origin,
        accountId: accountId,
      )),
    );
  }
}

final class const LocalChatSharingDestination({
  required super.workspaceId,
  required super.providerName,
  required super.endpoint,
  required super.routeFingerprint,
  required final String providerId,
  required final String connectionId,
  required final String modelId,
  required final String? persistentRecipient,
}) extends ChatSharingDestination {
  @override
  String approvalKey() => _approvalKey([
    'local',
    workspaceId,
    providerId,
    connectionId,
    modelId,
    routeFingerprint,
  ]);

  @override
  String? persistentKey() {
    final recipient = persistentRecipient;
    if (recipient == null) return null;
    return sha256
        .convert(utf8.encode(jsonEncode(['v1', workspaceId, recipient])))
        .toString();
  }
}

final class const CloudChatSharingDestination({
  required super.workspaceId,
  required super.providerName,
  required super.endpoint,
  required super.routeFingerprint,
  final String? recipient,
  final String? recipientRoute,
  final bool downstreamRecipientUnknown = false,
  final String? accountFingerprint,
}) extends ChatSharingDestination {
  @override
  String approvalKey() =>
      _approvalKey(['cloud', workspaceId, routeFingerprint]);

  @override
  String? persistentKey() {
    if (recipient == null) return null;
    return sha256.convert(utf8.encode('cloud-v1:$routeFingerprint')).toString();
  }
}

String _approvalKey(List<String> parts) => jsonEncode(parts);

String _routeFingerprint(String raw, Uri endpoint) {
  final query = Uri.parse(raw.trim()).query;
  return sha256
      .convert(utf8.encode(jsonEncode([endpoint.toString(), query])))
      .toString();
}

String? _trustedRecipient(
  WorkspaceModelSelectionWithConnectionEntity config,
  String raw,
  Uri endpoint,
) {
  final uri = Uri.parse(raw.trim());
  if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
  return switch ((config.modelsProvider.type, endpoint.toString())) {
    (.openai, 'https://api.openai.com/v1') => 'openai',
    (.anthropic, 'https://api.anthropic.com') => 'anthropic',
    (.anthropic, 'https://api.anthropic.com/v1') => 'anthropic-v1',
    _ => null,
  };
}

Uri? _normalizeEndpoint(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !_isHttpUri(uri)) return null;

  return Uri(
    scheme: uri.scheme.toLowerCase(),
    host: uri.host.toLowerCase(),
    port: _nonDefaultPort(uri),
    path: _trimTrailingSlashes(uri.path),
  );
}

bool _isHttpUri(Uri uri) =>
    (uri.isScheme('https') || uri.isScheme('http')) && uri.host.isNotEmpty;

int? _nonDefaultPort(Uri uri) {
  if (!uri.hasPort) return null;
  final defaultPort = uri.isScheme('https') ? 443 : 80;

  return uri.port == defaultPort ? null : uri.port;
}

String _trimTrailingSlashes(String path) =>
    path.replaceFirst(RegExp(r'/+$'), '');
