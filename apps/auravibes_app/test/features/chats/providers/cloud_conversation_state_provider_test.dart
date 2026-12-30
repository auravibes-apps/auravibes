// ignore_for_file: type=lint, type=warning
import 'dart:math';

import 'package:auravibes_app/features/chats/models/cloud_conversation_state.dart';
import 'package:auravibes_app/features/chats/providers/cloud_conversation_stream.dart';
import 'package:auravibes_app/features/chats/providers/message_id_list.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_state_gateway.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(_GetConversationRequestFake());
  });

  test('snapshot keeps escaped A2UI fields and skips malformed metadata', () {
    final snapshot = _snapshot(sequence: 4, assistantContent: 'text');
    final message = snapshot.messages.single;
    snapshot.messages = [
      message.copyWith(
        metadataJson:
            r'{"\u00612uiMessages":["ok",1],'
            r'"a2uiIssuesBySurface":{"s":["warning",null],"bad":0},'
            r'"a2uiMessageIssues":["issue"]}',
      ),
      message.copyWith(id: 'broken', metadataJson: '{"a2uiMessages":'),
      message.copyWith(id: 'other', metadataJson: '{"finishReason":"stop"}'),
    ];

    final state = CloudConversationState.fromSnapshot(snapshot);
    expect(state.a2uiMessagesByAssistantMessageId, {
      message.id: ['ok'],
    });
    expect(state.a2uiIssuesByAssistantMessageId, {
      message.id: {
        's': ['warning'],
      },
    });
    expect(state.a2uiMessageIssuesByAssistantMessageId, {
      message.id: ['issue'],
    });
  });

  test('preserves server tool access mode through snapshot and stream', () {
    final snapshot = _snapshot(sequence: 4);
    snapshot.conversation.toolAccessMode = 'allow_all';
    final state = CloudConversationState.fromSnapshot(snapshot);
    expect(state.conversation.toolAccessMode, 'allow_all');
    expect(
      state.apply(_event(sequence: 5))!.conversation.toolAccessMode,
      'allow_all',
    );
    expect(_snapshot(sequence: 6).conversation.toolAccessMode, 'default');
  });

  test('applies a transient assistant delta at its current sequence', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );

    final applied = state.apply(_event(sequence: 4, delta: 'R2'))!;
    final completed = applied.apply(_event(sequence: 4, delta: 'R3'))!;

    expect(completed.sequence, 4);
    expect(completed.activeAssistantContent, 'R1R2R3');
    expect(state.apply(_event(sequence: 6, delta: 'skipped')), isNull);
  });

  test('A2UI progress does not change projected assistant text', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    const payload =
        '{"assistantMessageId":"assistant-1","message":{"version":"v0.9"}}';
    final event = ConversationStreamEvent(
      workspaceId: 7,
      conversationId: 'conversation-1',
      sequence: 4,
      kind: ConversationEventType.a2uiMessage,
      actorUserId: 'system',
      payloadJson: payload,
      createdAt: DateTime.utc(2026),
    );

    final applied = state.apply(event)!;

    expect(applied.activeAssistantContent, isEmpty);
    expect(applied.messages.single.content, 'R1');
  });

  test('durable snapshot replaces active transient content', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    final streaming = state.apply(_event(sequence: 4, delta: 'R2'))!;
    final committed = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 5, assistantContent: 'R1R2'),
    );

    expect(streaming.activeAssistantContent, 'R1R2');
    expect(committed.activeAssistantContent, isEmpty);
    expect(committed.messages.single.content, 'R1R2');
  });

  test('ignores a duplicated transient event', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    final event = _event(sequence: 4, delta: 'R2', eventId: 'event-1');

    final applied = state.apply(event)!;
    final duplicate = applied.apply(event)!;

    expect(applied.activeAssistantContent, 'R1R2');
    expect(duplicate.activeAssistantContent, 'R1R2');
  });

  test('clears transient event keys after a durable event', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    final streaming = state.apply(
      _event(sequence: 4, delta: 'R2', eventId: 'event-1'),
    )!;
    final durable = streaming.apply(_event(sequence: 5))!;

    expect(streaming.appliedTransientEventKeys, {'event-1'});
    expect(durable.appliedTransientEventKeys, isEmpty);
  });

  test('projects active content by replacement, not append', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    ).apply(_event(sequence: 4, delta: 'R2'))!;

    final project = CloudConversationMessages();
    final messages = project(state);
    final next = state.apply(_event(sequence: 4, delta: 'R3'))!;
    expect(project(next).single.content, 'R1R2R3');
    expect(project(next.apply(_event(sequence: 5))!).single.content, 'R1');

    expect(messages.single.content, 'R1R2');
  });

  test('refreshes changed content on same-sequence reconnect', () async {
    var snapshots = 0;
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () => _snapshot(
          sequence: 4,
          assistantContent: snapshots++ == 0 ? 'old' : 'fresh',
        ),
        events: (_) => Stream.value(
          _event(sequence: 4, delta: '!', eventId: 'event-$snapshots'),
        ),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (_) => Future<void>.value(),
    );
    final project = CloudConversationMessages();
    final contents = await states
        .take(4)
        .map((state) => project(state).single.content)
        .toList();
    expect(contents, ['old', 'old!', 'fresh', 'fresh!']);
  });

  test(
    'recovers its snapshot when a stream event has a sequence gap',
    () async {
      var snapshots = 0;
      final states = CloudConversationStream.watch(
        _gateway(
          snapshots: () => _snapshot(sequence: snapshots++ == 0 ? 4 : 8),
          events: (_) => Stream.value(_event(sequence: 7)),
        ),
        (workspaceId: 'local', conversationId: 'conversation-1'),
        delay: (_) => Future<void>.value(),
      ).take(2);

      expect(await states.map((state) => state.sequence).toList(), [4, 8]);
    },
  );

  test('retries a transient initial snapshot failure with jitter', () async {
    final delays = <Duration>[];
    var snapshots = 0;
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () {
          if (snapshots++ == 0) {
            throw const ServerpodClientNetworkException('offline');
          }

          return _snapshot(sequence: 4);
        },
        events: (_) => const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
      random: const _FixedRandom(.5),
    ).take(1);

    expect(await states.map((state) => state.sequence).toList(), [4]);
    expect(snapshots, 2);
    expect(delays, [const Duration(milliseconds: 500)]);
  });

  test('retries a transient recovery snapshot failure with jitter', () async {
    final delays = <Duration>[];
    var snapshots = 0;
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () {
          if (snapshots++ == 1) {
            throw const ServerpodClientNetworkException('offline');
          }

          return _snapshot(sequence: snapshots == 1 ? 4 : 5);
        },
        events: (_) => const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
      random: const _FixedRandom(.5),
    ).take(2);

    expect(await states.map((state) => state.sequence).toList(), [4, 5]);
    expect(snapshots, 3);
    expect(delays, [
      const Duration(milliseconds: 500),
      const Duration(seconds: 1),
    ]);
  });

  test(
    'surfaces terminal initial snapshot failures without retrying',
    () async {
      var snapshots = 0;
      var retries = 0;
      final states = CloudConversationStream.watch(
        _gateway(
          snapshots: () {
            snapshots++;
            throw ConversationException(code: .authenticationRequired);
          },
          events: (_) => const Stream.empty(),
        ),
        (workspaceId: 'local', conversationId: 'conversation-1'),
        delay: (_) {
          retries++;

          return Future<void>.value();
        },
      );

      await expectLater(
        states,
        emitsError(
          isA<CloudConversationStreamFailure>().having(
            (error) => error.localizationKey,
            'localizationKey',
            LocaleKeys.cloud_errors_authentication_required,
          ),
        ),
      );
      expect(snapshots, 1);
      expect(retries, 0);
    },
  );

  test('stops retrying wrapped terminal HTTP snapshot failures', () async {
    final delays = <Duration>[];
    var snapshots = 0;
    final error = _translateCloudAppException(ServerpodClientUnauthorized());
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () {
          snapshots++;
          throw error;
        },
        events: (_) => const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
    );

    await expectLater(
      states,
      emitsError(isA<CloudConversationStreamFailure>()),
    );
    expect(error.httpStatusCode, 401);
    expect(snapshots, 1);
    expect(delays, isEmpty);
  });

  test('retries wrapped server HTTP snapshot failures', () async {
    final delays = <Duration>[];
    var snapshots = 0;
    final error = _translateCloudAppException(
      ServerpodClientUnknownHttpException('server failure', 503),
    );
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () {
          if (snapshots++ == 0) throw error;

          return _snapshot(sequence: 4);
        },
        events: (_) => const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
      random: const _FixedRandom(.5),
    ).take(1);

    expect(await states.map((state) => state.sequence).toList(), [4]);
    expect(error.httpStatusCode, 503);
    expect(snapshots, 2);
    expect(delays, [const Duration(milliseconds: 500)]);
  });

  test(
    'Riverpod does not retry terminal conversation stream failures',
    () async {
      const session = WorkspaceSession(_workspace);
      final stateGateway = _StateGateway();
      final client = _Client();
      final conversation = _ConversationEndpoint();
      when(() => stateGateway.isDisposed()).thenReturn(false);
      when(() => stateGateway.workspace).thenReturn(_workspace);
      when(() => stateGateway.client).thenReturn(client);
      when(() => client.conversation).thenReturn(conversation);
      when(() => conversation.getConversationSnapshot(any()))
          .thenThrow(ConversationException(code: .authenticationRequired));
      final container = ProviderContainer(
        overrides: [
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => session,
          ),
          cloudWorkspaceStateGatewayProvider.overrideWith(
            (_, _) async => stateGateway,
          ),
        ],
      );
      addTearDown(container.dispose);
      final provider = cloudConversationStateProvider((
        workspaceId: 'local',
        conversationId: 'conversation-1',
      ));
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      await expectLater(
        container.read(provider.future),
        throwsA(isA<CloudConversationStreamFailure>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));

      verify(() => conversation.getConversationSnapshot(any())).called(1);
    },
  );

  test('backs off with jitter and caps retry delay at eight seconds', () async {
    final delays = <Duration>[];
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () => _snapshot(sequence: 4),
        events: (_) =>
            Stream.error(const ServerpodClientNetworkException('offline')),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
      random: const _FixedRandom(.999999),
    ).take(8);

    await states.drain<void>();

    expect(delays, [
      const Duration(seconds: 1),
      const Duration(seconds: 2),
      const Duration(seconds: 4),
      const Duration(seconds: 8),
      const Duration(seconds: 8),
      const Duration(seconds: 8),
      const Duration(seconds: 8),
    ]);
  });

  test('resets retry progression after stream activity', () async {
    final delays = <Duration>[];
    var subscriptions = 0;
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () => _snapshot(sequence: 4),
        events: (_) => ++subscriptions == 2
            ? Stream.value(_event(sequence: 4, delta: 'R2'))
            : const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (duration) {
        delays.add(duration);

        return Future<void>.value();
      },
      random: const _FixedRandom(.5),
    ).take(4);

    await states.drain<void>();

    expect(delays, [
      const Duration(milliseconds: 500),
      const Duration(milliseconds: 500),
    ]);
  });

  test('surfaces terminal conversation errors without reconnecting', () async {
    var subscriptions = 0;
    var retries = 0;
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () => _snapshot(sequence: 4),
        events: (_) {
          subscriptions++;

          return Stream.error(
            ConversationException(code: .authenticationRequired),
          );
        },
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (_) {
        retries++;

        return Future<void>.value();
      },
      random: const _FixedRandom(.5),
    ).take(2);

    await expectLater(
      states,
      emitsInOrder([
        isA<CloudConversationState>(),
        emitsError(
          isA<CloudConversationStreamFailure>().having(
            (error) => error.localizationKey,
            'localizationKey',
            LocaleKeys.cloud_errors_authentication_required,
          ),
        ),
      ]),
    );
    expect(subscriptions, 1);
    expect(retries, 0);
  });

  test('projects A2UI progress without advancing durable sequence', () {
    final state = CloudConversationState.fromSnapshot(_snapshot(sequence: 4));
    const payload =
        '{"assistantMessageId":"assistant-1","message":{"version":"v0.9"}}';
    final event = ConversationStreamEvent(
      workspaceId: 7,
      conversationId: 'conversation-1',
      sequence: 4,
      kind: ConversationEventType.a2uiMessage,
      actorUserId: 'system',
      payloadJson: payload,
      createdAt: DateTime.utc(2026),
    );

    final applied = state.apply(event);
    final duplicate = applied?.apply(event);

    expect(applied?.sequence, 4);
    expect(applied?.a2uiMessagesByAssistantMessageId['assistant-1'], [payload]);
    expect(duplicate?.a2uiMessagesByAssistantMessageId['assistant-1'], [
      payload,
    ]);
  });

  test('hides live A2UI progress while cloud execution is running', () {
    final state = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    const payload =
        '{"assistantMessageId":"assistant-1","message":{"version":"v0.9"}}';
    final event = ConversationStreamEvent(
      workspaceId: 7,
      conversationId: 'conversation-1',
      sequence: 4,
      kind: ConversationEventType.a2uiMessage,
      actorUserId: 'system',
      payloadJson: payload,
      createdAt: DateTime.utc(2026),
    );

    final applied = state.apply(event)!;

    final project = CloudConversationMessages();
    final _ = project(state);
    expect(project(applied).single.metadata?.a2uiMessages, isEmpty);
  });

  test('drops transient A2UI after a newer authoritative snapshot', () {
    final initial = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    const payload =
        '{"assistantMessageId":"assistant-1",'
        '"message":{"version":"v0.9","updateComponents":{'
        '"surfaceId":"main","components":[]}}}';
    final event = ConversationStreamEvent(
      workspaceId: 7,
      conversationId: 'conversation-1',
      sequence: 4,
      kind: ConversationEventType.a2uiMessage,
      actorUserId: 'system',
      payloadJson: payload,
      createdAt: DateTime.utc(2026),
    );
    final streaming = initial.apply(event)!;
    final completed = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 5, assistantContent: 'R1'),
    ).preserveTransientA2uiFrom(streaming);

    expect(completed.a2uiMessagesByAssistantMessageId['assistant-1'], isNull);
  });

  test('preserves create-before-update order across snapshots', () {
    final base = CloudConversationState.fromSnapshot(
      _snapshot(sequence: 4, assistantContent: 'R1'),
    );
    const create = '{"assistantMessageId":"assistant-1","create":true}';
    const update = '{"assistantMessageId":"assistant-1","update":true}';
    final previous = base.apply(_a2uiEvent(create))!;
    final current = base.apply(_a2uiEvent(update))!;

    final merged = current.preserveTransientA2uiFrom(previous);

    expect(merged.a2uiMessagesByAssistantMessageId['assistant-1'], [
      create,
      update,
    ]);
  });

  test('preserves transient A2UI when the stream reconnects', () async {
    var snapshotCount = 0;
    const payload = '{"assistantMessageId":"assistant-1","create":true}';
    final states = CloudConversationStream.watch(
      _gateway(
        snapshots: () {
          snapshotCount++;
          return _snapshot(sequence: 4, assistantContent: 'R1');
        },
        events: (_) => snapshotCount == 1
            ? Stream.value(_a2uiEvent(payload))
            : const Stream.empty(),
      ),
      (workspaceId: 'local', conversationId: 'conversation-1'),
      delay: (_) => Future<void>.value(),
    ).take(3);

    final values = await states.toList();

    expect(values.last.a2uiMessagesByAssistantMessageId['assistant-1'], [
      payload,
    ]);
  });
}

class const _FixedRandom(final double value) implements Random {
  @override
  bool nextBool() => value < 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => (max * value).floor();
}

class _StateGateway extends Mock implements CloudWorkspaceStateGateway;

class _Client extends Mock implements Client;

class _ConversationEndpoint extends Mock implements EndpointConversation;

class _GetConversationRequestFake extends Fake
    implements GetConversationRequest;

ConversationStreamEvent _a2uiEvent(String payload) => ConversationStreamEvent(
  workspaceId: 7,
  conversationId: 'conversation-1',
  sequence: 4,
  kind: ConversationEventType.a2uiMessage,
  actorUserId: 'system',
  payloadJson: payload,
  createdAt: DateTime.utc(2026),
);

CloudChatGateway _gateway({
  required ConversationSnapshot Function() snapshots,
  required Stream<ConversationStreamEvent> Function(
    ConversationSubscribeRequest request,
  )
  events,
}) {
  final stateGateway = CloudWorkspaceStateGateway.forTesting(
    workspace: _workspace,
    readState: (_) => throw UnimplementedError(),
    subscribe: (_) => const Stream.empty(),
  );

  return CloudChatGateway.forConversationTesting(
    stateGateway: stateGateway,
    subscribeConversation: events,
    getConversationSnapshot: (_) async => snapshots(),
  );
}

CloudAppException _translateCloudAppException(Object error) {
  try {
    CloudAppErrors.translateException(error, .conversation);
  } on CloudAppException catch (translated) {
    return translated;
  }
}

const _workspace = CloudWorkspaceRef(
  localWorkspaceId: 'local',
  serverUrl: 'https://example.com',
  accountId: 'account',
  cloudWorkspaceId: 7,
);

ConversationSnapshot _snapshot({
  required int sequence,
  String? assistantContent,
}) {
  final now = DateTime.utc(2026);
  const assistantMessageId = 'assistant-1';
  final hasAssistant = assistantContent != null;

  return ConversationSnapshot(
    conversation: ConversationProjectionView(
      id: 'conversation-1',
      workspaceId: 7,
      executionState: hasAssistant ? 'running' : 'idle',
      projectionRevision: sequence,
      sequence: sequence,
      updatedAt: now,
    ),
    messages: hasAssistant
        ? [
            ConversationMessageView(
              id: assistantMessageId,
              conversationId: 'conversation-1',
              role: 'assistant',
              kind: 'text',
              status: 'running',
              content: assistantContent,
              toolCalls: const [],
              revision: 1,
              createdAt: now,
              updatedAt: now,
            ),
          ]
        : const [],
    pendingMessages: const [],
    toolCalls: const [],
    sequence: sequence,
    activeExecution: hasAssistant
        ? ConversationExecutionView(
            id: 'execution-1',
            status: 'running',
            attempt: 1,
            claimedMessageIds: const [],
            assistantMessageId: assistantMessageId,
            createdByUserId: 'user-1',
            createdAt: now,
            updatedAt: now,
          )
        : null,
  );
}

ConversationStreamEvent _event({
  required int sequence,
  String? delta,
  String? eventId,
}) => ConversationStreamEvent(
  workspaceId: 7,
  conversationId: 'conversation-1',
  sequence: sequence,
  eventId: eventId,
  kind: ConversationEventType.executionStateChanged,
  actorUserId: 'user-1',
  payloadJson: '{}',
  transientTextDelta: delta,
  createdAt: DateTime.utc(2026),
);
