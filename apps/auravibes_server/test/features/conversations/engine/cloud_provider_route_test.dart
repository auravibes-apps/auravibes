import 'package:auravibes_server/src/features/conversations/engine/cloud_provider_route.dart';
import 'package:auravibes_server/src/generated/protocol.dart';
import 'package:test/test.dart';

void main() {
  test('direct routes identify the provider and custom routes disclose uncertainty', () {
    final connection = WorkspaceModelConnection(
      id: 1,
      workspaceId: 7,
      connectionId: 'connection',
      providerId: 'openai',
      name: 'name',
      hasSecret: true,
      revision: 1,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
    final route = cloudProviderRoute(connection, 'model')!;
    expect(route.recipient, 'OpenAI');
    expect(route.downstreamRecipientUnknown, isFalse);
    expect(
      cloudProviderRoute(
        connection.copyWith(name: 'renamed', revision: 2),
        'model',
      )!.revision,
      isNot(route.revision),
    );
    expect(
      cloudProviderRoute(connection.copyWith(id: 2), 'model')!.revision,
      isNot(route.revision),
    );
    expect(
      cloudProviderRoute(connection, 'other')!.revision,
      isNot(route.revision),
    );
    expect(
      cloudProviderRoute(
        connection.copyWith(url: 'https://user@api.openai.com/v1'),
        'model',
      ),
      isNull,
    );
    final custom = cloudProviderRoute(
      connection.copyWith(url: 'https://other.example/v1?secret=hidden'),
      'model',
    )!;
    expect(custom.recipient, 'other.example');
    expect(custom.recipientRoute, 'https://other.example/v1');
    expect(custom.downstreamRecipientUnknown, isTrue);
    final relay = cloudProviderRoute(
      connection.copyWith(providerId: 'openrouter'),
      'model',
    )!;
    expect(relay.downstreamRecipientUnknown, isTrue);
    expect(relay.recipient, 'openrouter.ai');
    expect(
      cloudProviderRoute(
        connection.copyWith(providerId: 'anthropic'),
        'model',
      )!.recipient,
      'Anthropic',
    );
  });
}
