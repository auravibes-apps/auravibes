import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/services/model_provider_auth_mode.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:flutter/foundation.dart';

abstract final class ProviderEligibility {
  static bool get restricted =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static List<ConnectorDefinition> get connectors => restricted
      ? connectorDefinitions
            .where((item) => allowsConnector(item.identifier))
            .toList()
      : connectorDefinitions;

  static bool allowsKey(String id, String? url) =>
      !restricted || (id == 'openrouter' && _blank(url));

  static bool allowsSelection(
    WorkspaceModelSelectionWithConnectionEntity item,
  ) {
    if (!restricted) return true;
    final connection = item.modelConnection;
    if (!_blank(connection.url)) return false;
    if (ModelProviderOAuthProfiles.isCodexProvider(connection.modelId)) {
      return true;
    }

    return allowsKey(connection.modelId, connection.url) &&
        item.modelsProvider.type == .openrouter;
  }

  static bool allowsConnector(String id) =>
      !restricted || id == 'codex' || id == 'searxng';

  static void requireKey(String id, String? url) {
    if (!allowsKey(id, url)) {
      throw const FormatException('Unsupported model provider or endpoint.');
    }
  }

  static void requireConnection(
    String id,
    String? url, {
    required ModelProviderAuthMode authMode,
  }) {
    if (authMode == ModelProviderAuthMode.oauth2) {
      if (restricted &&
          (!ModelProviderOAuthProfiles.isCodexProvider(id) || !_blank(url))) {
        throw const FormatException('Unsupported OAuth provider or endpoint.');
      }

      return;
    }
    requireKey(id, url);
  }

  static bool allowsMcp(String url, {required bool oauth}) =>
      !restricted || (url == 'https://mcp.notion.com/mcp' && oauth);

  static void requireMcp(String url, {required bool oauth}) {
    if (!allowsMcp(url, oauth: oauth)) {
      throw const FormatException(
        'Unsupported MCP endpoint or authentication.',
      );
    }
  }

  static bool _blank(String? url) => url == null || url.isEmpty;
}
