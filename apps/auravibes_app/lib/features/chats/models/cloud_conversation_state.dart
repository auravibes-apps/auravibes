import 'dart:convert';

import 'package:auravibes_server_client/auravibes_server_client.dart';

/// The server-authoritative projection of one shared cloud conversation.
class const CloudConversationState({
  required final ConversationProjectionView conversation,
  required final List<ConversationMessageView> messages,
  required final List<ConversationMessageView> pendingMessages,
  required final ConversationExecutionView? activeExecution,
  required final List<ConversationToolCallView> toolCalls,
  required final int sequence,
  final String activeAssistantContent = '',

  /// Snapshot content plus transient text received since that snapshot.
  final String activeAssistantTransientContent = '',
  final Map<String, List<String>> a2uiMessagesByAssistantMessageId = const {},
  final Map<String, Map<String, List<String>>> a2uiIssuesByAssistantMessageId =
      const {},
  final Map<String, List<String>> a2uiMessageIssuesByAssistantMessageId =
      const {},
  final Map<String, int> transientA2uiSequenceByAssistantMessageId = const {},
  final Set<String> appliedTransientEventKeys = const {},
}) {
  // ignore: unnecessary_type_name_in_constructor, named factory alongside primary constructor.
  factory CloudConversationState._copy(
    CloudConversationState source, {
    required int sequence,
    required String activeAssistantContent,
    required String activeAssistantTransientContent,
    required Map<String, int> transientA2uiSequenceByAssistantMessageId,
    required Set<String> appliedTransientEventKeys,
  }) => CloudConversationState(
    conversation: source.conversation,
    messages: source.messages,
    pendingMessages: source.pendingMessages,
    activeExecution: source.activeExecution,
    toolCalls: source.toolCalls,
    sequence: sequence,
    activeAssistantContent: activeAssistantContent,
    activeAssistantTransientContent: activeAssistantTransientContent,
    a2uiMessagesByAssistantMessageId: source.a2uiMessagesByAssistantMessageId,
    a2uiIssuesByAssistantMessageId: source.a2uiIssuesByAssistantMessageId,
    a2uiMessageIssuesByAssistantMessageId:
        source.a2uiMessageIssuesByAssistantMessageId,
    transientA2uiSequenceByAssistantMessageId:
        transientA2uiSequenceByAssistantMessageId,
    appliedTransientEventKeys: appliedTransientEventKeys,
  );

  factory fromSnapshot(ConversationSnapshot snapshot) {
    final metadata = _snapshotMetadata(snapshot.messages);

    return CloudConversationState(
      conversation: snapshot.conversation,
      messages: snapshot.messages,
      pendingMessages: snapshot.pendingMessages,
      activeExecution: snapshot.activeExecution,
      toolCalls: snapshot.toolCalls,
      sequence: snapshot.sequence,
      a2uiMessagesByAssistantMessageId: metadata.messages,
      a2uiIssuesByAssistantMessageId: metadata.issues,
      a2uiMessageIssuesByAssistantMessageId: metadata.messageIssues,
    );
  }

  /// Complete text currently visible for the active assistant message.
  String get activeAssistantRenderedContent => activeAssistantContent;

  CloudConversationState preserveTransientA2uiFrom(
    CloudConversationState previous,
  ) => CloudConversationState(
    conversation: conversation,
    messages: messages,
    pendingMessages: pendingMessages,
    activeExecution: activeExecution,
    toolCalls: toolCalls,
    sequence: sequence,
    activeAssistantContent: activeAssistantContent,
    activeAssistantTransientContent: activeAssistantTransientContent,
    a2uiMessagesByAssistantMessageId: {
      ..._retainedPreviousA2uiMessages(this, previous),
      ..._retainedCurrentA2uiMessages(this, previous),
    },
    a2uiIssuesByAssistantMessageId: _preservedIssues(this, previous),
    a2uiMessageIssuesByAssistantMessageId: _preservedMessageIssues(
      this,
      previous,
    ),
    transientA2uiSequenceByAssistantMessageId: _preservedTransientSequences(
      this,
      previous,
    ),
    appliedTransientEventKeys: _preservedEventKeys(this, previous),
  );

  /// Applies only the next event in the durable ordering.
  CloudConversationState? apply(ConversationStreamEvent event) {
    if (event.kind == ConversationEventType.a2uiMessage) {
      return _applyA2uiMessage(event);
    }

    return _applyTextEvent(event);
  }
}

extension on CloudConversationState {
  CloudConversationState? _applyA2uiMessage(ConversationStreamEvent event) {
    if (event.sequence != sequence) return null;
    final assistantMessageId =
        _assistantMessageId(event.payloadJson) ??
        activeExecution?.assistantMessageId;
    if (assistantMessageId == null) return null;
    final messages = a2uiMessagesByAssistantMessageId[assistantMessageId];
    if (messages?.contains(event.payloadJson) ?? false) return this;

    return _withA2uiMessage(event, assistantMessageId);
  }

  CloudConversationState? _applyTextEvent(ConversationStreamEvent event) {
    final delta = event.transientTextDelta;
    final isTransientDelta = delta != null;
    if (!_isExpectedTextEvent(event, sequence, isTransientDelta)) return null;
    final transientEventKey = _transientEventKey(event, delta);
    if (_isAppliedTransientEvent(
      appliedTransientEventKeys,
      transientEventKey,
    )) {
      return this;
    }

    return _applyExpectedTextEvent((
      event: event,
      delta: delta,
      isTransientDelta: isTransientDelta,
      transientEventKey: transientEventKey,
    ));
  }

  CloudConversationState _applyExpectedTextEvent(_TextEventRequest request) {
    final textContent = _textContent((
      isTransientDelta: request.isTransientDelta,
      delta: request.delta,
      baseContent: request.isTransientDelta
          ? _activeAssistantBaseContent()
          : '',
      transientContent: activeAssistantTransientContent,
    ));

    return _withTextEvent((
      event: request.event,
      textContent: textContent,
      isTransientDelta: request.isTransientDelta,
      transientEventKey: request.transientEventKey,
    ));
  }

  CloudConversationState _withA2uiMessage(
    ConversationStreamEvent event,
    String assistantMessageId,
  ) => CloudConversationState(
    conversation: conversation,
    messages: messages,
    pendingMessages: pendingMessages,
    activeExecution: activeExecution,
    toolCalls: toolCalls,
    sequence: sequence,
    activeAssistantContent: activeAssistantContent,
    activeAssistantTransientContent: activeAssistantTransientContent,
    a2uiMessagesByAssistantMessageId: _appendA2uiMessage(
      a2uiMessagesByAssistantMessageId,
      assistantMessageId,
      event.payloadJson,
    ),
    a2uiIssuesByAssistantMessageId: a2uiIssuesByAssistantMessageId,
    a2uiMessageIssuesByAssistantMessageId:
        a2uiMessageIssuesByAssistantMessageId,
    transientA2uiSequenceByAssistantMessageId: {
      ...transientA2uiSequenceByAssistantMessageId,
      assistantMessageId: sequence,
    },
    appliedTransientEventKeys: appliedTransientEventKeys,
  );

  CloudConversationState _withTextEvent(_TextEventStateRequest request) =>
      CloudConversationState._copy(
        this,
        sequence: request.event.sequence,
        activeAssistantContent: request.textContent.active,
        activeAssistantTransientContent: request.textContent.transient,
        transientA2uiSequenceByAssistantMessageId: request.isTransientDelta
            ? transientA2uiSequenceByAssistantMessageId
            : const {},
        appliedTransientEventKeys: _eventKeysForTextEvent(
          request.isTransientDelta,
          request.transientEventKey,
        ),
      );

  String? _transientEventKey(ConversationStreamEvent event, String? delta) {
    if (delta == null) return null;

    return event.eventId ??
        '${event.sequence}:${event.createdAt.microsecondsSinceEpoch}:$delta';
  }

  String _activeAssistantBaseContent() {
    final assistantMessageId = activeExecution?.assistantMessageId;
    if (assistantMessageId == null) return '';
    for (final message in messages) {
      if (message.id == assistantMessageId) return message.content;
    }

    return '';
  }
}

typedef _TextContentRequest = ({
  bool isTransientDelta,
  String? delta,
  String baseContent,
  String transientContent,
});

typedef _TextContent = ({String active, String transient});

typedef _TextEventRequest = ({
  ConversationStreamEvent event,
  String? delta,
  bool isTransientDelta,
  String? transientEventKey,
});

typedef _TextEventStateRequest = ({
  ConversationStreamEvent event,
  _TextContent textContent,
  bool isTransientDelta,
  String? transientEventKey,
});

Map<String, List<String>> _appendA2uiMessage(
  Map<String, List<String>> messages,
  String assistantMessageId,
  String payload,
) => {
  ...messages,
  assistantMessageId: [...?messages[assistantMessageId], payload],
};

bool _isExpectedTextEvent(
  ConversationStreamEvent event,
  int sequence,
  bool isTransient,
) => isTransient ? event.sequence == sequence : event.sequence == sequence + 1;

bool _isAppliedTransientEvent(
  Set<String> appliedEventKeys,
  String? transientEventKey,
) => transientEventKey != null && appliedEventKeys.contains(transientEventKey);

_TextContent _textContent(_TextContentRequest request) => (
  active: request.isTransientDelta
      ? '${request.baseContent}${request.transientContent}${request.delta}'
      : '',
  transient: request.isTransientDelta
      ? '${request.transientContent}${request.delta}'
      : '',
);

final _a2uiKeyOrEscape = RegExp(r'a2ui|\\u');

typedef _SnapshotMetadata = ({
  Map<String, List<String>> messages,
  Map<String, Map<String, List<String>>> issues,
  Map<String, List<String>> messageIssues,
});

_SnapshotMetadata _snapshotMetadata(List<ConversationMessageView> messages) {
  final result = (
    messages: <String, List<String>>{},
    issues: <String, Map<String, List<String>>>{},
    messageIssues: <String, List<String>>{},
  );
  for (final message in messages) {
    final metadata = _decodeMetadata(message.metadataJson);
    if (metadata == null) continue;
    _collectMetadata(result, message.id, metadata);
  }

  return result;
}

Map<String, dynamic>? _decodeMetadata(String? raw) {
  // JSON keys can spell any part of the a2ui prefix with Unicode escapes.
  if (raw == null || !_a2uiKeyOrEscape.hasMatch(raw)) return null;
  try {
    final value = jsonDecode(raw);

    return value is Map<String, dynamic> ? value : null;
  } on Object catch (_) {
    return null;
  }
}

void _collectMetadata(
  _SnapshotMetadata result,
  String id,
  Map<String, dynamic> metadata,
) {
  final messages = _strings(metadata['a2uiMessages']);
  if (messages.isNotEmpty) result.messages[id] = messages;
  final messageIssues = _strings(metadata['a2uiMessageIssues']);
  if (messageIssues.isNotEmpty) result.messageIssues[id] = messageIssues;
  final issues = metadata['a2uiIssuesBySurface'];
  if (issues is! Map) return;
  final surfaces = _stringListMap(issues);
  if (surfaces.isNotEmpty) result.issues[id] = surfaces;
}

List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

Map<String, List<String>> _retainedPreviousA2uiMessages(
  CloudConversationState current,
  CloudConversationState previous,
) => {
  for (final entry in previous.a2uiMessagesByAssistantMessageId.entries)
    if ((previous.transientA2uiSequenceByAssistantMessageId[entry.key] ?? -1) >=
        current.sequence)
      entry.key: {
        ...entry.value,
        ...?current.a2uiMessagesByAssistantMessageId[entry.key],
      }.toList(),
};

Map<String, List<String>> _retainedCurrentA2uiMessages(
  CloudConversationState current,
  CloudConversationState previous,
) => {
  for (final entry in current.a2uiMessagesByAssistantMessageId.entries)
    if ((previous.transientA2uiSequenceByAssistantMessageId[entry.key] ?? -1) <
        current.sequence)
      entry.key: entry.value,
};

Map<String, Map<String, List<String>>> _preservedIssues(
  CloudConversationState current,
  CloudConversationState previous,
) => {
  ...current.a2uiIssuesByAssistantMessageId,
  for (final entry in previous.a2uiIssuesByAssistantMessageId.entries)
    if ((previous.transientA2uiSequenceByAssistantMessageId[entry.key] ?? -1) >=
        current.sequence)
      entry.key: entry.value,
};

Map<String, List<String>> _preservedMessageIssues(
  CloudConversationState current,
  CloudConversationState previous,
) => {
  ...current.a2uiMessageIssuesByAssistantMessageId,
  for (final entry in previous.a2uiMessageIssuesByAssistantMessageId.entries)
    if ((previous.transientA2uiSequenceByAssistantMessageId[entry.key] ?? -1) >=
        current.sequence)
      entry.key: entry.value,
};

Map<String, int> _preservedTransientSequences(
  CloudConversationState current,
  CloudConversationState previous,
) => {
  ...current.transientA2uiSequenceByAssistantMessageId,
  for (final entry
      in previous.transientA2uiSequenceByAssistantMessageId.entries)
    if (entry.value >= current.sequence) entry.key: entry.value,
};

Set<String> _preservedEventKeys(
  CloudConversationState current,
  CloudConversationState previous,
) => current.sequence == previous.sequence
    ? {
        ...previous.appliedTransientEventKeys,
        ...current.appliedTransientEventKeys,
      }
    : current.appliedTransientEventKeys;

Set<String> _eventKeysForTextEvent(
  bool isTransientDelta,
  String? transientEventKey,
) => isTransientDelta && transientEventKey != null
    ? {transientEventKey}
    : const {};

Map<String, List<String>> _stringListMap(Map<dynamic, dynamic> values) => {
  for (final entry in values.entries)
    if (entry.key is String && entry.value is List)
      entry.key as String: (entry.value as List).whereType<String>().toList(),
};

String? _assistantMessageId(String payloadJson) {
  try {
    final payload = jsonDecode(payloadJson);

    return payload is Map && payload['assistantMessageId'] is String
        ? payload['assistantMessageId'] as String
        : null;
  } on Object catch (_) {
    return null;
  }
}
