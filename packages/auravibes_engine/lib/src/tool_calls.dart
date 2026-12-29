enum AgentToolCallLifecycle {
  pending,
  success,
  skippedByUser,
  stoppedByUser,
  failed,
}

const maxToolCallUserFacingDescriptionCharacters = 240;

final _descriptionWhitespace = RegExp(r'\s+');

String _normalizeDescriptionPrefix(String text) {
  const prefixLength = maxToolCallUserFacingDescriptionCharacters * 2;
  if (text.length > prefixLength) {
    final prefix = text
        .substring(0, prefixLength)
        .replaceAll(_descriptionWhitespace, ' ')
        .trim();
    // Only stop once the prefix alone proves that an ellipsis is required.
    if (prefix.length > maxToolCallUserFacingDescriptionCharacters) {
      return prefix;
    }
  }

  return text.replaceAll(_descriptionWhitespace, ' ').trim();
}

String? normalizeToolCallUserFacingDescription(Object? content) {
  final text = switch (content) {
    final String value => value,
    final List<Object?> value =>
      value.map(_toolCallTextPart).whereType<String>().join(),
    _ => null,
  };
  if (text == null) return null;

  final normalized = _normalizeDescriptionPrefix(text);
  if (normalized.isEmpty) return null;
  if (normalized.length <= maxToolCallUserFacingDescriptionCharacters) {
    return normalized;
  }

  final truncated = normalized
      .substring(0, maxToolCallUserFacingDescriptionCharacters - 1)
      .trimRight();
  return '$truncated…';
}

String? _toolCallTextPart(Object? part) {
  if (part is String) return part;
  if (part is! Map || part['text'] is! String) return null;

  return part['text']! as String;
}

extension AgentToolCallLifecycleX on AgentToolCallLifecycle {
  bool get isPending => this == AgentToolCallLifecycle.pending;
  bool get isResolved => !isPending;
  bool get stopsAgentLoop => this == AgentToolCallLifecycle.stoppedByUser;

  String get modelFallback => switch (this) {
    AgentToolCallLifecycle.pending || AgentToolCallLifecycle.success => '',
    .skippedByUser => 'Tool was skipped by the user.',
    .stoppedByUser => 'Tool execution was stopped by the user.',
    .failed =>
      'Tool execution failed. Read the tool error and use a corrected request '
          'or a different approach.',
  };

  bool canTransitionTo(AgentToolCallLifecycle next) => switch (this) {
    .pending => next != AgentToolCallLifecycle.pending,
    _ => false,
  };
}

class const AgentMessageToolCall({
  required final String id,
  required final String name,
  required final String argumentsRaw,
  final AgentToolCallLifecycle lifecycle = AgentToolCallLifecycle.pending,
  final bool approvalRequested = false,
}) {
  bool get isPending => lifecycle.isPending;
  bool get isResolved => lifecycle.isResolved;
}

class const AgentToolMessage({
  required final String id,
  required final bool isUser,
  final List<AgentMessageToolCall> toolCalls = const [],
});

class const AgentToolToCall<TTool extends Object>({
  required final TTool tool,
  required final String id,
  required final String argumentsRaw,
});

class const LoadLatestMessageToolCallsResult<TTool extends Object>({
  required final String messageId,
  required final bool hasToolCalls,
  required final List<AgentToolToCall<TTool>> toolsToRun,
  required final List<String> notFoundToolCallIds,
  required final List<String> previouslyFailedToolCallIds,
  final List<String> pendingApprovalToolCallIds = const [],
  final List<AgentMessageToolCall> allToolCalls = const [],
});

abstract interface class AgentToolCallProvider<TTool extends Object> {
  Future<List<AgentToolMessage>> loadMessages(String conversationId);

  Future<TTool?> resolveTool({
    required String conversationId,
    required String toolName,
  });
}

class const AgentToolCallLoader<TTool extends Object>({
  required final AgentToolCallProvider<TTool> provider,
}) {
  Future<LoadLatestMessageToolCallsResult<TTool>> call({
    required String conversationId,
  }) async {
    final messages = await provider.loadMessages(conversationId);
    final latestAssistantMessage = messages.lastWhere(
      (message) => !message.isUser,
      orElse: () =>
          throw Exception('No assistant message found for conversation'),
    );

    final toolCalls = latestAssistantMessage.toolCalls;
    if (toolCalls.isEmpty) {
      return LoadLatestMessageToolCallsResult(
        messageId: latestAssistantMessage.id,
        hasToolCalls: false,
        toolsToRun: const [],
        notFoundToolCallIds: const [],
        previouslyFailedToolCallIds: const [],
      );
    }

    final toolsToRun = <AgentToolToCall<TTool>>[];
    final notFoundToolCallIds = <String>[];
    final previouslyFailedToolCallIds = <String>[];
    final pendingApprovalToolCallIds = <String>[];
    final failedToolCalls = _collectFailedToolCalls(
      messages,
      excludeMessageId: latestAssistantMessage.id,
    );

    for (final toolCall in toolCalls.where((toolCall) => toolCall.isPending)) {
      if (toolCall.approvalRequested) {
        pendingApprovalToolCallIds.add(toolCall.id);
        continue;
      }
      if (failedToolCalls.contains(_toolCallIdentity(toolCall))) {
        previouslyFailedToolCallIds.add(toolCall.id);
        continue;
      }

      final resolvedTool = await provider.resolveTool(
        conversationId: conversationId,
        toolName: toolCall.name,
      );
      if (resolvedTool == null) {
        notFoundToolCallIds.add(toolCall.id);
        continue;
      }

      toolsToRun.add(
        AgentToolToCall(
          tool: resolvedTool,
          id: toolCall.id,
          argumentsRaw: toolCall.argumentsRaw,
        ),
      );
    }

    return LoadLatestMessageToolCallsResult(
      messageId: latestAssistantMessage.id,
      hasToolCalls: true,
      toolsToRun: toolsToRun,
      notFoundToolCallIds: notFoundToolCallIds,
      previouslyFailedToolCallIds: previouslyFailedToolCallIds,
      pendingApprovalToolCallIds: pendingApprovalToolCallIds,
      allToolCalls: toolCalls,
    );
  }

  Set<({String argumentsRaw, String name})> _collectFailedToolCalls(
    List<AgentToolMessage> messages, {
    required String excludeMessageId,
  }) {
    final excludeIndex = messages.indexWhere(
      (message) => message.id == excludeMessageId,
    );
    if (excludeIndex == -1) return const {};

    final startIndex = _findFailedToolScanStart(messages, excludeIndex);
    final latestStatusByToolCall = _collectLatestToolStatuses(
      messages,
      startIndex: startIndex,
      endIndex: excludeIndex,
    );

    return _failedToolCalls(latestStatusByToolCall);
  }

  int _findFailedToolScanStart(
    List<AgentToolMessage> messages,
    int excludeIndex,
  ) {
    var userCount = 0;
    for (var i = excludeIndex - 1; i >= 0; i--) {
      if (!messages[i].isUser) continue;

      userCount++;
      if (userCount == 1) return i + 1;
    }

    return 0;
  }

  Map<({String argumentsRaw, String name}), AgentToolCallLifecycle>
  _collectLatestToolStatuses(
    List<AgentToolMessage> messages, {
    required int startIndex,
    required int endIndex,
  }) {
    final latestStatusByToolCall =
        <({String argumentsRaw, String name}), AgentToolCallLifecycle>{};
    for (var i = startIndex; i < endIndex; i++) {
      final message = messages[i];
      if (message.isUser) continue;
      for (final toolCall in message.toolCalls) {
        if (toolCall.isPending) continue;
        latestStatusByToolCall[_toolCallIdentity(toolCall)] =
            toolCall.lifecycle;
      }
    }

    return latestStatusByToolCall;
  }

  Set<({String argumentsRaw, String name})> _failedToolCalls(
    Map<({String argumentsRaw, String name}), AgentToolCallLifecycle>
    latestStatusByToolCall,
  ) {
    final failedCalls = <({String argumentsRaw, String name})>{};
    latestStatusByToolCall.forEach((toolCall, status) {
      if (status != AgentToolCallLifecycle.success &&
          status != AgentToolCallLifecycle.skippedByUser &&
          status != AgentToolCallLifecycle.stoppedByUser) {
        final _ = failedCalls.add(toolCall);
      }
    });

    return failedCalls;
  }
}

({String argumentsRaw, String name}) _toolCallIdentity(
  AgentMessageToolCall toolCall,
) {
  return (name: toolCall.name, argumentsRaw: toolCall.argumentsRaw);
}
