import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/usecases/cloud_turn_usecase.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Gateway extends Mock implements CloudChatGateway;

class _Snapshot extends Mock implements TurnSnapshot;

class _SharedSnapshot extends Mock implements ConversationSnapshot;

class _Turn extends Mock implements ConversationTurnView;

class _ToolCall extends Mock implements ConversationToolCallView;

Future<bool> _allowSharing(String _, {required bool interactive}) async => true;

typedef _SubmitToolDecisionRequest = ({
  String requestId,
  String conversationId,
  String turnId,
  String toolCallId,
  String argumentsDigest,
  int expectedTurnRevision,
  String decision,
  bool stopAll,
  String? editedArgumentsJson,
});

void main() {
  setUpAll(() {
    registerFallbackValue((
      requestId: '',
      conversationId: '',
      turnId: '',
      toolCallId: '',
      argumentsDigest: '',
      expectedTurnRevision: 0,
      decision: '',
      stopAll: false,
      editedArgumentsJson: null,
    ));
  });

  test(
    'withdrawn sharing blocks continuation and decisions but permits stop',
    () async {
      final gateway = _Gateway();
      final result = MockConversationMutationResult();
      when(() => gateway.submitToolDecision(any()))
          .thenAnswer((_) async => result);
      final usecase = CloudTurnUsecase(
        gateway,
        isSharingAuthorized: (_, {required interactive}) async => false,
      );
      await expectLater(
        usecase.continueSharedConversation(
          conversationId: 'conversation-1',
          projectionRevision: 1,
        ),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      await expectLater(
        usecase.decide((
          conversationId: 'conversation-1',
          turnId: 'turn-1',
          toolCallId: 'call-1',
          argumentsDigest: 'digest',
          revision: 1,
          approved: false,
          stopAll: false,
          editedArgumentsJson: null,
        )),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      await usecase.decide((
        conversationId: 'conversation-1',
        turnId: 'turn-1',
        toolCallId: 'call-1',
        argumentsDigest: 'digest',
        revision: 1,
        approved: false,
        stopAll: true,
        editedArgumentsJson: null,
      ));
      verify(() => gateway.submitToolDecision(any())).called(1);
      verifyNever(
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: any(named: 'conversationId'),
          expectedProjectionRevision: any(named: 'expectedProjectionRevision'),
          languageCode: any(named: 'languageCode'),
        ),
      );
    },
  );

  test('get delegates to cloud gateway', () async {
    final gateway = _Gateway();
    final snapshot = _Snapshot();
    when(() => gateway.getTurn(turnId: 'turn-1'))
        .thenAnswer((_) async => snapshot);

    final result = await CloudTurnUsecase(
      gateway,
      isSharingAuthorized: _allowSharing,
    ).get('turn-1');

    expect(result, same(snapshot));
    verify(() => gateway.getTurn(turnId: 'turn-1')).called(1);
  });

  test('binds the verified grant to continuation and tool decisions', () async {
    final gateway = _Gateway();
    final snapshot = _SharedSnapshot();
    final decision = MockConversationMutationResult();
    when(
      () => gateway.continueConversation(
        requestId: any(named: 'requestId'),
        conversationId: 'conversation-1',
        expectedProjectionRevision: 4,
        languageCode: 'en',
        providerGrantId: 7,
      ),
    ).thenAnswer((_) async => snapshot);
    when(() => gateway.submitToolDecision(any(), providerGrantId: 7))
        .thenAnswer((_) async => decision);
    final usecase = CloudTurnUsecase(
      gateway,
      isSharingAuthorized: _allowSharing,
      providerGrant: (_) async => 7,
    );
    expect(
      await usecase.continueSharedConversation(
        conversationId: 'conversation-1',
        projectionRevision: 4,
      ),
      same(snapshot),
    );
    expect(
      await usecase.decide((
        conversationId: 'conversation-1',
        turnId: 'turn',
        toolCallId: 'tool',
        argumentsDigest: 'digest',
        revision: 1,
        approved: true,
        stopAll: false,
        editedArgumentsJson: null,
      )),
      same(decision),
    );
    verify(() => gateway.submitToolDecision(any(), providerGrantId: 7))
        .called(1);
  });

  test('automatic compaction checks consent without prompting', () async {
    final interactions = <bool>[];
    final usecase = CloudTurnUsecase(
      _Gateway(),
      isSharingAuthorized: (_, {required interactive}) async {
        interactions.add(interactive);
        return false;
      },
      providerGrant: (_) async => fail('no grant without consent'),
    );
    await expectLater(
      usecase.providerGrantFor('conversation-1'),
      throwsA(isA<ChatSharingDeniedException>()),
    );
    expect(interactions, [false]);
  });

  test('continues with the latest cloud conversation revision', () async {
    final gateway = _Gateway();
    final result = MockConversationMutationResult();
    final now = DateTime(2026);
    when(() => gateway.getConversation('conversation-1')).thenAnswer(
      (_) async => ConversationSummary(
        id: 'conversation-1',
        title: 'Conversation',
        isPinned: false,
        revision: 3,
        createdAt: now,
        updatedAt: now,
      ),
    );
    when(
      () => gateway.continueTurn(
        requestId: any(named: 'requestId'),
        conversationId: 'conversation-1',
        expectedConversationRevision: 3,
        languageCode: 'es',
      ),
    ).thenAnswer((_) async => result);

    final actual = await CloudTurnUsecase(
      gateway,
      isSharingAuthorized: _allowSharing,
    ).continueConversation('conversation-1', languageCode: 'es');

    expect(actual, same(result));
    verify(
      () => gateway.continueTurn(
        requestId: any(named: 'requestId'),
        conversationId: 'conversation-1',
        expectedConversationRevision: 3,
        languageCode: 'es',
      ),
    ).called(1);
  });

  test(
    'continues shared conversations in English unless a locale is given',
    () async {
      final gateway = _Gateway();
      final snapshot = _SharedSnapshot();
      when(
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: 'conversation-1',
          expectedProjectionRevision: 4,
          languageCode: any(named: 'languageCode'),
        ),
      ).thenAnswer((_) async => snapshot);

      final usecase = CloudTurnUsecase(
        gateway,
        isSharingAuthorized: _allowSharing,
      );
      final fallback = await usecase.continueSharedConversation(
        conversationId: 'conversation-1',
        projectionRevision: 4,
      );
      final spanish = await usecase.continueSharedConversation(
        conversationId: 'conversation-1',
        projectionRevision: 4,
        languageCode: 'es',
      );

      expect(fallback, same(snapshot));
      expect(spanish, same(snapshot));
      verify(
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: 'conversation-1',
          expectedProjectionRevision: 4,
          languageCode: 'en',
        ),
      ).called(1);
      verify(
        () => gateway.continueConversation(
          requestId: any(named: 'requestId'),
          conversationId: 'conversation-1',
          expectedProjectionRevision: 4,
          languageCode: 'es',
        ),
      ).called(1);
    },
  );

  test('decide forwards client-observed arguments digest', () async {
    final gateway = _Gateway();
    final result = MockConversationMutationResult();
    when(() => gateway.submitToolDecision(any()))
        .thenAnswer((_) async => result);

    final actual =
        await CloudTurnUsecase(
          gateway,
          isSharingAuthorized: _allowSharing,
        ).decide((
          conversationId: 'conversation-1',
          turnId: 'turn-1',
          toolCallId: 'call-1',
          argumentsDigest: 'observed-digest',
          revision: 2,
          approved: true,
          stopAll: false,
          editedArgumentsJson: '{"value":2}',
        ));

    expect(actual, same(result));
    verify(() => gateway.submitToolDecision(any())).called(1);
  });

  test(
    'retries a second pending decision from the same approval snapshot',
    () async {
      final gateway = _Gateway();
      final first = MockConversationMutationResult();
      final second = MockConversationMutationResult();
      final snapshot = _Snapshot();
      final turn = _Turn();
      final pendingCall = _ToolCall();
      when(() => snapshot.turn).thenReturn(turn);
      when(() => turn.revision).thenReturn(3);
      when(() => snapshot.toolCalls).thenReturn([pendingCall]);
      when(() => pendingCall.id).thenReturn('call-2');
      when(() => pendingCall.status).thenReturn('pending');
      when(() => pendingCall.argumentsDigest).thenReturn('digest-2');
      when(() => gateway.submitToolDecision(any())).thenAnswer((invocation) {
        final request =
            invocation.positionalArguments.single as _SubmitToolDecisionRequest;
        if (request.toolCallId == 'call-1') return Future.syncValue(first);
        if (request.expectedTurnRevision == 2) {
          throw const CloudAppException(
            localizationKey: 'unused',
            context: .conversation,
            code: 'staleRevision',
          );
        }

        return Future.syncValue(second);
      });
      when(() => gateway.getTurn(turnId: 'turn-1'))
          .thenAnswer((_) async => snapshot);

      final usecase = CloudTurnUsecase(
        gateway,
        isSharingAuthorized: _allowSharing,
      );
      expect(
        await usecase.decide((
          conversationId: 'conversation-1',
          turnId: 'turn-1',
          toolCallId: 'call-1',
          argumentsDigest: 'digest-1',
          revision: 2,
          approved: true,
          stopAll: false,
          editedArgumentsJson: null,
        )),
        same(first),
      );
      expect(
        await usecase.decide((
          conversationId: 'conversation-1',
          turnId: 'turn-1',
          toolCallId: 'call-2',
          argumentsDigest: 'digest-2',
          revision: 2,
          approved: true,
          stopAll: false,
          editedArgumentsJson: null,
        )),
        same(second),
      );

      verify(() => gateway.getTurn(turnId: 'turn-1')).called(1);
      verify(() => gateway.submitToolDecision(any())).called(3);
    },
  );

  test('reuses a decision request ID when stale revision retries', () async {
    final gateway = _Gateway();
    final snapshot = _Snapshot();
    final turn = _Turn();
    final pendingCall = _ToolCall();
    final result = MockConversationMutationResult();
    final requestIds = <String>[];
    var attempts = 0;
    when(() => snapshot.turn).thenReturn(turn);
    when(() => turn.revision).thenReturn(3);
    when(() => snapshot.toolCalls).thenReturn([pendingCall]);
    when(() => pendingCall.id).thenReturn('call-1');
    when(() => pendingCall.status).thenReturn('pending');
    when(() => pendingCall.argumentsDigest).thenReturn('digest-1');
    when(() => gateway.getTurn(turnId: 'turn-1'))
        .thenAnswer((_) async => snapshot);
    when(() => gateway.submitToolDecision(any())).thenAnswer((
      invocation,
    ) async {
      final request =
          invocation.positionalArguments.single as _SubmitToolDecisionRequest;
      requestIds.add(request.requestId);
      if (attempts++ == 0) {
        throw const CloudAppException(
          localizationKey: 'unused',
          context: .conversation,
          code: 'staleRevision',
        );
      }

      return result;
    });

    expect(
      await CloudTurnUsecase(
        gateway,
        isSharingAuthorized: _allowSharing,
      ).decide((
        conversationId: 'conversation-1',
        turnId: 'turn-1',
        toolCallId: 'call-1',
        argumentsDigest: 'digest-1',
        revision: 2,
        approved: true,
        stopAll: false,
        editedArgumentsJson: null,
      )),
      same(result),
    );

    expect(requestIds, hasLength(2));
    expect(requestIds.toSet(), hasLength(1));
    final requestId = requestIds.firstOrNull ?? fail('Missing request ID');
    final segments = requestId.split('-');
    expect(segments, hasLength(5));
    expect(segments[2][0], '7');
    expect('89ab', contains(segments[3][0]));
  });

  test('stop-all denial reaches the cloud decision gateway', () async {
    final gateway = _Gateway();
    final result = MockConversationMutationResult();
    when(() => gateway.submitToolDecision(any()))
        .thenAnswer((_) async => result);

    final actual =
        await CloudTurnUsecase(
          gateway,
          isSharingAuthorized: _allowSharing,
        ).decide((
          conversationId: 'conversation-1',
          turnId: 'turn-1',
          toolCallId: 'call-1',
          argumentsDigest: 'observed-digest',
          revision: 2,
          approved: false,
          stopAll: true,
          editedArgumentsJson: null,
        ));

    expect(actual, same(result));
    verify(() => gateway.submitToolDecision(any())).called(1);
  });
}

class MockConversationMutationResult extends Mock
    implements ConversationMutationResult;
