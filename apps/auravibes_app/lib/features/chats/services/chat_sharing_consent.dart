import 'dart:convert';

import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';

typedef ChatSharingPrompt = Future<bool> Function(
  ChatSharingDestination destination,
);

class ChatSharingConsent({required final ChatSharingPrompt prompt}) {
  final _approved = <String>{};
  final _inFlight = <String, Future<bool>>{};
  var _revision = 0;

  void revokeAll() {
    _revision++;
    _approved.clear();
    _inFlight.clear();
  }

  Future<bool> authorize(
    ChatSharingDestination destination, {
    required bool interactive,
  }) {
    final key = destination.approvalKey();
    if (_approved.contains(key)) return Future.syncValue(true);
    if (!interactive) return Future.syncValue(false);

    return _inFlight[key] ?? _startPrompt(key, destination);
  }

  Future<bool> _startPrompt(String key, ChatSharingDestination destination) {
    late final Future<bool> future;
    future = _promptAndRemember(key, destination).whenComplete(() {
      if (identical(_inFlight[key], future)) {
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
      final _ = _approved.add(key);

      return true;
    }

    return false;
  }
}

final class const ChatSharingDeniedException() implements Exception {
  String get localizationKey => LocaleKeys.chat_sharing_denied;

  @override
  String toString() => localizationKey;
}

sealed class const ChatSharingDestination({
  required final String workspaceId,
  required final String providerName,
  required final Uri endpoint,
}) {
  String approvalKey();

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
      providerId: config.modelsProvider.id,
      connectionId: config.modelConnection.id,
      modelId: config.workspaceModelSelection.modelId,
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
    );
  }
}

final class const LocalChatSharingDestination({
  required super.workspaceId,
  required super.providerName,
  required super.endpoint,
  required final String providerId,
  required final String connectionId,
  required final String modelId,
}) extends ChatSharingDestination {
  @override
  String approvalKey() => _approvalKey([
    'local',
    workspaceId,
    providerId,
    connectionId,
    modelId,
    normalizedEndpoint(),
  ]);
}

final class const CloudChatSharingDestination({
  required super.workspaceId,
  required super.providerName,
  required super.endpoint,
}) extends ChatSharingDestination {
  @override
  String approvalKey() =>
      _approvalKey(['cloud', workspaceId, normalizedEndpoint()]);
}

String _approvalKey(List<String> parts) => jsonEncode(parts);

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
