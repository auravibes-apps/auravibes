import 'dart:convert';

import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:crypto/crypto.dart';

import '../../../generated/protocol.dart';

const cloudProviderScopeRevision = 'cloud-chat-context-v1';

/// Identifies the configured service; relayed downstream recipients are unknown.
({
  String recipient,
  String revision,
  String recipientRoute,
  bool downstreamRecipientUnknown,
})?
cloudProviderRoute(
  WorkspaceModelConnection connection,
  String modelId,
) {
  final (knownRecipient, directUrl) = switch (connection.providerId) {
    'openai' || 'openai-codex' => ('OpenAI', 'https://api.openai.com/v1'),
    'anthropic' => ('Anthropic', 'https://api.anthropic.com/v1'),
    _ => ('', ''),
  };
  if (connection.id == null || modelId.isEmpty) {
    return null;
  }
  String defaultUrl;
  try {
    defaultUrl = providerProfile(connection.providerId).defaultUrl;
  } on FormatException {
    return null;
  }
  final endpoint = Uri.tryParse(connection.url ?? defaultUrl);
  if (endpoint == null ||
      endpoint.scheme != 'https' ||
      endpoint.host.isEmpty ||
      endpoint.userInfo.isNotEmpty ||
      endpoint.hasFragment) {
    return null;
  }
  final direct = knownRecipient.isNotEmpty && endpoint.toString() == directUrl;
  final recipient = direct ? knownRecipient : endpoint.host;
  final recipientRoute = Uri(
    scheme: endpoint.scheme,
    host: endpoint.host,
    port: endpoint.hasPort ? endpoint.port : null,
    path: endpoint.path,
  ).toString();
  final revision = sha256
      .convert(
        utf8.encode(
          jsonEncode([
            'provider-route-v1',
            connection.workspaceId,
            connection.id,
            connection.connectionId,
            connection.createdAt.toUtc().toIso8601String(),
            // shortcut: renames also invalidate grants; upgrade to a routing-only revision.
            connection.revision,
            connection.providerId,
            modelId,
            endpoint.toString(),
          ]),
        ),
      )
      .toString();
  return (
    recipient: recipient,
    revision: revision,
    recipientRoute: recipientRoute,
    downstreamRecipientUnknown: !direct,
  );
}
