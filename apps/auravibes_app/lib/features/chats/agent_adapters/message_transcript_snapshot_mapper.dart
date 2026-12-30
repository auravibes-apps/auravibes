import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/features/chats/agent_adapters/agent_tool_status_mapper.dart';
import 'package:auravibes_engine/auravibes_engine.dart';

abstract final class MessageTranscriptSnapshotMapper {
  /// Prompt selection reads checkpoint and message fields, never tool output.
  static List<String> selectPromptHistoryIds(
    List<MessageEntity> messages, {
    required String? activeCompactionCheckpointId,
  }) => selectAgentPromptHistory(
    .new([for (final message in messages) _snapshotFor(message, const [])]),
    activeCompactionCheckpointId: activeCompactionCheckpointId,
  ).messageIds;

  static AgentContextSnapshot toAgentContextSnapshot(
    List<MessageEntity> messages,
  ) {
    return AgentContextSnapshot(messages.map(_toMessageSnapshot).toList());
  }

  static AgentTranscriptMessageSnapshot _toMessageSnapshot(
    MessageEntity message,
  ) => _snapshotFor(message, _toolCallSnapshots(message.metadata));

  static AgentTranscriptMessageSnapshot _snapshotFor(
    MessageEntity message,
    List<AgentTranscriptToolCallSnapshot> toolCalls,
  ) => _buildSnapshot(
    _snapshotDataFromDetails(
      message,
      _snapshotDetails(message.metadata, toolCalls),
    ),
  );

  static AgentTranscriptMessageSnapshot _buildSnapshot(_SnapshotData data) {
    return AgentTranscriptMessageSnapshot(
      id: data.id,
      role: data.role,
      kind: data.kind,
      status: data.status,
      textCharacterCount: data.textCharacterCount,
      toolCalls: data.toolCalls,
      latestCumulativeTokenCount: data.latestCumulativeTokenCount,
      isCompactionSummary: data.isCompactionSummary,
      compactedThroughMessageId: data.compactedThroughMessageId,
      excludedMessageIds: data.excludedMessageIds,
    );
  }

  static _SnapshotDetails _snapshotDetails(
    MessageMetadataEntity? metadata,
    List<AgentTranscriptToolCallSnapshot> toolCalls,
  ) => (
    toolCalls: toolCalls,
    latestCumulativeTokenCount: metadata?.usedTokens,
    isCompactionSummary: metadata?.isCompactionSummary ?? false,
    compactedThroughMessageId: metadata?.compactedThroughMessageId,
    excludedMessageIds: metadata?.compactedMessageIds ?? const [],
  );

  static AgentTranscriptRole _roleFor(MessageEntity message) =>
      switch (message.messageType) {
        _ when message.isUser => AgentTranscriptRole.user,
        .system => AgentTranscriptRole.system,
        _ => AgentTranscriptRole.model,
      };

  static AgentTranscriptKind _kindFor(MessageEntity message) =>
      switch (message.messageType) {
        .text => AgentTranscriptKind.text,
        .image => AgentTranscriptKind.image,
        .toolCall => AgentTranscriptKind.toolCall,
        .system => AgentTranscriptKind.system,
      };

  static AgentTranscriptStatus _statusFor(MessageEntity message) =>
      switch (message.status) {
        .sending => AgentTranscriptStatus.sending,
        .unfinished => AgentTranscriptStatus.unfinished,
        .sent => AgentTranscriptStatus.sent,
        .error => AgentTranscriptStatus.error,
      };

  static List<AgentTranscriptToolCallSnapshot> _toolCallSnapshots(
    MessageMetadataEntity? metadata,
  ) => [
    for (final toolCall
        in metadata?.toolCalls ?? const <MessageToolCallEntity>[])
      _toolCallSnapshot(toolCall),
  ];
}

AgentTranscriptToolCallSnapshot _toolCallSnapshot(
  MessageToolCallEntity toolCall,
) => _TranscriptToolCall(toolCall);

typedef _ToolOutputSize = ({int length, bool truncated, int? originalBytes});

// Safety checks only need lifecycle. A reported token count also makes the
// fallback character estimate unnecessary.
final class _TranscriptToolCall(final MessageToolCallEntity _call)
    implements AgentTranscriptToolCallSnapshot {
  @override
  final String id = _call.id;

  @override
  final AgentToolCallLifecycle lifecycle = AgentToolStatusMapper.toLifecycle(
    _call.resultStatus,
  );

  @override
  final int argumentCharacterCount = _call.argumentsRaw.length;

  _ToolOutputSize? _output;

  @override
  int get resultCharacterCount => measure().length;

  @override
  bool get resultTruncated => measure().truncated;

  @override
  int? get originalResultBytes => measure().originalBytes;

  _ToolOutputSize measure() =>
      _output ??= measureResponse(_call.getResponseForAI());

  _ToolOutputSize measureResponse(String response) {
    if (_call.fullOutputForContext) {
      return (
        length: response.length,
        truncated: _call.outputTruncated,
        originalBytes: _call.originalResponseBytes,
      );
    }

    final projection = projectToolOutput(response);

    return (
      length: response.length,
      truncated: _call.outputTruncated || projection.truncated,
      originalBytes:
          _call.originalResponseBytes ??
          (projection.truncated ? projection.originalBytes : null),
    );
  }
}

typedef _SnapshotData = ({
  String id,
  AgentTranscriptRole role,
  AgentTranscriptKind kind,
  AgentTranscriptStatus status,
  int textCharacterCount,
  List<AgentTranscriptToolCallSnapshot> toolCalls,
  int? latestCumulativeTokenCount,
  bool isCompactionSummary,
  String? compactedThroughMessageId,
  List<String> excludedMessageIds,
});

typedef _SnapshotDetails = ({
  List<AgentTranscriptToolCallSnapshot> toolCalls,
  int? latestCumulativeTokenCount,
  bool isCompactionSummary,
  String? compactedThroughMessageId,
  List<String> excludedMessageIds,
});

_SnapshotData _snapshotDataFromDetails(
  MessageEntity message,
  _SnapshotDetails details,
) => (
  id: message.id,
  role: MessageTranscriptSnapshotMapper._roleFor(message),
  kind: MessageTranscriptSnapshotMapper._kindFor(message),
  status: MessageTranscriptSnapshotMapper._statusFor(message),
  textCharacterCount: message.content.length,
  toolCalls: details.toolCalls,
  latestCumulativeTokenCount: details.latestCumulativeTokenCount,
  isCompactionSummary: details.isCompactionSummary,
  compactedThroughMessageId: details.compactedThroughMessageId,
  excludedMessageIds: details.excludedMessageIds,
);
