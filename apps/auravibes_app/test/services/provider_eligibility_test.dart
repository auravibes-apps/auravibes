import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/services/model_provider_auth_mode.dart';
import 'package:auravibes_app/services/provider_eligibility.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('iOS provider eligibility', () {
    setUp(() => debugDefaultTargetPlatformOverride = .iOS);

    test('allows only OpenRouter API keys without custom hosts', () {
      expect(ProviderEligibility.allowsKey('openrouter', null), isTrue);
      expect(ProviderEligibility.allowsKey('openrouter', ''), isTrue);
      expect(
        ProviderEligibility.allowsKey('openrouter', 'https://proxy.example/v1'),
        isFalse,
      );
      expect(ProviderEligibility.allowsKey('openai', null), isFalse);
      expect(ProviderEligibility.allowsKey('anthropic', null), isFalse);
    });

    test('keeps ChatGPT plan OAuth without custom hosts', () {
      expect(
        () => ProviderEligibility.requireConnection(
          'openai-codex',
          null,
          authMode: .oauth2,
        ),
        returnsNormally,
      );
      expect(
        () => ProviderEligibility.requireConnection(
          'openai-codex',
          'https://proxy.example',
          authMode: .oauth2,
        ),
        throwsFormatException,
      );
      expect(
        () => ProviderEligibility.requireConnection(
          'anthropic',
          null,
          authMode: .oauth2,
        ),
        throwsFormatException,
      );
    });

    test('filters saved selections to Codex OAuth and default OpenRouter', () {
      expect(
        ProviderEligibility.allowsSelection(
          _selection(
            connectionModelId: 'openai-codex',
            providerType: null,
            authMode: .oauth2,
          ),
        ),
        isTrue,
      );
      expect(
        ProviderEligibility.allowsSelection(
          _selection(connectionModelId: 'openai', providerType: .openai),
        ),
        isFalse,
      );
      expect(
        ProviderEligibility.allowsSelection(
          _selection(connectionModelId: 'anthropic', providerType: .anthropic),
        ),
        isFalse,
      );
      expect(
        ProviderEligibility.allowsSelection(
          _selection(
            connectionModelId: 'openrouter',
            providerType: .openrouter,
          ),
        ),
        isTrue,
      );
      expect(
        ProviderEligibility.allowsSelection(
          _selection(
            connectionModelId: 'openrouter',
            providerType: .openrouter,
            url: 'https://proxy.example/v1',
          ),
        ),
        isFalse,
      );
    });

    test('exposes only Codex and SearXNG connectors', () {
      final ids = ProviderEligibility.connectors
          .map((connector) => connector.identifier)
          .toSet();
      expect(ids, {'codex', 'searxng'});
      expect(ProviderEligibility.allowsConnector('openai'), isFalse);
      expect(ProviderEligibility.allowsConnector('anthropic'), isFalse);
      expect(ProviderEligibility.allowsConnector('codex'), isTrue);
      expect(ProviderEligibility.allowsConnector('searxng'), isTrue);
    });

    test('allows only Notion OAuth MCP connections', () {
      expect(
        () => ProviderEligibility.requireMcp(
          'https://mcp.notion.com/mcp',
          oauth: true,
        ),
        returnsNormally,
      );
      expect(
        () => ProviderEligibility.requireMcp(
          'https://mcp.notion.com/mcp',
          oauth: false,
        ),
        throwsFormatException,
      );
      expect(
        () => ProviderEligibility.requireMcp(
          'https://example.com/mcp',
          oauth: true,
        ),
        throwsFormatException,
      );
    });
  });

  test('other platforms keep existing provider paths', () {
    debugDefaultTargetPlatformOverride = .android;

    expect(
      ProviderEligibility.allowsKey('openai', 'https://proxy.example'),
      isTrue,
    );
    expect(ProviderEligibility.allowsConnector('anthropic'), isTrue);
    expect(
      () => ProviderEligibility.requireMcp(
        'https://example.com/mcp',
        oauth: false,
      ),
      returnsNormally,
    );
    expect(
      ProviderEligibility.allowsSelection(
        _selection(
          connectionModelId: 'anthropic',
          providerType: .anthropic,
          url: 'https://proxy.example',
        ),
      ),
      isTrue,
    );
  });
}

WorkspaceModelSelectionWithConnectionEntity _selection({
  required String connectionModelId,
  required ModelProvidersType? providerType,
  ModelProviderAuthMode authMode = .apiKey,
  String? url,
}) {
  final now = DateTime(2026);

  return WorkspaceModelSelectionWithConnectionEntity(
    workspaceModelSelection: .new(
      id: 'selection',
      modelId: 'model',
      createdAt: now,
      updatedAt: now,
      modelConnectionId: 'connection',
    ),
    modelConnection: .new(
      id: 'connection',
      name: 'Connection',
      modelId: connectionModelId,
      createdAt: now,
      updatedAt: now,
      workspaceId: 'workspace',
      hasKey: authMode == .apiKey,
      authMode: authMode,
      url: url,
    ),
    modelsProvider: .new(
      id: connectionModelId,
      name: connectionModelId,
      type: providerType,
    ),
  );
}
