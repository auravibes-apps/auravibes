import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_turn_sharing_usecase.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Gateway extends Mock implements CloudChatGateway;

void main() {
  test('direct mode authorizes without fetching a disclosure', () async {
    final gateway = _Gateway();
    final sharing = CloudTurnSharingUsecase(
      gateway: gateway,
      consent: ChatSharingConsent(
        prompt: (_) async => false,
        requiresConsent: false,
      ),
      workspaceId: '7',
      serverUrl: 'https://cloud.example.com',
      requiresDisclosure: false,
    );
    expect(await sharing.authorize('chat', interactive: true), isTrue);
    verifyNever(() => gateway.getConversationSnapshot(any()));
  });

  test('changed route after grant approval cannot proceed', () async {
    final gateway = _Gateway();
    final snapshot = ConversationSnapshot(
      conversation: .new(
        id: 'chat',
        workspaceId: 7,
        modelId: 'model',
        executionState: 'idle',
        projectionRevision: 1,
        sequence: 1,
        updatedAt: DateTime.utc(2026),
      ),
      messages: const [],
      pendingMessages: const [],
      toolCalls: const [],
      sequence: 1,
    );
    CloudProviderDisclosure disclosure(String route) => CloudProviderDisclosure(
      recipient: 'OpenAI',
      recipientRoute: 'https://api.openai.com/v1',
      downstreamRecipientUnknown: false,
      routeRevision: route,
      scopeRevision: 'scope',
      dataCategories: const ['conversation', 'attachments', 'tool_results'],
      consentVersion: 1,
    );
    final original = disclosure('old');
    var changed = false;
    when(() => gateway.getConversationSnapshot('chat'))
        .thenAnswer((_) async => snapshot);
    when(() => gateway.discloseProvider('model')).thenAnswer(
      (_) async => (
        accountId: 'user',
        disclosure: changed ? disclosure('new') : original,
      ),
    );
    when(() => gateway.approveProvider('model', original, 'user'))
        .thenAnswer((_) async {
          changed = true;
          return CloudProviderGrant(
            id: 9,
            workspaceId: 7,
            userId: 'user',
            routeRevision: 'old',
            scopeRevision: 'scope',
            recipient: 'OpenAI',
            createdAt: DateTime.utc(2026),
          );
        });
    final sharing = CloudTurnSharingUsecase(
      gateway: gateway,
      consent: ChatSharingConsent(prompt: (_) async => true),
      workspaceId: '7',
      serverUrl: 'https://cloud.example.com',
      requiresDisclosure: true,
    );
    expect(await sharing.authorize('chat', interactive: true), isTrue);
    await expectLater(
      sharing.providerGrant('chat'),
      throwsA(isA<ChatSharingDeniedException>()),
    );
    verify(() => gateway.approveProvider('model', original, 'user')).called(1);
  });
}
