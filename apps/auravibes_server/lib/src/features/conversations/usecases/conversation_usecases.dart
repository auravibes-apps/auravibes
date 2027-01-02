import 'dart:convert';

import 'package:auravibes_engine/auravibes_engine.dart'
    show
        AgentToolNameResolver,
        A2uiChatContract,
        a2uiChatFormSubmitActionName,
        a2uiChatFormSubmitComponentId,
        ReasoningConfiguration,
        ReasoningOption,
        isWorkspaceToolName,
        workspaceActionForTool,
        projectToolOutput;
import 'package:cryptography/cryptography.dart';
import 'package:serverpod/serverpod.dart';

import '../../../generated/protocol.dart';
import '../../accounts/auth_user_lock.dart';
import '../../model_connections/domain/virtual_workspace_model_selection.dart';
import '../../objects/object_retained_assets.dart';
import '../../sync/stream/sync_wakeups.dart';
import '../../workspace_state/workspace_table_access.dart';
import '../../workspace_views/workspace_view_store.dart';
import '../../workspaces/domain/workspace_roles.dart';
import '../conversation_event_writer.dart';
import '../domain/conversation_values.dart';
import '../domain/message_bookmark_view_mapper.dart';
import '../engine/a2ui_protocol.dart';
import '../engine/cloud_provider_route.dart';
import '../engine/conversation_host_effects.dart';
import '../engine/workspace_result_privacy.dart';
import '../repositories/conversation_repository.dart' as conversation_repo;

typedef ConversationJobPublisher = Future<void> Function(
  Session session,
  ConversationJob job,
);

typedef _DeletionForkContext = ({
  String rootConversationId,
  int workspaceId,
  String userId,
  String requestId,
  Map<String, String?> frozenForkBoundaries,
  List<String> deletedConversationIds,
});

typedef _ForkMaterializationContext = ({
  Conversation source,
  Conversation fork,
  String actorUserId,
  String requestId,
  DateTime now,
  Transaction transaction,
  String? boundaryOverride,
  bool boundaryWasCaptured,
});

typedef _ForkCopies = ({
  List<ConversationMessage> sourceMessages,
  Map<int, ConversationMessage> targetBySourceId,
  Map<int, int> turnIds,
  Map<int, int> messageIds,
  Map<String, String> stableMessageIds,
  Map<int, Set<String>> detachedToolCallIdsByMessageId,
});

Map<String, dynamic> _tryJsonMap(String source) {
  try {
    final decoded = jsonDecode(source);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
  } on Object {
    return const {};
  }
}

class _BatchDecisionState {
  _BatchDecisionState(this.jobs);

  final List<ConversationJob> jobs;
  final conversations = <String, Conversation>{};
  final turns = <String, ConversationTurn>{};
  final accepted = <String>[];
  final alreadyHandled = <String>[];
  final conflicted = <String>[];
  final acceptedByTurn = <int, List<ConversationToolCall>>{};
  final grantsByTurn = <int, int>{};
  final authorizedTurnIds = <int>{};
}

class ConversationUseCases {
  new(
    this._repository, {
    ConversationJobPublisher? publishConversationJob,
  }) : _publishConversationJob =
           publishConversationJob ?? SyncWakeups.publishConversationJob;

  static const _maxAttachmentsPerTurn = 4;
  static const _maxAttachmentBytesPerTurn = maxAttachmentBytes * 2;
  static const _transientMessageStatuses = {
    ConversationStatuses.queued,
    ConversationStatuses.running,
    ConversationStatuses.awaitingApproval,
    ConversationStatuses.awaitingUserAction,
    ConversationStatuses.cancelRequested,
  };
  static const _transientToolCallStatuses = {
    'pending',
    'needsConfirmation',
    'approved',
    'granted',
    'running',
    'awaitingSubAgents',
  };
  static const _cancelledMessageMetadata = '{"errorCode":"cancelled"}';
  static const _subAgentCancelledMessage = 'Sub-agent cancelled.';
  static const _maxConversationLabelNameLength = 40;
  static const _maxSelectedConversationLabels = 100;
  final conversation_repo.ConversationRepository _repository;
  final ConversationJobPublisher _publishConversationJob;

  Future<ConversationSummary> create(
    Session session, {
    required String userId,
    required CreateConversationRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.create',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: ConversationSummary.fromJson,
    run: (transaction, now) async {
      _requireId(request.requestId);
      _requireId(request.conversationId);
      _validateMetadata(request.title, request.modelId, request.agentId);
      _validateTaskBrief(request.taskBrief);
      final existing = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (existing != null) _fail(ConversationErrorCode.idempotencyConflict);
      await _validateReferences(
        session,
        workspaceId: request.workspaceId,
        modelId: request.modelId,
        agentId: request.agentId,
        parentConversationId: request.parentConversationId,
        transaction: transaction,
      );
      final reasoningConfigJson = await _validatedReasoningConfig(
        session,
        workspaceId: request.workspaceId,
        modelId: request.modelId,
        value: request.reasoningConfigJson,
        transaction: transaction,
      );
      if (request.isPinned) {
        await _ensurePinnedCapacity(
          session,
          workspaceId: request.workspaceId,
          transaction: transaction,
        );
      }
      final summary = _summary(
        await Conversation.db.insertRow(
          session,
          Conversation(
            workspaceId: request.workspaceId,
            stableId: request.conversationId,
            title: request.title.trim(),
            isPinned: request.isPinned,
            toolAccessMode: ConversationToolAccessModeStorage.decode(
              request.toolAccessMode,
            ).storedValue,
            modelId: request.modelId,
            agentId: request.agentId,
            reasoningConfigJson: reasoningConfigJson,
            taskBrief: request.taskBrief,
            parentConversationStableId: request.parentConversationId,
            revision: 1,
            projectionRevision: 1,
            eventSequence: 0,
            executionState: 'idle',
            createdAt: now,
            updatedAt: now,
          ),
          transaction: transaction,
        ),
      );
      return _Mutation(summary, 'created', summary.id);
    },
  );

  Future<ConversationSummary> fork(
    Session session, {
    required String userId,
    required ForkConversationRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.fork',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: ConversationSummary.fromJson,
    run: (transaction, now) async {
      _requireId(request.requestId);
      _requireId(request.sourceConversationId);
      _requireId(request.forkConversationId);
      final source = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.sourceConversationId,
        transaction: transaction,
        lock: true,
      );
      if (source == null) _fail(ConversationErrorCode.notFound);
      await _ensureForkCapacity(
        session,
        workspaceId: request.workspaceId,
        transaction: transaction,
      );
      final existing = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.forkConversationId,
        transaction: transaction,
        lock: true,
      );
      if (existing != null) _fail(ConversationErrorCode.idempotencyConflict);
      final effectiveMessages = await _effectiveMessages(
        session,
        source: source,
        transaction: transaction,
      );
      final sourceMessages = await _durableMessages(
        session,
        messages: effectiveMessages,
        workspaceId: source.workspaceId,
        transaction: transaction,
      );
      final boundary =
          request.throughMessageId ??
          await _automaticForkBoundary(
            session,
            source: source,
            messages: effectiveMessages,
            durableMessages: sourceMessages,
            transaction: transaction,
          );
      if (boundary == null) _fail(ConversationErrorCode.validationFailed);
      if (request.throughMessageId != null &&
          !sourceMessages.any(
            (message) => message.stableId == request.throughMessageId,
          )) {
        _fail(ConversationErrorCode.validationFailed);
      }
      final boundaryIndex = sourceMessages.indexWhere(
        (message) => message.stableId == boundary,
      );
      if (boundaryIndex >= ConversationLimits.maxForkHistoryMessages) {
        _fail(ConversationErrorCode.validationFailed);
      }
      final activeCheckpointId = source.activeCompactionCheckpointId;
      final inheritedCheckpointId =
          activeCheckpointId != null &&
              sourceMessages
                  .take(boundaryIndex + 1)
                  .any((message) => message.stableId == activeCheckpointId)
          ? activeCheckpointId
          : null;
      final title = await _copyConversationTitle(
        session,
        workspaceId: request.workspaceId,
        source: source,
        transaction: transaction,
        suffix: 'Fork',
      );
      final fork = await Conversation.db.insertRow(
        session,
        Conversation(
          workspaceId: request.workspaceId,
          stableId: request.forkConversationId,
          title: title,
          isPinned: false,
          toolAccessMode: (await _repository.effectiveToolAccessMode(
            session,
            conversation: source,
            transaction: transaction,
          )).storedValue,
          modelId: source.modelId,
          agentId: source.agentId,
          reasoningConfigJson: source.reasoningConfigJson,
          taskBrief: source.taskBrief,
          forkSourceConversationId: source.stableId,
          forkSourceTitle: source.title,
          forkThroughMessageId: boundary,
          activeCompactionCheckpointId: inheritedCheckpointId,
          revision: 1,
          projectionRevision: 1,
          eventSequence: 0,
          executionState: 'idle',
          createdAt: now,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      await _copyConversationResources(
        session,
        workspaceId: request.workspaceId,
        source: source,
        fork: fork,
        transaction: transaction,
      );
      final summary = _summary(fork);
      return _Mutation(summary, 'created', summary.id);
    },
  );

  Future<List<ConversationSummary>> list(
    Session session, {
    required String userId,
    required ListConversationsRequest request,
  }) async {
    if (request.limit < 1 || request.limit > 100 || (request.offset ?? 0) < 0) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) async => (await _page(
        session,
        request: request,
        transaction: transaction,
      )).conversations,
    );
  }

  Future<ConversationPage> listPage(
    Session session, {
    required String userId,
    required ListConversationsRequest request,
  }) async {
    if (request.limit < 1 || request.limit > 100 || (request.offset ?? 0) < 0) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) =>
          _page(session, request: request, transaction: transaction),
    );
  }

  Future<List<ConversationLabelSummary>> listLabels(
    Session session, {
    required String userId,
    required ListConversationLabelsRequest request,
  }) => _withActiveWorkspaceRead(
    session,
    workspaceId: request.workspaceId,
    userId: userId,
    read: (transaction) async {
      final labels = await ConversationLabel.db.find(
        session,
        where: (table) => table.workspaceId.equals(request.workspaceId),
        orderBy: (table) => table.normalizedName,
        transaction: transaction,
      );
      return labels.map(_labelSummary).toList();
    },
  );

  Future<ConversationLabelSummary> createLabel(
    Session session, {
    required String userId,
    required CreateConversationLabelRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.createLabel',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: ConversationLabelSummary.fromJson,
    run: (transaction, now) async {
      _requireId(request.requestId);
      _requireId(request.labelId);
      final name = _normalizedConversationLabelName(request.name);
      final normalizedName = name.toLowerCase();
      final existing = await ConversationLabel.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.normalizedName.equals(normalizedName),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (existing != null) _fail(ConversationErrorCode.validationFailed);
      final existingId = await ConversationLabel.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.stableId.equals(request.labelId),
        transaction: transaction,
      );
      if (existingId != null) _fail(ConversationErrorCode.idempotencyConflict);
      final label = await ConversationLabel.db.insertRow(
        session,
        ConversationLabel(
          workspaceId: request.workspaceId,
          stableId: request.labelId,
          name: name,
          normalizedName: normalizedName,
          createdAt: now,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final summary = _labelSummary(label);
      return _Mutation(summary, 'labelCreated', summary.id);
    },
  );

  Future<ConversationLabelSummary> renameLabel(
    Session session, {
    required String userId,
    required RenameConversationLabelRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.renameLabel',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: ConversationLabelSummary.fromJson,
    run: (transaction, now) async {
      _requireId(request.requestId);
      _requireId(request.labelId);
      final label = await ConversationLabel.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.stableId.equals(request.labelId),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (label == null) _fail(ConversationErrorCode.notFound);
      final name = _normalizedConversationLabelName(request.name);
      final normalizedName = name.toLowerCase();
      final duplicate = await ConversationLabel.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.normalizedName.equals(normalizedName) &
            table.id.notEquals(label.id!),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (duplicate != null) _fail(ConversationErrorCode.validationFailed);
      final updated = await ConversationLabel.db.updateRow(
        session,
        label.copyWith(
          name: name,
          normalizedName: normalizedName,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final summary = _labelSummary(updated);
      return _Mutation(summary, 'labelRenamed', summary.id);
    },
  );

  Future<void> deleteLabel(
    Session session, {
    required String userId,
    required DeleteConversationLabelRequest request,
  }) async {
    await _mutate<void>(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.deleteLabel',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: (_) {},
      run: (transaction, _) async {
        _requireId(request.requestId);
        _requireId(request.labelId);
        final label = await ConversationLabel.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.stableId.equals(request.labelId),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (label == null) _fail(ConversationErrorCode.notFound);
        await ConversationLabel.db.deleteRow(
          session,
          label,
          transaction: transaction,
        );
        return _Mutation<void>(null, 'labelDeleted', request.labelId);
      },
    );
  }

  Future<void> setConversationLabels(
    Session session, {
    required String userId,
    required SetConversationLabelsRequest request,
  }) async {
    await _mutate<void>(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.setLabels',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: (_) {},
      run: (transaction, _) async {
        _requireId(request.requestId);
        _requireId(request.conversationId);
        final labelIds = request.labelIds.toSet();
        if (labelIds.length > _maxSelectedConversationLabels) {
          _fail(ConversationErrorCode.validationFailed);
        }
        final conversation = await _repository.findConversationByStableId(
          session,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
          transaction: transaction,
          lock: true,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);
        final labels = labelIds.isEmpty
            ? const <ConversationLabel>[]
            : await ConversationLabel.db.find(
                session,
                where: (table) =>
                    table.workspaceId.equals(request.workspaceId) &
                    table.stableId.inSet(labelIds),
                transaction: transaction,
                lockMode: LockMode.forUpdate,
              );
        if (labels.length != labelIds.length) {
          _fail(ConversationErrorCode.notFound);
        }
        await ConversationLabelAssignment.db.deleteWhere(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.conversationId.equals(conversation.id!),
          transaction: transaction,
        );
        for (final label in labels) {
          await ConversationLabelAssignment.db.insertRow(
            session,
            ConversationLabelAssignment(
              workspaceId: request.workspaceId,
              labelId: label.id!,
              conversationId: conversation.id!,
              createdAt: DateTime.now().toUtc(),
            ),
            transaction: transaction,
          );
        }
        return _Mutation<void>(
          null,
          'labelsUpdated',
          request.conversationId,
          affectedConversationIds: [request.conversationId],
        );
      },
    );
  }

  Future<ConversationSummary> get(
    Session session, {
    required String userId,
    required GetConversationRequest request,
  }) async {
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) async => _summary(
        await _requireConversation(
          session,
          request.workspaceId,
          request.conversationId,
          transaction: transaction,
        ),
      ),
    );
  }

  Future<List<ConversationMessageView>> listMessages(
    Session session, {
    required String userId,
    required ListConversationMessagesRequest request,
  }) async {
    if (request.limit < 1 || request.limit > 500) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) => _listMessages(
        session,
        request,
        userId: userId,
        transaction: transaction,
      ),
    );
  }

  Future<List<ConversationMessageView>> _listMessages(
    Session session,
    ListConversationMessagesRequest request, {
    required Transaction transaction,
    required String userId,
  }) async {
    final conversation = await _requireConversation(
      session,
      request.workspaceId,
      request.conversationId,
      transaction: transaction,
    );
    final allMessages = await _effectiveMessages(
      session,
      source: conversation,
      transaction: transaction,
    );
    final targetMessageId = request.messageId;
    final messages = targetMessageId == null
        ? allMessages.length <= request.limit
              ? allMessages
              : allMessages.skip(allMessages.length - request.limit).toList()
        : _messagesThroughTarget(allMessages, targetMessageId, request.limit);
    final sourceConversationIds = messages
        .map((message) => message.conversationId)
        .toSet();
    final sourceConversations = await Conversation.db.find(
      session,
      where: (table) => table.id.inSet(sourceConversationIds),
      transaction: transaction,
    );
    final sourceConversationsById = {
      for (final source in sourceConversations) source.id!: source,
    };
    final detachedToolCallIdsByMessageId = await _repository
        .listBackgroundWorkToolCallIdsByMessageId(
          session,
          workspaceId: request.workspaceId,
          messages: messages.where(
            (message) => message.conversationId != conversation.id,
          ),
          transaction: transaction,
        );
    final turnIds = messages.map((message) => message.turnId).whereType<int>();
    final turns = {
      for (final turn in await _repository.listTurns(
        session,
        workspaceId: request.workspaceId,
        turnIds: turnIds,
        transaction: transaction,
      ))
        turn.id!: turn,
    };
    final calls = <int, List<ConversationToolCall>>{};
    final messageIds = messages
        .map((message) => message.id)
        .whereType<int>()
        .toSet();
    for (final call in await _repository.listToolCallsByTurnIds(
      session,
      workspaceId: request.workspaceId,
      turnIds: turns.keys,
      transaction: transaction,
    )) {
      if (!messageIds.contains(call.messageId) ||
          detachedToolCallIdsByMessageId[call.messageId]?.contains(
                call.stableId,
              ) ==
              true) {
        continue;
      }
      final messageId = call.messageId;
      (calls[messageId] ??= []).add(call);
    }
    final targets = await _visibleTableTargets(
      session,
      calls.values.expand((calls) => calls),
      userId,
      transaction,
    );
    return messages.reversed.map((message) {
      final turn = turns[message.turnId];
      return ConversationMessageView(
        id: message.stableId,
        conversationId: conversation.stableId,
        sourceConversationId:
            sourceConversationsById[message.conversationId]?.stableId,
        sourceMessageId: message.stableId,
        turnId: turn?.requestId,
        turnRevision: turn?.revision,
        role: message.role,
        kind: message.kind,
        status: message.status,
        content: message.content,
        isForkReference: message.conversationId != conversation.id,
        metadataJson: cloudA2uiMetadataForClient(
          conversation_repo.forkSafeConversationMetadataJson(
            message.metadataJson,
            detachedToolCallIdsByMessageId[message.id] ?? const {},
          ),
          cloudA2uiComponentsForClient(
            request.a2uiSupportedComponents,
            isChildConversation:
                conversation.parentConversationStableId != null,
          ),
        ),
        toolCalls: [
          for (final call in calls[message.id] ?? const [])
            _toolCallView(call, turn!, messages, targets[call.stableId]),
        ],
        revision: message.revision,
        createdAt: message.createdAt,
        updatedAt: message.updatedAt,
      );
    }).toList();
  }

  List<ConversationMessage> _messagesThroughTarget(
    List<ConversationMessage> messages,
    String targetMessageId,
    int limit,
  ) {
    final targetIndex = messages.indexWhere(
      (message) => message.stableId == targetMessageId,
    );
    if (targetIndex < 0) _fail(ConversationErrorCode.notFound);
    final start = targetIndex < limit ? 0 : targetIndex - limit + 1;

    return messages.sublist(start, targetIndex + 1);
  }

  Future<List<ConversationMessageSearchResult>> searchMessages(
    Session session, {
    required String userId,
    required SearchConversationMessagesRequest request,
  }) async {
    final query = request.query.trim();
    if (query.isEmpty ||
        query.length > 256 ||
        request.limit < 1 ||
        request.limit > 50 ||
        request.offset < 0 ||
        request.offset > 10000) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) => _repository.searchMessages(
        session,
        workspaceId: request.workspaceId,
        query: query,
        limit: request.limit,
        offset: request.offset,
        transaction: transaction,
      ),
    );
  }

  Future<ConversationSummary> update(
    Session session, {
    required String userId,
    required UpdateConversationRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.update',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: ConversationSummary.fromJson,
    run: (transaction, now) async {
      _requireId(request.requestId);
      _validateMetadata(
        request.title,
        request.modelId,
        request.agentId,
        allowNullTitle: true,
      );
      _validateTaskBrief(request.taskBrief);
      if (request.clearTaskBrief && request.taskBrief != null) {
        _fail(ConversationErrorCode.validationFailed);
      }
      await _requireMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      if (conversation.revision != request.expectedRevision) {
        _fail(ConversationErrorCode.staleRevision);
      }
      await _validateReferences(
        session,
        workspaceId: request.workspaceId,
        modelId: request.clearModel ? null : request.modelId,
        agentId: request.clearAgent ? null : request.agentId,
        parentConversationId: request.clearParent
            ? null
            : request.parentConversationId,
        transaction: transaction,
      );
      final requestedReasoningConfigJson = request.clearReasoningConfig
          ? null
          : request.reasoningConfigJson ?? conversation.reasoningConfigJson;
      final mustValidateReasoning =
          requestedReasoningConfigJson != null &&
          (request.reasoningConfigJson != null ||
              request.modelId != null ||
              request.clearModel);
      final reasoningConfigJson = mustValidateReasoning
          ? await _validatedReasoningConfig(
              session,
              workspaceId: request.workspaceId,
              modelId: request.clearModel
                  ? null
                  : request.modelId ?? conversation.modelId,
              value: requestedReasoningConfigJson,
              transaction: transaction,
            )
          : requestedReasoningConfigJson;
      if (request.isPinned == true && !conversation.isPinned) {
        await _ensurePinnedCapacity(
          session,
          workspaceId: request.workspaceId,
          transaction: transaction,
        );
      }
      final updated = await Conversation.db.updateRow(
        session,
        conversation.copyWith(
          title: request.title?.trim() ?? conversation.title,
          isPinned: request.isPinned ?? conversation.isPinned,
          toolAccessMode: ConversationToolAccessModeStorage.decode(
            request.toolAccessMode ?? conversation.toolAccessMode,
          ).storedValue,
          modelId: request.clearModel
              ? null
              : request.modelId ?? conversation.modelId,
          agentId: request.clearAgent
              ? null
              : request.agentId ?? conversation.agentId,
          reasoningConfigJson: reasoningConfigJson,
          taskBrief: request.clearTaskBrief
              ? null
              : request.taskBrief ?? conversation.taskBrief,
          parentConversationStableId: request.clearParent
              ? null
              : request.parentConversationId ??
                    conversation.parentConversationStableId,
          revision: conversation.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final summary = _summary(updated);
      return _Mutation(summary, 'updated', summary.id);
    },
  );

  Future<void> delete(
    Session session, {
    required String userId,
    required DeleteConversationRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.delete',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: (_) {},
    run: (transaction, now) async {
      _requireId(request.requestId);
      await _requireMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      if (conversation.revision != request.expectedRevision) {
        _fail(ConversationErrorCode.staleRevision);
      }
      final hiddenDescendants = await _lockHiddenDescendants(
        session,
        root: conversation,
        transaction: transaction,
      );
      final frozenForkBoundaries = await _captureForkBoundariesForDelete(
        session,
        source: conversation,
        transaction: transaction,
      );
      final deletedConversationIds = <String>[
        conversation.stableId,
        ...hiddenDescendants.map((child) => child.stableId),
      ];
      await _cancelDeletionConversations(
        session,
        conversations: [conversation, ...hiddenDescendants],
        now: now,
        transaction: transaction,
      );
      await _materializeDeletionForks(
        session,
        context: (
          rootConversationId: conversation.stableId,
          workspaceId: request.workspaceId,
          userId: userId,
          requestId: request.requestId,
          frozenForkBoundaries: frozenForkBoundaries,
          deletedConversationIds: deletedConversationIds,
        ),
        now: now,
        transaction: transaction,
      );
      await _purgeDeletionConversations(
        session,
        root: conversation,
        hiddenDescendants: hiddenDescendants,
        transaction: transaction,
      );
      return _Mutation<void>(
        null,
        'deleted',
        request.conversationId,
        affectedConversationIds: deletedConversationIds,
      );
    },
  );

  Future<void> _cancelDeletionConversations(
    Session session, {
    required Iterable<Conversation> conversations,
    required DateTime now,
    required Transaction transaction,
  }) async {
    for (final conversation in conversations) {
      await _cancelForDeletion(
        session,
        conversation: conversation,
        now: now,
        transaction: transaction,
      );
    }
  }

  Future<void> _materializeDeletionForks(
    Session session, {
    required _DeletionForkContext context,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final pendingSources = <String>[context.rootConversationId];
    final boundaryMaps = <String, Map<String, String>>{};
    while (pendingSources.isNotEmpty) {
      final sourceId = pendingSources.removeAt(0);
      final forks = await Conversation.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(context.workspaceId) &
            table.forkSourceConversationId.equals(sourceId) &
            table.forkMaterializedAt.equals(null) &
            table.deletedAt.equals(null),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      for (final fork in forks) {
        await _materializeDeletionFork(
          session,
          context: context,
          sourceId: sourceId,
          boundaryMaps: boundaryMaps,
          fork: fork,
          now: now,
          transaction: transaction,
        );
        pendingSources.add(fork.stableId);
      }
    }
  }

  Future<void> _materializeDeletionFork(
    Session session, {
    required _DeletionForkContext context,
    required String sourceId,
    required Map<String, Map<String, String>> boundaryMaps,
    required Conversation fork,
    required DateTime now,
    required Transaction transaction,
  }) async {
    await _cancelForDeletion(
      session,
      conversation: fork,
      now: now,
      transaction: transaction,
    );
    final canceledFork = await Conversation.db.findById(
      session,
      fork.id!,
      transaction: transaction,
    );
    if (canceledFork == null) _fail(ConversationErrorCode.notFound);
    final hasCapturedBoundary = context.frozenForkBoundaries.containsKey(
      fork.stableId,
    );
    final boundary = hasCapturedBoundary
        ? context.frozenForkBoundaries[fork.stableId]
        : fork.forkThroughMessageId;
    final mappedBoundary = boundary == null
        ? null
        : boundaryMaps[sourceId]?[boundary];
    final forkToMaterialize = mappedBoundary == null
        ? canceledFork
        : canceledFork.copyWith(forkThroughMessageId: mappedBoundary);
    if (mappedBoundary != null) {
      await Conversation.db.updateRow(
        session,
        forkToMaterialize,
        transaction: transaction,
      );
    }
    final source = await _repository.findConversationByStableId(
      session,
      workspaceId: context.workspaceId,
      conversationId: sourceId,
      transaction: transaction,
      lock: true,
    );
    if (source == null) _fail(ConversationErrorCode.notFound);
    boundaryMaps[fork.stableId] = await _materializeFork(
      session,
      context: (
        source: source,
        fork: forkToMaterialize,
        actorUserId: context.userId,
        requestId: context.requestId,
        now: now,
        transaction: transaction,
        boundaryOverride: mappedBoundary ?? boundary,
        boundaryWasCaptured: hasCapturedBoundary,
      ),
    );
    context.deletedConversationIds.add(fork.stableId);
  }

  Future<void> _purgeDeletionConversations(
    Session session, {
    required Conversation root,
    required List<Conversation> hiddenDescendants,
    required Transaction transaction,
  }) async {
    for (final child in hiddenDescendants.reversed) {
      await _purgeConversation(
        session,
        conversation: child,
        transaction: transaction,
      );
    }
    await _purgeConversation(
      session,
      conversation: root,
      transaction: transaction,
    );
  }

  Future<StartTurnResult> startTurn(
    Session session, {
    required String userId,
    required StartTurnRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.clientMessageId);
    final content = request.content.trim();
    if ((content.isEmpty && request.attachmentIds.isEmpty) ||
        content.length > 100000 ||
        request.attachmentIds.length > _maxAttachmentsPerTurn) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final requestHash = jsonEncode({
      'conversationId': request.conversationId,
      'expectedRevision': request.expectedConversationRevision,
      'clientMessageId': request.clientMessageId,
      'content': content,
      'attachmentIds': request.attachmentIds,
      'modelSelectionId': request.modelSelectionId,
      'agentId': request.agentId,
      if (request.languageCode != null) 'languageCode': request.languageCode,
    });
    final attachmentIds = request.attachmentIds.map(_parseObjectId).toSet();
    final contentDigest = base64UrlEncode(
      (await Sha256().hash(utf8.encode(content))).bytes,
    );
    final sortedAttachmentIds = attachmentIds.toList()..sort();
    final result = await _mutate(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.startTurn',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: StartTurnResult.fromJson,
      run: (transaction, now) async {
        final duplicate = await _repository.findTurnByRequest(
          session,
          workspaceId: request.workspaceId,
          requestId: request.requestId,
          transaction: transaction,
        );
        if (duplicate != null) {
          if (duplicate.requestHash != requestHash) {
            _fail(ConversationErrorCode.idempotencyConflict);
          }
          final replay = await _startResult(session, duplicate);
          return _Mutation(
            replay,
            'turnStarted',
            request.conversationId,
            recordWorkspaceMutation: false,
          );
        }
        final conversation = await _repository.findConversationByStableId(
          session,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
          transaction: transaction,
          lock: true,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);

        final existingMessage = await _repository.findMessageByStableId(
          session,
          workspaceId: request.workspaceId,
          messageId: request.clientMessageId,
          transaction: transaction,
        );
        if (existingMessage != null) {
          if (existingMessage.conversationId != conversation.id ||
              existingMessage.role != 'user' ||
              existingMessage.turnId == null) {
            _fail(ConversationErrorCode.idempotencyConflict);
          }
          final existingTurn = await _repository.findTurnByUserMessage(
            session,
            workspaceId: request.workspaceId,
            userMessageId: existingMessage.id!,
            transaction: transaction,
          );
          if (existingTurn == null ||
              existingTurn.id != existingMessage.turnId ||
              existingTurn.initiatorUserId != userId ||
              existingTurn.requestHash != requestHash) {
            _fail(ConversationErrorCode.idempotencyConflict);
          }
          final replay = await _startResult(session, existingTurn);
          return _Mutation(
            replay,
            'turnStarted',
            request.conversationId,
            recordWorkspaceMutation: false,
          );
        }
        if (conversation.revision != request.expectedConversationRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        await _validateStartTurnReferences(
          session,
          workspaceId: request.workspaceId,
          modelSelectionId: request.modelSelectionId,
          agentId: request.agentId,
          transaction: transaction,
        );
        if (await _repository.hasActiveMutation(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          transaction: transaction,
        )) {
          _fail(ConversationErrorCode.turnConflict);
        }
        if ((await _repository.listPendingMessages(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          transaction: transaction,
        )).isNotEmpty) {
          _fail(ConversationErrorCode.turnConflict);
        }
        final attachmentBytes = await _repository.attachmentBytes(
          session,
          workspaceId: request.workspaceId,
          actorUserId: userId,
          objectIds: attachmentIds,
          transaction: transaction,
        );
        if (attachmentBytes == null ||
            attachmentBytes > _maxAttachmentBytesPerTurn) {
          _fail(ConversationErrorCode.validationFailed);
        }
        final started = await _repository.insertTurn(
          session,
          conversation: conversation,
          actorUserId: userId,
          request: request.copyWith(content: content),
          attachmentIds: attachmentIds.toList(),
          requestHash: requestHash,
          now: now,
          transaction: transaction,
        );
        final eventSequence = conversation.eventSequence + 1;
        await Conversation.db.updateRow(
          session,
          conversation.copyWith(
            revision: conversation.revision + 1,
            projectionRevision: conversation.projectionRevision + 1,
            eventSequence: eventSequence,
            updatedAt: now,
          ),
          transaction: transaction,
        );
        await ConversationEvent.db.insertRow(
          session,
          ConversationEvent(
            workspaceId: request.workspaceId,
            conversationId: conversation.id!,
            sequence: eventSequence,
            eventId: 'user-message:${request.clientMessageId}',
            actorUserId: userId,
            requestId: request.requestId,
            kind: ConversationEventType.messageQueued,
            payloadJson: jsonEncode({
              'messageId': request.clientMessageId,
              'contentDigest': contentDigest,
              'attachmentIds': sortedAttachmentIds,
            }),
            createdAt: now,
          ),
          transaction: transaction,
        );
        return _Mutation(
          started,
          'turnStarted',
          request.conversationId,
          affectedConversationIds: [request.conversationId],
        );
      },
    );
    if (result.turnId != request.requestId) {
      session.log(
        'Conversation turn replayed: workspace=${request.workspaceId}, '
        'conversation=${request.conversationId}, turn=${result.turnId}.',
      );
      return result;
    }
    session.log(
      'Conversation turn queued: workspace=${request.workspaceId}, '
      'conversation=${request.conversationId}, turn=${result.turnId}.',
    );
    await SyncWakeups.publishWorkspace(session, request.workspaceId);
    final job = await ConversationJob.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.requestId.equals(result.turnId),
    );
    if (job != null) await _publishConversationJob(session, job);
    return result;
  }

  Future<ConversationMutationResult> continueTurn(
    Session session, {
    required String userId,
    required ContinueTurnRequest request,
  }) async {
    _requireId(request.requestId);
    final requestHash = jsonEncode({
      'conversationId': request.conversationId,
      'expectedRevision': request.expectedConversationRevision,
      'providerGrantId': ?request.providerGrantId,
      if (request.languageCode != null) 'languageCode': request.languageCode,
    });
    final result = await _mutate(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.continueTurn',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: ConversationMutationResult.fromJson,
      run: (transaction, now) async {
        final duplicate = await _repository.findTurnByRequest(
          session,
          workspaceId: request.workspaceId,
          requestId: request.requestId,
          transaction: transaction,
        );
        if (duplicate != null) {
          if (duplicate.requestHash != requestHash) {
            _fail(ConversationErrorCode.idempotencyConflict);
          }
          final replay = await _mutationResult(session, duplicate);
          return _Mutation(replay, 'turnContinued', request.conversationId);
        }
        final conversation = await _repository.findConversationByStableId(
          session,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
          transaction: transaction,
          lock: true,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);
        if (conversation.revision != request.expectedConversationRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final grantId = request.providerGrantId;
        if (grantId != null) {
          await _requireProviderGrant(
            session,
            grantId,
            conversation,
            userId,
            transaction,
          );
        }
        await _validateStartTurnReferences(
          session,
          workspaceId: request.workspaceId,
          modelSelectionId: conversation.modelId,
          agentId: conversation.agentId,
          transaction: transaction,
        );
        if (await _repository.hasActiveMutation(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          transaction: transaction,
        )) {
          _fail(ConversationErrorCode.turnConflict);
        }
        final turn = await _repository.insertContinuationTurn(
          session,
          conversation: conversation,
          actorUserId: userId,
          request: request,
          requestHash: requestHash,
          now: now,
          transaction: transaction,
        );
        final mutation = await _mutationResult(session, turn);
        return _Mutation(mutation, 'turnContinued', request.conversationId);
      },
    );
    session.log(
      'Conversation continuation queued: workspace=${request.workspaceId}, '
      'conversation=${request.conversationId}, turn=${result.turnId}.',
    );
    await SyncWakeups.publishWorkspace(session, request.workspaceId);
    final job = await ConversationJob.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.requestId.equals(result.turnId),
    );
    if (job != null) await _publishConversationJob(session, job);
    return result;
  }

  /// Starts one turn for the oldest pending message after a turn completes.
  Future<bool> continueOldestQueuedMessage(
    Session session, {
    required String userId,
    required int workspaceId,
    required String conversationId,
  }) async {
    while (true) {
      final queued = await session.db.transaction((transaction) async {
        final conversation = await _repository.findConversationByStableId(
          session,
          workspaceId: workspaceId,
          conversationId: conversationId,
          transaction: transaction,
          lock: true,
        );
        if (conversation == null ||
            conversation.activeExecutionId != null ||
            await _repository.hasActiveMutation(
              session,
              workspaceId: workspaceId,
              conversationId: conversation.id!,
              transaction: transaction,
            )) {
          return null;
        }
        final pending = await _repository.listPendingMessages(
          session,
          workspaceId: workspaceId,
          conversationId: conversation.id!,
          transaction: transaction,
        );
        if (pending.isEmpty) return null;
        final recentEvents = await ConversationEvent.db.find(
          session,
          where: (table) =>
              table.workspaceId.equals(workspaceId) &
              table.conversationId.equals(conversation.id!) &
              table.kind.inSet({
                ConversationEventType.executionStarted,
                ConversationEventType.executionStopped,
                ConversationEventType.executionCompleted,
                ConversationEventType.executionFailed,
              }),
          orderBy: (table) => table.sequence.desc(),
          limit: 1,
          transaction: transaction,
        );
        if (recentEvents.firstOrNull?.kind ==
            ConversationEventType.executionStopped) {
          return null;
        }
        if (conversation.executionState != 'idle' &&
            conversation.executionState != ConversationStatuses.failed &&
            conversation.executionState !=
                ConversationStatuses.awaitingUserAction) {
          return null;
        }
        final message = pending.first;
        var queuedEvent = await ConversationEvent.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(workspaceId) &
              table.conversationId.equals(conversation.id!) &
              table.eventId.equals('user-message:${message.stableId}') &
              table.kind.equals(ConversationEventType.messageQueued),
          transaction: transaction,
        );
        const backgroundWorkMessagePrefix = 'background_work:';
        if (queuedEvent == null &&
            message.stableId.startsWith(backgroundWorkMessagePrefix)) {
          final workId = message.stableId.substring(
            backgroundWorkMessagePrefix.length,
          );
          if (workId.isNotEmpty) {
            queuedEvent = await ConversationEvent.db.findFirstRow(
              session,
              where: (table) =>
                  table.workspaceId.equals(workspaceId) &
                  table.conversationId.equals(conversation.id!) &
                  table.eventId.equals('background-work-completion:$workId') &
                  table.kind.equals(
                    ConversationEventType.backgroundWorkCompleted,
                  ),
              transaction: transaction,
            );
          }
        }
        final queuedLanguageCode = _tryJsonMap(
          queuedEvent?.payloadJson ?? '',
        )['languageCode'];
        final languageCode = queuedLanguageCode is String
            ? queuedLanguageCode.trim()
            : '';
        return (
          conversation: conversation,
          message: message,
          languageCode: languageCode.isEmpty ? 'en' : languageCode,
        );
      });
      if (queued == null) return false;

      try {
        await continueConversation(
          session,
          userId: userId,
          request: ContinueConversationRequest(
            workspaceId: workspaceId,
            requestId: 'queued:${queued.message.stableId}',
            conversationId: conversationId,
            expectedProjectionRevision: queued.conversation.projectionRevision,
            a2uiSupportedComponents: const [],
            languageCode: queued.languageCode,
          ),
        );
        return true;
      } on ConversationException catch (error) {
        if (error.code == ConversationErrorCode.staleRevision) continue;
        if (error.code == ConversationErrorCode.turnConflict) return false;
        rethrow;
      }
    }
  }

  Future<String?> _languageCodeForTurn(
    Session session, {
    required int workspaceId,
    required int turnId,
    required Transaction transaction,
  }) async {
    final jobs = await ConversationJob.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.turnId.equals(turnId) &
          table.kind.equals(ConversationJobKinds.turn),
      orderBy: (table) => table.id.desc(),
      limit: 1,
      transaction: transaction,
    );
    return conversation_repo.conversationLanguageCodeForJob(
      jobs.firstOrNull?.payloadJson,
    );
  }

  Future<TurnSnapshot> getTurn(
    Session session, {
    required String userId,
    required GetTurnRequest request,
  }) async {
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) async {
        final turn = await _repository.findTurnByStableId(
          session,
          workspaceId: request.workspaceId,
          turnId: request.turnId,
          transaction: transaction,
        );
        if (turn == null) _fail(ConversationErrorCode.notFound);
        final messages = await _repository.listMessages(
          session,
          turn: turn,
          transaction: transaction,
        );
        final conversation = await _repository.findConversation(
          session,
          workspaceId: request.workspaceId,
          conversationId: turn.conversationId,
          transaction: transaction,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);
        final toolCalls = await _repository.listToolCalls(
          session,
          turn: turn,
          transaction: transaction,
        );
        final targets = await _visibleTableTargets(
          session,
          toolCalls,
          userId,
          transaction,
        );
        return TurnSnapshot(
          turn: _turnView(turn, conversation.stableId, messages),
          messages: messages
              .map(
                (message) => _messageView(
                  message,
                  conversation.stableId,
                  turn.requestId,
                  a2uiSupportedComponents: cloudA2uiComponentsForClient(
                    request.a2uiSupportedComponents,
                    isChildConversation:
                        conversation.parentConversationStableId != null,
                  ),
                ),
              )
              .toList(),
          toolCalls: toolCalls
              .map(
                (call) =>
                    _toolCallView(call, turn, messages, targets[call.stableId]),
              )
              .toList(),
          terminal: ConversationStatuses.isTerminal(turn.status),
        );
      },
    );
  }

  Future<ConversationSnapshot> getConversationSnapshot(
    Session session, {
    required String userId,
    required GetConversationRequest request,
  }) async {
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) => _getConversationSnapshot(
        session,
        request,
        userId: userId,
        transaction: transaction,
      ),
    );
  }

  Future<ConversationSnapshot> _getConversationSnapshot(
    Session session,
    GetConversationRequest request, {
    required Transaction transaction,
    required String userId,
  }) async {
    final conversation = await _requireConversation(
      session,
      request.workspaceId,
      request.conversationId,
      transaction: transaction,
    );
    final messages = await _listMessages(
      session,
      ListConversationMessagesRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        limit: 500,
      ),
      transaction: transaction,
      userId: userId,
    );
    final pendingStoredMessages = await _repository.listConversationMessages(
      session,
      workspaceId: request.workspaceId,
      conversationId: conversation.id!,
      limit: 500,
      transaction: transaction,
    );
    final messageViews = {for (final message in messages) message.id: message};
    final pendingMessages =
        pendingStoredMessages
            .where((message) => message.pendingOrder != null)
            .toList()
          ..sort(
            (left, right) => left.pendingOrder!.compareTo(right.pendingOrder!),
          );
    final execution = conversation.activeExecutionId == null
        ? null
        : await ConversationExecution.db.findById(
            session,
            conversation.activeExecutionId!,
            transaction: transaction,
          );
    final assistant = execution?.assistantMessageId == null
        ? null
        : await ConversationMessage.db.findById(
            session,
            execution!.assistantMessageId!,
            transaction: transaction,
          );
    final effectiveMessages = await _effectiveMessages(
      session,
      source: conversation,
      transaction: transaction,
    );
    final turns = {
      for (final turn in await _repository.listTurns(
        session,
        workspaceId: request.workspaceId,
        turnIds: effectiveMessages
            .map((message) => message.turnId)
            .whereType<int>(),
        transaction: transaction,
      ))
        turn.id!: turn,
    };
    final detachedToolCallIdsByMessageId = await _repository
        .listBackgroundWorkToolCallIdsByMessageId(
          session,
          workspaceId: request.workspaceId,
          messages: effectiveMessages.where(
            (message) => message.conversationId != conversation.id,
          ),
          transaction: transaction,
        );
    final toolCalls = await _repository.listToolCallsByTurnIds(
      session,
      workspaceId: request.workspaceId,
      turnIds: turns.keys,
      transaction: transaction,
    );
    final targets = await _visibleTableTargets(
      session,
      toolCalls,
      userId,
      transaction,
    );
    final effectiveMessageIds = effectiveMessages
        .map((message) => message.id)
        .toSet();
    return ConversationSnapshot(
      conversation: ConversationProjectionView(
        id: conversation.stableId,
        workspaceId: conversation.workspaceId,
        executionState: conversation.executionState,
        projectionRevision: conversation.projectionRevision,
        sequence: conversation.eventSequence,
        toolAccessMode: conversation.toolAccessMode,
        modelId: conversation.modelId,
        agentId: conversation.agentId,
        forkSourceConversationId: conversation.forkSourceConversationId,
        forkSourceTitle: conversation.forkSourceTitle,
        forkThroughMessageId: conversation.forkThroughMessageId,
        forkMaterializedAt: conversation.forkMaterializedAt,
        activeExecutionId: execution?.stableId,
        activeCompactionCheckpointId: conversation.activeCompactionCheckpointId,
        updatedAt: conversation.updatedAt,
      ),
      messages: messages,
      pendingMessages: [
        for (final message in pendingMessages)
          if (messageViews.containsKey(message.stableId))
            messageViews[message.stableId]!,
      ],
      activeExecution: execution == null
          ? null
          : ConversationExecutionView(
              id: execution.stableId,
              status: execution.status,
              attempt: execution.attempt,
              claimedMessageIds: List<String>.from(
                jsonDecode(execution.claimedMessageIdsJson) as List,
              ),
              assistantMessageId: assistant?.stableId,
              createdByUserId: execution.createdByUserId,
              createdAt: execution.createdAt,
              updatedAt: execution.updatedAt,
              terminalAt: execution.terminalAt,
            ),
      toolCalls: [
        for (final toolCall in toolCalls)
          if (effectiveMessageIds.contains(toolCall.messageId))
            if (detachedToolCallIdsByMessageId[toolCall.messageId]?.contains(
                  toolCall.stableId,
                ) !=
                true)
              if (turns[toolCall.turnId] case final turn?)
                _toolCallView(
                  toolCall,
                  turn,
                  effectiveMessages,
                  targets[toolCall.stableId],
                ),
      ],
      sequence: conversation.eventSequence,
    );
  }

  Future<BackgroundWorkView> detachToolCall(
    Session session, {
    required String userId,
    required DetachToolCallRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    _requireId(request.toolCallId);
    return session.db.transaction((transaction) async {
      await _lockActorWorkspaceMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      final call = await ConversationToolCall.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.conversationId.equals(conversation.id) &
            table.stableId.equals(request.toolCallId),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (call == null) _fail(ConversationErrorCode.notFound);
      final existingStableId = call.backgroundWorkStableId;
      if (existingStableId != null) {
        final existing = await BackgroundWorkRecord.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.conversationId.equals(conversation.id) &
              table.conversationToolCallId.equals(call.id),
          transaction: transaction,
        );
        if (existing == null || existing.stableId != existingStableId) {
          _fail(ConversationErrorCode.turnConflict);
        }
        return _backgroundWorkView(
          existing,
          conversation: conversation,
          childConversationId: call.childConversationStableId,
          originatingMessageId: existing.originatingMessageId == null
              ? null
              : (await ConversationMessage.db.findById(
                  session,
                  existing.originatingMessageId!,
                  transaction: transaction,
                ))?.stableId,
        );
      }
      final turn = await ConversationTurn.db.findById(
        session,
        call.turnId,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (turn == null ||
          turn.cancellationRequestedAt != null ||
          ConversationStatuses.isTerminal(turn.status)) {
        _fail(ConversationErrorCode.turnConflict);
      }
      final canDetachAwaitingSubAgent =
          call.status == 'awaitingSubAgents' &&
          call.childConversationStableId != null;
      if (!call.backgroundEligible ||
          (call.status != 'running' && !canDetachAwaitingSubAgent)) {
        _fail(ConversationErrorCode.turnConflict);
      }
      await _repository.lockBackgroundWorkCapacity(
        session,
        transaction: transaction,
      );
      final activeBackgroundWork = await _repository.countActiveBackgroundWork(
        session,
        transaction: transaction,
      );
      if (activeBackgroundWork >=
          ConversationLimits.maxConcurrentDetachedWork) {
        _fail(ConversationErrorCode.turnConflict);
      }
      final now = DateTime.now().toUtc();
      final stableId = const Uuid().v7();
      final work = await BackgroundWorkRecord.db.insertRow(
        session,
        BackgroundWorkRecord(
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          conversationToolCallId: call.id!,
          originatingMessageId: call.messageId,
          stableId: stableId,
          toolCallId: call.stableId,
          toolKind:
              const AgentToolNameResolver().resolve(call.name)?.kind.name ??
              'unknown',
          runtimeServerId: session.serverpod.serverId,
          status: 'running',
          createdAt: now,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final priorResult = call.resultJson == null
          ? const <String, dynamic>{}
          : _tryJsonMap(call.resultJson!);
      final children = priorResult['children'];
      final acknowledgement = jsonEncode({
        'status': 'running_in_background',
        'work_id': stableId,
        'childConversationId': ?call.childConversationStableId,
        'children': ?children,
      });
      await ConversationToolCall.db.updateRow(
        session,
        call.copyWith(
          status: 'runningInBackground',
          resultJson: acknowledgement,
          backgroundWorkStableId: stableId,
          revision: call.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final message = await ConversationMessage.db.findById(
        session,
        call.messageId,
        transaction: transaction,
      );
      if (message == null) _fail(ConversationErrorCode.notFound);
      return _backgroundWorkView(
        work,
        conversation: conversation,
        childConversationId: call.childConversationStableId,
        originatingMessageId: message.stableId,
      );
    });
  }

  Future<void> bookmarkMessage(
    Session session, {
    required String userId,
    required BookmarkMessageRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.bookmarkMessage',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: (_) {},
    run: (transaction, now) async {
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      final message = await _bookmarkSourceMessage(
        session,
        source: conversation,
        sourceIds: (
          sourceConversationId: request.sourceConversationId,
          messageId: request.messageId,
        ),
        transaction: transaction,
      );
      final existing = await MessageBookmark.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.userId.equals(userId) &
            table.messageId.equals(message.id!),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (existing == null) {
        await MessageBookmark.db.insertRow(
          session,
          MessageBookmark(
            workspaceId: request.workspaceId,
            userId: userId,
            conversationId: message.conversationId,
            messageId: message.id!,
            messageStableId: message.stableId,
            contentSnapshot: message.content,
            roleSnapshot: message.role,
            messageCreatedAt: message.createdAt,
            createdAt: now,
          ),
          transaction: transaction,
        );
      }
      return _Mutation<void>(
        null,
        'messageBookmarked',
        message.stableId,
        recordWorkspaceMutation: false,
      );
    },
  );

  Future<void> unbookmarkMessage(
    Session session, {
    required String userId,
    required UnbookmarkMessageRequest request,
  }) => _mutate(
    session,
    userId: userId,
    workspaceId: request.workspaceId,
    endpoint: 'conversation.unbookmarkMessage',
    requestId: request.requestId,
    requestBody: request.toJson(),
    decode: (_) {},
    run: (transaction, now) async {
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      final message = await _bookmarkSourceMessage(
        session,
        source: conversation,
        sourceIds: (
          sourceConversationId: request.sourceConversationId,
          messageId: request.messageId,
        ),
        transaction: transaction,
      );
      final bookmark = await MessageBookmark.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.userId.equals(userId) &
            table.messageId.equals(message.id!),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (bookmark != null) {
        await MessageBookmark.db.deleteRow(
          session,
          bookmark,
          transaction: transaction,
        );
      }
      return _Mutation<void>(
        null,
        'messageUnbookmarked',
        message.stableId,
        recordWorkspaceMutation: false,
      );
    },
  );

  Future<List<MessageBookmarkView>> listMessageBookmarks(
    Session session, {
    required String userId,
    required ListMessageBookmarksRequest request,
  }) => _withActiveWorkspaceRead(
    session,
    workspaceId: request.workspaceId,
    userId: userId,
    read: (transaction) async {
      final bookmarks = await MessageBookmark.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.userId.equals(userId),
        orderBy: (table) => table.createdAt.desc(),
        transaction: transaction,
      );
      if (bookmarks.isEmpty) return const [];

      final workspace = await CloudWorkspace.db.findById(
        session,
        request.workspaceId,
        transaction: transaction,
      );
      if (workspace == null) _fail(ConversationErrorCode.permissionDenied);
      final messages = await ConversationMessage.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.id.inSet(
              bookmarks.map((bookmark) => bookmark.messageId).toSet(),
            ),
        transaction: transaction,
      );
      final messagesById = {
        for (final message in messages) message.id!: message,
      };
      final conversations = await Conversation.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.id.inSet(
              bookmarks.map((bookmark) => bookmark.conversationId).toSet(),
            ),
        transaction: transaction,
      );
      final conversationsById = {
        for (final conversation in conversations)
          conversation.id!: conversation,
      };
      final result = <MessageBookmarkView>[];
      for (final bookmark in bookmarks) {
        final conversation = conversationsById[bookmark.conversationId];
        if (conversation == null || conversation.deletedAt != null) continue;
        final targetMessage = messagesById[bookmark.messageId];
        final message = targetMessage?.conversationId == conversation.id
            ? targetMessage
            : null;
        final view = mapMessageBookmarkView(
          conversationId: conversation.stableId,
          messageId: bookmark.messageStableId,
          contentSnapshot: bookmark.contentSnapshot,
          roleSnapshot: bookmark.roleSnapshot,
          messageCreatedAtSnapshot: bookmark.messageCreatedAt,
          content: message?.content,
          role: message?.role,
          createdAt: message?.createdAt,
          conversationTitle: conversation.title,
          workspaceName: workspace.name,
        );
        result.add(view);
      }
      return result;
    },
  );

  Future<List<BackgroundWorkView>> listBackgroundWorks(
    Session session, {
    required String userId,
    required ListBackgroundWorksRequest request,
  }) async {
    return _withActiveWorkspaceRead(
      session,
      workspaceId: request.workspaceId,
      userId: userId,
      read: (transaction) =>
          _listBackgroundWorks(session, request, transaction: transaction),
    );
  }

  Future<List<BackgroundWorkView>> _listBackgroundWorks(
    Session session,
    ListBackgroundWorksRequest request, {
    required Transaction transaction,
  }) async {
    final conversation = await _requireConversation(
      session,
      request.workspaceId,
      request.conversationId,
      transaction: transaction,
    );
    final recentRecords = await BackgroundWorkRecord.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.conversationId.equals(conversation.id),
      orderBy: (table) => table.createdAt.desc(),
      limit: 100,
      transaction: transaction,
    );
    final queuedRecords = await BackgroundWorkRecord.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.conversationId.equals(conversation.id) &
          table.statusPreview.inSet({
            BackgroundWorkPreviews.queuedForContinuation,
            BackgroundWorkPreviews.continuationInProgress,
            BackgroundWorkPreviews.continuationFailed,
          }),
      orderBy: (table) => table.createdAt,
      transaction: transaction,
    );
    final recordsById = {
      for (final record in [...recentRecords, ...queuedRecords])
        record.id!: record,
    };
    final records = recordsById.values.toList()
      ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
    final links = await _repository.backgroundWorkLinks(
      session,
      workspaceId: request.workspaceId,
      conversationId: conversation.id!,
      workIds: recordsById.keys,
      transaction: transaction,
    );
    return [
      for (final record in records)
        _backgroundWorkView(
          record,
          conversation: conversation,
          childConversationId: links[record.id]?.childId,
          originatingMessageId: links[record.id]?.messageId,
        ),
    ];
  }

  BackgroundWorkView _backgroundWorkView(
    BackgroundWorkRecord record, {
    required Conversation conversation,
    String? childConversationId,
    required String? originatingMessageId,
  }) => BackgroundWorkView(
    id: record.stableId,
    workspaceId: record.workspaceId,
    conversationId: conversation.stableId,
    childConversationId: childConversationId,
    originatingMessageId: originatingMessageId,
    toolCallId: record.toolCallId,
    toolKind: record.toolKind,
    status: record.status,
    statusPreview: record.statusPreview,
    resultContent: record.resultContent,
    resultByteLength: record.resultByteLength,
    errorCode: record.errorCode,
    createdAt: record.createdAt,
    updatedAt: record.updatedAt,
  );

  Future<BackgroundWorkView> stopBackgroundWork(
    Session session, {
    required String userId,
    required StopBackgroundWorkRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    _requireId(request.workId);
    final view = await session.db.transaction((transaction) async {
      await _lockActorWorkspaceMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      final work = await BackgroundWorkRecord.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.conversationId.equals(conversation.id) &
            table.stableId.equals(request.workId),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (work == null) _fail(ConversationErrorCode.notFound);
      final current = switch (work.status) {
        'running' => await BackgroundWorkRecord.db.updateRow(
          session,
          work.copyWith(
            status: 'stopRequested',
            updatedAt: DateTime.now().toUtc(),
          ),
          transaction: transaction,
        ),
        'stopRequested' || 'completed' || 'failed' || 'cancelled' => work,
        _ => _fail(ConversationErrorCode.turnConflict),
      };
      final messageId = current.originatingMessageId;
      final message = messageId == null
          ? null
          : await ConversationMessage.db.findById(
              session,
              messageId,
              transaction: transaction,
            );
      final call = await ConversationToolCall.db.findById(
        session,
        current.conversationToolCallId,
        transaction: transaction,
      );
      return _backgroundWorkView(
        current,
        conversation: conversation,
        childConversationId: call?.childConversationStableId,
        originatingMessageId: message?.stableId,
      );
    });
    if (view.status == 'stopRequested' && view.childConversationId != null) {
      await stopBackgroundSubAgentChild(
        session,
        userId: userId,
        workspaceId: request.workspaceId,
        childConversationId: view.childConversationId!,
        requestId: '${request.requestId}:child',
      );
    }
    return view;
  }

  /// Stops the child conversation launched by detached work.
  Future<void> stopBackgroundSubAgentChild(
    Session session, {
    required String userId,
    required int workspaceId,
    required String childConversationId,
    required String requestId,
  }) async {
    final child = await _repository.findConversationByStableId(
      session,
      workspaceId: workspaceId,
      conversationId: childConversationId,
    );
    final executionId = child?.activeExecutionId;
    if (child == null ||
        executionId == null ||
        (child.executionState != ConversationStatuses.running &&
            child.executionState != ConversationStatuses.awaitingApproval)) {
      return;
    }
    final execution = await ConversationExecution.db.findById(
      session,
      executionId,
    );
    if (execution == null ||
        ConversationStatuses.isTerminal(execution.status)) {
      return;
    }
    final childJob = await ConversationJob.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(child.id) &
          table.requestId.equals(execution.stableId) &
          table.kind.equals(ConversationJobKinds.turn),
    );
    // Leave a queued child job for the worker to claim and terminalize. That
    // lets it reconcile the parent work record after observing the stop.
    if (childJob?.status == ConversationJobStatuses.queued) return;
    try {
      await stopConversation(
        session,
        userId: userId,
        request: StopConversationRequest(
          workspaceId: workspaceId,
          requestId: requestId,
          conversationId: childConversationId,
          expectedProjectionRevision: child.projectionRevision,
        ),
      );
    } on ConversationException catch (error) {
      if (error.code != ConversationErrorCode.turnConflict &&
          error.code != ConversationErrorCode.staleRevision) {
        rethrow;
      }
    }
  }

  /// Stops a detached child whose parent work was interrupted by a restart.
  Future<void> stopInterruptedBackgroundSubAgent(
    Session session, {
    required int workspaceId,
    required String childConversationId,
    required String requestId,
  }) async {
    final child = await _repository.findConversationByStableId(
      session,
      workspaceId: workspaceId,
      conversationId: childConversationId,
    );
    final executionId = child?.activeExecutionId;
    if (child == null || executionId == null) return;
    final execution = await ConversationExecution.db.findById(
      session,
      executionId,
    );
    if (execution == null) return;
    final turn = await ConversationTurn.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.requestId.equals(execution.stableId),
    );
    if (turn == null) return;
    await stopBackgroundSubAgentChild(
      session,
      userId: turn.initiatorUserId,
      workspaceId: workspaceId,
      childConversationId: childConversationId,
      requestId: requestId,
    );
  }

  Future<ConversationSnapshot> queueConversationMessage(
    Session session, {
    required String userId,
    required QueueConversationMessageRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    _requireId(request.clientMessageId);
    final content = request.content.trim();
    if ((content.isEmpty && request.attachmentIds.isEmpty) ||
        content.length > 100000 ||
        request.attachmentIds.length > _maxAttachmentsPerTurn) {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (request.metadataJson != null &&
        !isValidA2uiActionPayload(
          request.metadataJson!,
          conversationId: request.conversationId,
        )) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final attachmentIds = request.attachmentIds.map(_parseObjectId).toSet();
    final contentDigest = base64UrlEncode(
      (await Sha256().hash(utf8.encode(content))).bytes,
    );
    final metadataDigest = request.metadataJson == null
        ? null
        : base64UrlEncode(
            (await Sha256().hash(utf8.encode(request.metadataJson!))).bytes,
          );
    final sortedAttachmentIds = attachmentIds.toList()..sort();
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      eventId: 'user-message:${request.clientMessageId}',
      kind: ConversationEventType.messageQueued,
      payloadJson: jsonEncode({
        'messageId': request.clientMessageId,
        'contentDigest': contentDigest,
        'attachmentIds': sortedAttachmentIds,
        'metadataDigest': ?metadataDigest,
        if (request.languageCode != null) 'languageCode': request.languageCode,
        'providerGrantId': ?request.providerGrantId,
      }),
      persist: (transaction, conversation, now) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final grantId = request.providerGrantId;
        if (grantId != null) {
          await _requireProviderGrant(
            session,
            grantId,
            conversation,
            userId,
            transaction,
          );
        }
        if (conversation.parentConversationStableId != null &&
            request.metadataJson != null) {
          _fail(ConversationErrorCode.validationFailed);
        }
        if (request.metadataJson case final metadata?) {
          await _validateA2uiActionAssociation(
            session,
            transaction: transaction,
            conversation: conversation,
            metadataJson: metadata,
          );
        }
        final attachmentBytes = await _repository.attachmentBytes(
          session,
          workspaceId: request.workspaceId,
          actorUserId: userId,
          objectIds: attachmentIds,
          transaction: transaction,
        );
        if (attachmentBytes == null ||
            attachmentBytes > _maxAttachmentBytesPerTurn) {
          _fail(ConversationErrorCode.validationFailed);
        }
        await _repository.insertPendingMessage(
          session,
          conversation: conversation,
          clientMessageId: request.clientMessageId,
          content: content,
          attachmentIds: attachmentIds.toList(),
          providerGrantId: request.providerGrantId,
          metadataJson: request.metadataJson,
          now: now,
          transaction: transaction,
        );
      },
      updateProjection: (conversation) => conversation,
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> editPendingConversationMessage(
    Session session, {
    required String userId,
    required EditPendingConversationMessageRequest request,
  }) async {
    final content = request.content.trim();
    if (content.isEmpty || content.length > 100000) {
      _fail(ConversationErrorCode.validationFailed);
    }
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      kind: ConversationEventType.messageEdited,
      payloadJson: jsonEncode({'messageId': request.messageId}),
      persist: (transaction, conversation, now) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final message = await _repository.findPendingMessage(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          messageId: request.messageId,
          transaction: transaction,
        );
        if (message == null) _fail(ConversationErrorCode.notFound);
        await ConversationMessage.db.updateRow(
          session,
          message.copyWith(
            content: content,
            revision: message.revision + 1,
            updatedAt: now,
          ),
          transaction: transaction,
        );
      },
      updateProjection: (conversation) => conversation,
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> reorderPendingConversationMessage(
    Session session, {
    required String userId,
    required ReorderPendingConversationMessageRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    _requireId(request.messageId);
    if (request.beforeMessageId == request.messageId) {
      _fail(ConversationErrorCode.validationFailed);
    }
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      kind: ConversationEventType.messageReordered,
      payloadJson: jsonEncode({
        'messageId': request.messageId,
        'beforeMessageId': request.beforeMessageId,
      }),
      persist: (transaction, conversation, now) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final pendingMessages = await _repository.listPendingMessages(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          transaction: transaction,
        );
        final messageIndex = pendingMessages.indexWhere(
          (message) => message.stableId == request.messageId,
        );
        if (messageIndex < 0) _fail(ConversationErrorCode.notFound);
        final message = pendingMessages.removeAt(messageIndex);
        if (request.beforeMessageId case final beforeMessageId?) {
          final beforeIndex = pendingMessages.indexWhere(
            (candidate) => candidate.stableId == beforeMessageId,
          );
          if (beforeIndex < 0) _fail(ConversationErrorCode.notFound);
          pendingMessages.insert(beforeIndex, message);
        } else {
          pendingMessages.add(message);
        }
        final changes = [
          for (final (index, pending) in pendingMessages.indexed)
            if (pending.pendingOrder != index + 1)
              pending.copyWith(pendingOrder: index + 1, updatedAt: now),
        ];
        for (var start = 0; start < changes.length; start += 200) {
          await ConversationMessage.db.update(
            session,
            changes.skip(start).take(200).toList(),
            columns: (row) => [row.pendingOrder, row.updatedAt],
            transaction: transaction,
            noReturn: true,
          );
        }
      },
      updateProjection: (conversation) => conversation,
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> continueConversation(
    Session session, {
    required String userId,
    required ContinueConversationRequest request,
    int? parentTurnId,
    String? parentToolCallId,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    final duplicateEvent = await ConversationEvent.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.requestId.equals(request.requestId),
    );
    if (duplicateEvent != null) {
      await _requireMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
      );
      final conversation = await _requireConversation(
        session,
        request.workspaceId,
        request.conversationId,
      );
      final payload = jsonDecode(duplicateEvent.payloadJson) as Map;
      final executionId = payload['executionId'];
      if (duplicateEvent.kind != ConversationEventType.executionStarted ||
          duplicateEvent.conversationId != conversation.id ||
          payload['providerGrantId'] != request.providerGrantId ||
          executionId is! String) {
        _fail(ConversationErrorCode.idempotencyConflict);
      }
      final duplicateExecution = await ConversationExecution.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.stableId.equals(executionId),
      );
      if (duplicateExecution == null ||
          duplicateExecution.conversationId != conversation.id) {
        _fail(ConversationErrorCode.idempotencyConflict);
      }
      return getConversationSnapshot(
        session,
        userId: userId,
        request: GetConversationRequest(
          a2uiSupportedComponents: request.a2uiSupportedComponents,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
        ),
      );
    }
    final executionId = const Uuid().v7();
    late ConversationExecution execution;
    late int executionDatabaseId;
    late ConversationJob job;
    try {
      await ConversationEventWriter().write(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        actorUserId: userId,
        authorizeBeforeConversationLock: (transaction) async {
          await _lockActorWorkspaceMember(
            session,
            workspaceId: request.workspaceId,
            userId: userId,
            transaction: transaction,
          );
        },
        requestId: request.requestId,
        kind: ConversationEventType.executionStarted,
        payloadJson: jsonEncode({
          'requestId': request.requestId,
          'executionId': executionId,
          'providerGrantId': ?request.providerGrantId,
        }),
        guard: parentTurnId == null
            ? null
            : (transaction) => _requireActiveParentTurn(
                session,
                workspaceId: request.workspaceId,
                parentTurnId: parentTurnId,
                transaction: transaction,
              ),
        persist: (transaction, conversation, now) async {
          await _requireMember(
            session,
            workspaceId: request.workspaceId,
            userId: userId,
            transaction: transaction,
          );
          final duplicateEvent = await ConversationEvent.db.findFirstRow(
            session,
            where: (table) =>
                table.workspaceId.equals(request.workspaceId) &
                table.requestId.equals(request.requestId),
            transaction: transaction,
          );
          if (duplicateEvent != null) {
            final payload = jsonDecode(duplicateEvent.payloadJson) as Map;
            final duplicateExecutionId = payload['executionId'];
            if (duplicateEvent.kind != ConversationEventType.executionStarted ||
                duplicateEvent.conversationId != conversation.id ||
                payload['providerGrantId'] != request.providerGrantId ||
                duplicateExecutionId is! String) {
              _fail(ConversationErrorCode.idempotencyConflict);
            }
            final duplicateExecution = await ConversationExecution.db
                .findFirstRow(
                  session,
                  where: (table) =>
                      table.workspaceId.equals(request.workspaceId) &
                      table.stableId.equals(duplicateExecutionId),
                  transaction: transaction,
                );
            if (duplicateExecution == null ||
                duplicateExecution.conversationId != conversation.id) {
              _fail(ConversationErrorCode.idempotencyConflict);
            }
            throw const _ContinueConversationReplay();
          }
          if (conversation.projectionRevision !=
              request.expectedProjectionRevision) {
            _fail(ConversationErrorCode.staleRevision);
          }
          if (conversation.executionState != 'idle' &&
              conversation.executionState != ConversationStatuses.failed &&
              conversation.executionState !=
                  ConversationStatuses.awaitingUserAction) {
            _fail(ConversationErrorCode.turnConflict);
          }
          if (parentToolCallId != null) {
            final parentCall = await ConversationToolCall.db.findFirstRow(
              session,
              where: (table) =>
                  table.workspaceId.equals(request.workspaceId) &
                  table.stableId.equals(parentToolCallId),
              transaction: transaction,
              lockMode: LockMode.forUpdate,
            );
            final workId = parentCall?.backgroundWorkStableId;
            if (parentCall != null && workId != null) {
              final work = await BackgroundWorkRecord.db.findFirstRow(
                session,
                where: (table) =>
                    table.workspaceId.equals(request.workspaceId) &
                    table.conversationId.equals(parentCall.conversationId) &
                    table.conversationToolCallId.equals(parentCall.id) &
                    table.stableId.equals(workId),
                transaction: transaction,
                lockMode: LockMode.forUpdate,
              );
              if (work?.status != 'running') {
                throw const ConversationCancelledException();
              }
            }
          }
          final pendingMessages = await _repository.listPendingMessages(
            session,
            workspaceId: request.workspaceId,
            conversationId: conversation.id!,
            transaction: transaction,
          );
          final nextPendingMessage = pendingMessages.firstOrNull;
          final parentTurn = parentTurnId == null
              ? null
              : await ConversationTurn.db.findById(
                  session,
                  parentTurnId,
                  transaction: transaction,
                );
          final parentGrantId = parentTurn?.providerGrantId;
          final suppliedGrantId = request.providerGrantId;
          if (suppliedGrantId != null) {
            await _requireProviderGrant(
              session,
              suppliedGrantId,
              conversation,
              userId,
              transaction,
            );
          }
          if (parentGrantId != null &&
              nextPendingMessage?.providerGrantId != null &&
              nextPendingMessage!.providerGrantId != parentGrantId) {
            _fail(ConversationErrorCode.permissionDenied);
          }
          if ((parentTurn?.sharingConsentRequired ?? false) &&
                  parentGrantId == null ||
              (nextPendingMessage?.sharingConsentRequired ?? false) &&
                  nextPendingMessage?.providerGrantId == null) {
            _fail(ConversationErrorCode.permissionDenied);
          }
          final boundGrantId =
              parentGrantId ??
              nextPendingMessage?.providerGrantId ??
              suppliedGrantId;
          final inheritedAdditionalGrantIds =
              parentTurn?.additionalProviderGrantIds;
          if (parentTurn?.additionalSharingConsentRequired == true &&
              (inheritedAdditionalGrantIds == null ||
                  inheritedAdditionalGrantIds.isEmpty)) {
            _fail(ConversationErrorCode.permissionDenied);
          }
          final additionalGrantIds = <int>{...?inheritedAdditionalGrantIds};
          if (suppliedGrantId != null && suppliedGrantId != boundGrantId) {
            additionalGrantIds.add(suppliedGrantId);
          }
          for (final inheritedAdditionalGrantId
              in inheritedAdditionalGrantIds ?? const <int>[]) {
            final inheritedGrant = await CloudProviderGrant.db.findById(
              session,
              inheritedAdditionalGrantId,
              transaction: transaction,
            );
            if (inheritedGrant == null) {
              _fail(ConversationErrorCode.permissionDenied);
            }
            await _requireMember(
              session,
              workspaceId: request.workspaceId,
              userId: inheritedGrant.userId,
              transaction: transaction,
            );
            await _requireProviderGrant(
              session,
              inheritedAdditionalGrantId,
              conversation,
              inheritedGrant.userId,
              transaction,
            );
          }
          if (boundGrantId != null) {
            final boundGrant = await CloudProviderGrant.db.findById(
              session,
              boundGrantId,
              transaction: transaction,
            );
            if (boundGrant == null) {
              _fail(ConversationErrorCode.permissionDenied);
            }
            await _requireMember(
              session,
              workspaceId: request.workspaceId,
              userId: boundGrant.userId,
              transaction: transaction,
            );
            await _requireProviderGrant(
              session,
              boundGrantId,
              conversation,
              boundGrant.userId,
              transaction,
            );
          }
          final turnMessages = nextPendingMessage == null
              ? const <ConversationMessage>[]
              : [nextPendingMessage];
          execution = await ConversationExecution.db.insertRow(
            session,
            ConversationExecution(
              workspaceId: request.workspaceId,
              conversationId: conversation.id!,
              stableId: executionId,
              status: ConversationStatuses.running,
              settingsJson: jsonEncode({
                'modelId': conversation.modelId,
                'agentId': conversation.agentId,
                'reasoningConfigJson': conversation.reasoningConfigJson,
                'parentTurnId': ?parentTurnId,
                'parentToolCallId': ?parentToolCallId,
              }),
              claimedMessageIdsJson: turnMessages.isEmpty
                  ? jsonEncode(const <String>[])
                  : jsonEncode(
                      turnMessages.map((message) => message.stableId).toList(),
                    ),
              attempt: 0,
              createdByUserId: userId,
              createdAt: now,
              updatedAt: now,
            ),
            transaction: transaction,
          );
          executionDatabaseId = execution.id!;
          final assistant = await ConversationMessage.db.insertRow(
            session,
            ConversationMessage(
              workspaceId: request.workspaceId,
              conversationId: conversation.id!,
              stableId: const Uuid().v7(),
              role: 'assistant',
              kind: 'text',
              status: ConversationStatuses.running,
              content: '',
              revision: 1,
              createdAt: now,
              updatedAt: now,
            ),
            transaction: transaction,
          );
          execution = await ConversationExecution.db.updateRow(
            session,
            execution.copyWith(assistantMessageId: assistant.id),
            transaction: transaction,
          );
          final turn = await ConversationTurn.db.insertRow(
            session,
            ConversationTurn(
              workspaceId: request.workspaceId,
              conversationId: conversation.id!,
              providerGrantId: boundGrantId,
              sharingConsentRequired: boundGrantId != null,
              additionalProviderGrantIds: additionalGrantIds.isEmpty
                  ? null
                  : additionalGrantIds.toList(),
              additionalSharingConsentRequired: additionalGrantIds.isNotEmpty,
              requestId: execution.stableId,
              requestHash: jsonEncode({'executionId': execution.stableId}),
              initiatorUserId: userId,
              userMessageId: turnMessages.isEmpty
                  ? null
                  : turnMessages.first.id,
              assistantMessageId: assistant.id,
              status: ConversationStatuses.queued,
              revision: 1,
              acceptedSequence: conversation.revision + 1,
              createdAt: now,
              updatedAt: now,
            ),
            transaction: transaction,
          );
          await ConversationMessage.db.updateRow(
            session,
            assistant.copyWith(turnId: turn.id),
            transaction: transaction,
          );
          for (final message in turnMessages) {
            final metadata = message.metadataJson == null
                ? <String, dynamic>{}
                : Map<String, dynamic>.from(
                    jsonDecode(message.metadataJson!) as Map,
                  );
            metadata['modelSelectionId'] = conversation.modelId;
            await ConversationMessage.db.updateRow(
              session,
              message.copyWith(
                turnId: turn.id,
                pendingOrder: null,
                pendingAt: null,
                status: ConversationStatuses.running,
                metadataJson: jsonEncode(metadata),
                revision: message.revision + 1,
                updatedAt: now,
              ),
              transaction: transaction,
            );
          }
          job = await ConversationJob.db.insertRow(
            session,
            ConversationJob(
              workspaceId: request.workspaceId,
              conversationId: conversation.id!,
              turnId: turn.id,
              providerGrantId: boundGrantId,
              sharingConsentRequired: boundGrantId != null,
              requestId: execution.stableId,
              kind: ConversationJobKinds.turn,
              status: ConversationJobStatuses.queued,
              payloadJson: conversation_repo.conversationTurnJobPayload(
                userId,
                executionId: execution.stableId,
                parentTurnId: parentTurnId,
                parentToolCallId: parentToolCallId,
                a2uiSupportedComponents: request.a2uiSupportedComponents,
                languageCode: request.languageCode,
                reasoningConfigJson: conversation.reasoningConfigJson,
                includeReasoningConfigSnapshot: true,
              ),
              attempt: 0,
              maxAttempts: 3,
              availableAt: now,
              createdAt: now,
              updatedAt: now,
            ),
            transaction: transaction,
          );
        },
        updateProjection: (conversation) => conversation.copyWith(
          executionState: ConversationStatuses.running,
          activeExecutionId: executionDatabaseId,
        ),
      );
    } on _ContinueConversationReplay {
      return getConversationSnapshot(
        session,
        userId: userId,
        request: GetConversationRequest(
          a2uiSupportedComponents: request.a2uiSupportedComponents,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
        ),
      );
    }
    await _publishConversationJob(session, job);
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> stopConversation(
    Session session, {
    required String userId,
    required StopConversationRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      kind: ConversationEventType.executionStopped,
      payloadJson: jsonEncode({'requestId': request.requestId}),
      persist: (transaction, conversation, now) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final executionId = conversation.activeExecutionId;
        if (executionId == null ||
            (conversation.executionState != ConversationStatuses.running &&
                conversation.executionState !=
                    ConversationStatuses.awaitingApproval)) {
          _fail(ConversationErrorCode.turnConflict);
        }
        final execution = await ConversationExecution.db.findById(
          session,
          executionId,
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (execution == null) _fail(ConversationErrorCode.notFound);
        final turn = await ConversationTurn.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.requestId.equals(execution.stableId),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (turn == null) _fail(ConversationErrorCode.notFound);
        await _requireTurnMutationAuthorization(
          session,
          userId: userId,
          workspaceId: request.workspaceId,
          turn: turn,
          transaction: transaction,
        );
        if (!ConversationStatuses.isTerminal(turn.status)) {
          await ConversationTurn.db.updateRow(
            session,
            turn.copyWith(
              cancellationRequestedAt: now,
              revision: turn.revision + 1,
              updatedAt: now,
            ),
            transaction: transaction,
          );
        }
        await ConversationJob.db.updateWhere(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.requestId.equals(execution.stableId) &
              table.status.equals(ConversationJobStatuses.queued),
          columnValues: (table) => [
            table.status(ConversationJobStatuses.cancelled),
            table.updatedAt(now),
          ],
          transaction: transaction,
        );
        await ConversationExecution.db.updateRow(
          session,
          execution.copyWith(
            status: ConversationStatuses.cancelled,
            terminalAt: now,
            updatedAt: now,
          ),
          transaction: transaction,
        );
        if (execution.assistantMessageId case final assistantMessageId?) {
          final assistant = await ConversationMessage.db.findById(
            session,
            assistantMessageId,
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
          if (assistant != null &&
              !ConversationStatuses.isMessageTerminal(assistant.status)) {
            await ConversationMessage.db.updateRow(
              session,
              assistant.copyWith(
                status: ConversationStatuses.cancelled,
                revision: assistant.revision + 1,
                updatedAt: now,
              ),
              transaction: transaction,
            );
          }
        }
      },
      updateProjection: (conversation) => conversation.copyWith(
        executionState: 'idle',
        activeExecutionId: null,
      ),
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> removePendingConversationMessage(
    Session session, {
    required String userId,
    required RemovePendingConversationMessageRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    _requireId(request.messageId);
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      kind: ConversationEventType.messageRemoved,
      payloadJson: jsonEncode({'messageId': request.messageId}),
      persist: (transaction, conversation, now) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        final message = await _repository.findPendingMessage(
          session,
          workspaceId: request.workspaceId,
          conversationId: conversation.id!,
          messageId: request.messageId,
          transaction: transaction,
        );
        if (message == null) _fail(ConversationErrorCode.notFound);
        await ConversationMessage.db.deleteRow(
          session,
          message,
          transaction: transaction,
        );
      },
      updateProjection: (conversation) => conversation,
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationSnapshot> updateConversationSettings(
    Session session, {
    required String userId,
    required UpdateConversationSettingsRequest request,
  }) async {
    _requireId(request.requestId);
    _requireId(request.conversationId);
    await ConversationEventWriter().write(
      session,
      workspaceId: request.workspaceId,
      conversationId: request.conversationId,
      actorUserId: userId,
      authorizeBeforeConversationLock: (transaction) async {
        await _lockActorWorkspaceMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
      },
      requestId: request.requestId,
      kind: ConversationEventType.settingsChanged,
      payloadJson: jsonEncode({
        'modelId': request.modelId,
        'agentId': request.agentId,
      }),
      persist: (transaction, conversation, _) async {
        await _requireMember(
          session,
          workspaceId: request.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        if (conversation.projectionRevision !=
            request.expectedProjectionRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        await _validateReferences(
          session,
          workspaceId: request.workspaceId,
          modelId: request.modelId,
          agentId: request.agentId,
          parentConversationId: null,
          transaction: transaction,
        );
      },
      updateProjection: (conversation) => conversation.copyWith(
        modelId: request.modelId,
        agentId: request.agentId,
      ),
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        a2uiSupportedComponents: request.a2uiSupportedComponents,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationMutationResult> submitToolDecision(
    Session session, {
    required String userId,
    required SubmitToolDecisionRequest request,
  }) async {
    String? conversationId;
    ConversationJob? job;
    final result = await _mutate(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.submitToolDecision',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: ConversationMutationResult.fromJson,
      run: (transaction, now) async {
        _requireId(request.requestId);
        if (request.decision != 'approve' && request.decision != 'deny') {
          _fail(ConversationErrorCode.validationFailed);
        }
        if (request.stopAll && request.decision != 'deny') {
          _fail(ConversationErrorCode.validationFailed);
        }
        final requestedConversation = await _repository
            .findConversationByStableId(
              session,
              workspaceId: request.workspaceId,
              conversationId: request.conversationId,
              transaction: transaction,
              lock: true,
            );
        if (requestedConversation == null) {
          _fail(ConversationErrorCode.toolDecisionConflict);
        }
        var turn = await _requireTurnForMutation(
          session,
          userId: userId,
          workspaceId: request.workspaceId,
          turnId: request.turnId,
          transaction: transaction,
          initiatorOnly: false,
        );
        if (requestedConversation.id != turn.conversationId) {
          _fail(ConversationErrorCode.toolDecisionConflict);
        }
        final toolCall = await _repository.findToolCallByStableId(
          session,
          workspaceId: request.workspaceId,
          turnId: turn.id!,
          toolCallId: request.toolCallId,
          transaction: transaction,
        );
        if (toolCall == null) _fail(ConversationErrorCode.notFound);
        if (toolCall.argumentsDigest != request.argumentsDigest) {
          _fail(ConversationErrorCode.toolDecisionConflict);
        }
        final decisionAlreadyRecorded = toolCall.decision != null;
        if (decisionAlreadyRecorded) {
          if (toolCall.decision != request.decision) {
            _fail(ConversationErrorCode.toolDecisionConflict);
          }
          if (!request.stopAll) {
            return _Mutation(
              await _mutationResult(session, turn),
              'toolDecisionRecorded',
              request.turnId,
            );
          }
        }
        if (turn.status != ConversationStatuses.awaitingApproval) {
          _fail(ConversationErrorCode.toolDecisionConflict);
        }
        if (!decisionAlreadyRecorded &&
            turn.revision != request.expectedTurnRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        if (!decisionAlreadyRecorded && toolCall.status != 'pending') {
          _fail(ConversationErrorCode.toolDecisionConflict);
        }
        final grantId = request.providerGrantId;
        if (grantId != null && !request.stopAll) {
          turn = await _bindDecisionGrant(
            session,
            grantId,
            requestedConversation,
            turn,
            userId,
            transaction,
          );
        }
        if (!decisionAlreadyRecorded) {
          final arguments =
              request.editedArgumentsJson ?? toolCall.argumentsJson;
          _requireJsonObject(arguments);
          final argumentsDigest = base64UrlEncode(
            (await Sha256().hash(utf8.encode(arguments))).bytes,
          );
          await ConversationToolCall.db.updateRow(
            session,
            toolCall.copyWith(
              argumentsJson: arguments,
              argumentsDigest: argumentsDigest,
              decision: request.decision,
              decisionByUserId: userId,
              decisionAt: now,
              status: request.decision == 'approve' ? 'approved' : 'denied',
              revision: toolCall.revision + 1,
              updatedAt: now,
            ),
            transaction: transaction,
          );
        }
        if (request.stopAll) {
          final pendingCalls = await ConversationToolCall.db.find(
            session,
            where: (table) =>
                table.workspaceId.equals(request.workspaceId) &
                table.turnId.equals(turn.id) &
                table.status.equals('pending'),
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
          for (final pendingCall in pendingCalls) {
            await ConversationToolCall.db.updateRow(
              session,
              pendingCall.copyWith(
                decision: 'deny',
                decisionByUserId: userId,
                decisionAt: now,
                status: 'denied',
                revision: pendingCall.revision + 1,
                updatedAt: now,
              ),
              transaction: transaction,
            );
          }
        }
        final pendingCalls = await ConversationToolCall.db.find(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.turnId.equals(turn.id) &
              table.status.equals('pending'),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        final shouldResume = !request.stopAll && pendingCalls.isEmpty;
        final updatedTurn = await ConversationTurn.db.updateRow(
          session,
          turn.copyWith(
            status: shouldResume
                ? ConversationStatuses.queued
                : (request.stopAll
                      ? ConversationStatuses.cancelled
                      : ConversationStatuses.awaitingApproval),
            terminalAt: request.stopAll ? now : null,
            revision: turn.revision + 1,
            updatedAt: now,
          ),
          transaction: transaction,
        );
        final conversation = await Conversation.db.findFirstRow(
          session,
          where: (table) =>
              table.id.equals(turn.conversationId) &
              table.workspaceId.equals(request.workspaceId) &
              table.deletedAt.equals(null),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);
        conversationId = conversation.stableId;
        final execution = conversation.activeExecutionId == null
            ? null
            : await ConversationExecution.db.findById(
                session,
                conversation.activeExecutionId!,
                transaction: transaction,
                lockMode: LockMode.forUpdate,
              );
        final projection = await Conversation.db.updateRow(
          session,
          conversation.copyWith(
            eventSequence: conversation.eventSequence + 1,
            projectionRevision: conversation.projectionRevision + 1,
            executionState: shouldResume
                ? 'running'
                : (request.stopAll
                      ? 'idle'
                      : ConversationStatuses.awaitingApproval),
            activeExecutionId: shouldResume || !request.stopAll
                ? conversation.activeExecutionId
                : null,
            updatedAt: now,
          ),
          transaction: transaction,
        );
        if (execution != null) {
          await ConversationExecution.db.updateRow(
            session,
            execution.copyWith(
              status: shouldResume
                  ? 'running'
                  : (request.stopAll
                        ? 'cancelled'
                        : ConversationStatuses.awaitingApproval),
              terminalAt: request.stopAll ? now : null,
              updatedAt: now,
            ),
            transaction: transaction,
          );
        }
        if (request.stopAll) {
          final awaitingApprovalAssistants = await ConversationMessage.db.find(
            session,
            where: (table) =>
                table.workspaceId.equals(request.workspaceId) &
                table.turnId.equals(turn.id) &
                table.role.equals('assistant') &
                table.status.equals(ConversationStatuses.awaitingApproval),
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
          for (final assistant in awaitingApprovalAssistants) {
            await ConversationMessage.db.updateRow(
              session,
              assistant.copyWith(
                content: '',
                status: ConversationStatuses.cancelled,
                metadataJson: _cancelledMessageMetadata,
                revision: assistant.revision + 1,
                updatedAt: now,
              ),
              transaction: transaction,
            );
          }
        }
        await ConversationEvent.db.insertRow(
          session,
          ConversationEvent(
            workspaceId: request.workspaceId,
            conversationId: conversation.id!,
            sequence: projection.eventSequence,
            eventId: const Uuid().v7(),
            actorUserId: userId,
            requestId: request.requestId,
            kind: ConversationEventType.toolDecisionRecorded,
            payloadJson: jsonEncode({
              'toolCallId': request.toolCallId,
              'decision': request.decision,
              'stopAll': request.stopAll,
              'executionId': execution?.stableId,
            }),
            createdAt: now,
          ),
          transaction: transaction,
        );
        if (shouldResume) {
          final languageCode = await _languageCodeForTurn(
            session,
            workspaceId: request.workspaceId,
            turnId: turn.id!,
            transaction: transaction,
          );
          job = await _insertJob(
            session,
            workspaceId: turn.workspaceId,
            conversationId: turn.conversationId,
            turnId: turn.id,
            providerGrantId: turn.providerGrantId,
            sharingConsentRequired: turn.sharingConsentRequired,
            requestId: request.requestId,
            kind: ConversationJobKinds.turn,
            payloadJson: conversation_repo.conversationTurnJobPayload(
              turn.initiatorUserId,
              executionId: execution?.stableId,
              a2uiSupportedComponents: request.a2uiSupportedComponents,
              languageCode: languageCode,
              parentTurnId: execution == null
                  ? null
                  : conversation_repo
                        .conversationParentTurnIdForExecutionSettings(
                          execution.settingsJson,
                        ),
              parentToolCallId: execution == null
                  ? null
                  : conversation_repo
                        .conversationParentToolCallIdForExecutionSettings(
                          execution.settingsJson,
                        ),
              reasoningConfigJson: execution == null
                  ? conversation.reasoningConfigJson
                  : conversation_repo
                        .conversationReasoningConfigForExecutionSettings(
                          execution.settingsJson,
                        ),
              includeReasoningConfigSnapshot: true,
            ),
            now: now,
            transaction: transaction,
          );
        }
        return _Mutation(
          await _mutationResult(session, updatedTurn),
          'toolDecisionRecorded',
          conversation.stableId,
        );
      },
    );
    if (job != null) await _publishConversationJob(session, job!);
    if (conversationId != null) {
      await SyncWakeups.publishConversation(
        session,
        workspaceId: request.workspaceId,
        conversationId: conversationId!,
      );
    }
    return result;
  }

  Future<SubmitToolDecisionBatchResult> submitToolDecisionBatch(
    Session session, {
    required String userId,
    required SubmitToolDecisionBatchRequest request,
  }) async {
    final jobs = <ConversationJob>[];
    final result = await _mutate(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.submitToolDecisionBatch',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: SubmitToolDecisionBatchResult.fromJson,
      run: (transaction, now) async {
        _validateBatchDecisionRequest(request);
        final state = _BatchDecisionState(jobs);
        final calls = _deduplicateBatchDecisionCalls(request.calls);

        for (final call in calls) {
          await _processBatchDecisionCall(
            session,
            userId: userId,
            request: request,
            call: call,
            now: now,
            transaction: transaction,
            state: state,
          );
        }

        for (final entry in state.acceptedByTurn.entries) {
          await _finalizeBatchDecisionTurn(
            session,
            userId: userId,
            request: request,
            now: now,
            transaction: transaction,
            state: state,
            entry: entry,
          );
        }

        return _Mutation(
          SubmitToolDecisionBatchResult(
            accepted: state.accepted,
            alreadyHandled: state.alreadyHandled,
            conflicted: state.conflicted,
          ),
          'toolDecisionBatchRecorded',
          request.requestId,
          affectedConversationIds: state.conversations.keys.toList(),
        );
      },
    );
    for (final job in jobs) {
      await _publishConversationJob(session, job);
    }

    return result;
  }

  void _validateBatchDecisionRequest(SubmitToolDecisionBatchRequest request) {
    _requireId(request.requestId);
    if (request.decision != 'approve' && request.decision != 'deny') {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (request.calls.isEmpty) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  List<SubmitToolDecisionBatchCall> _deduplicateBatchDecisionCalls(
    List<SubmitToolDecisionBatchCall> requestedCalls,
  ) {
    final calls = <SubmitToolDecisionBatchCall>[];
    final seenCallIds = <String>{};
    for (final call in requestedCalls) {
      if (seenCallIds.add(_batchCallIdentity(call))) calls.add(call);
    }
    calls.sort(
      (left, right) => _batchCallSortKey(left).compareTo(
        _batchCallSortKey(right),
      ),
    );
    return calls;
  }

  Future<void> _processBatchDecisionCall(
    Session session, {
    required String userId,
    required SubmitToolDecisionBatchRequest request,
    required SubmitToolDecisionBatchCall call,
    required DateTime now,
    required Transaction transaction,
    required _BatchDecisionState state,
  }) async {
    final identity = _batchCallIdentity(call);
    final conversation = await _findBatchDecisionConversation(
      session,
      workspaceId: request.workspaceId,
      conversationId: call.conversationId,
      transaction: transaction,
      state: state,
    );
    if (conversation == null) {
      state.conflicted.add(identity);
      return;
    }

    final turn = await _requireBatchDecisionTurn(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      turnId: call.turnId,
      transaction: transaction,
      state: state,
    );
    if (turn == null || turn.conversationId != conversation.id) {
      state.conflicted.add(identity);
      return;
    }
    if (state.authorizedTurnIds.add(turn.id!)) {
      await _requireTurnForMutation(
        session,
        userId: userId,
        workspaceId: request.workspaceId,
        turnId: call.turnId,
        transaction: transaction,
      );
    }

    final toolCall = await _repository.findToolCallByStableId(
      session,
      workspaceId: request.workspaceId,
      turnId: turn.id!,
      toolCallId: call.toolCallId,
      transaction: transaction,
    );
    if (toolCall == null || toolCall.argumentsDigest != call.argumentsDigest) {
      state.conflicted.add(identity);
      return;
    }
    if (toolCall.decision != null || toolCall.status != 'pending') {
      _recordBatchHandledCall(
        request.decision,
        identity: identity,
        toolCall: toolCall,
        state: state,
      );
      return;
    }
    if (turn.status != ConversationStatuses.awaitingApproval ||
        turn.revision != call.expectedTurnRevision) {
      state.conflicted.add(identity);
      return;
    }

    final grantId = call.providerGrantId;
    if (grantId != null) {
      if ((state.grantsByTurn[turn.id!] != null &&
          state.grantsByTurn[turn.id!] != grantId)) {
        _fail(ConversationErrorCode.permissionDenied);
      }
      final bound = await _bindDecisionGrant(
        session,
        grantId,
        conversation,
        turn,
        userId,
        transaction,
      );
      state.turns[call.turnId] = bound;
      state.grantsByTurn[turn.id!] = grantId;
    }

    final updated = await _updateBatchDecisionToolCall(
      session,
      userId: userId,
      request: request,
      call: call,
      toolCall: toolCall,
      now: now,
      transaction: transaction,
    );
    state.accepted.add(identity);
    (state.acceptedByTurn[turn.id!] ??= []).add(updated);
  }

  Future<Conversation?> _findBatchDecisionConversation(
    Session session, {
    required int workspaceId,
    required String conversationId,
    required Transaction transaction,
    required _BatchDecisionState state,
  }) async {
    final cached = state.conversations[conversationId];
    if (cached != null) return cached;
    final conversation = await _repository.findConversationByStableId(
      session,
      workspaceId: workspaceId,
      conversationId: conversationId,
      transaction: transaction,
      lock: true,
    );
    if (conversation != null) {
      state.conversations[conversationId] = conversation;
    }
    return conversation;
  }

  Future<ConversationTurn?> _requireBatchDecisionTurn(
    Session session, {
    required String userId,
    required int workspaceId,
    required String turnId,
    required Transaction transaction,
    required _BatchDecisionState state,
  }) async {
    final cached = state.turns[turnId];
    if (cached != null) return cached;
    final turn = await _repository.findTurnByStableId(
      session,
      workspaceId: workspaceId,
      turnId: turnId,
      transaction: transaction,
      lock: true,
    );
    if (turn == null) return null;
    await _requireTurnMutationAuthorization(
      session,
      userId: userId,
      workspaceId: workspaceId,
      turn: turn,
      transaction: transaction,
    );
    state.turns[turnId] = turn;
    return turn;
  }

  void _recordBatchHandledCall(
    String decision, {
    required String identity,
    required ConversationToolCall toolCall,
    required _BatchDecisionState state,
  }) {
    if (toolCall.decision == null || toolCall.decision == decision) {
      state.alreadyHandled.add(identity);
      return;
    }
    state.conflicted.add(identity);
  }

  Future<ConversationToolCall> _updateBatchDecisionToolCall(
    Session session, {
    required String userId,
    required SubmitToolDecisionBatchRequest request,
    required SubmitToolDecisionBatchCall call,
    required ConversationToolCall toolCall,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final arguments = call.editedArgumentsJson ?? toolCall.argumentsJson;
    _requireJsonObject(arguments);
    final argumentsDigest = base64UrlEncode(
      (await Sha256().hash(utf8.encode(arguments))).bytes,
    );
    final updated = toolCall.copyWith(
      argumentsJson: arguments,
      argumentsDigest: argumentsDigest,
      decision: request.decision,
      decisionByUserId: userId,
      decisionAt: now,
      status: request.decision == 'approve' ? 'approved' : 'denied',
      revision: toolCall.revision + 1,
      updatedAt: now,
    );
    await ConversationToolCall.db.updateRow(
      session,
      updated,
      transaction: transaction,
    );
    return updated;
  }

  Future<void> _finalizeBatchDecisionTurn(
    Session session, {
    required String userId,
    required SubmitToolDecisionBatchRequest request,
    required DateTime now,
    required Transaction transaction,
    required _BatchDecisionState state,
    required MapEntry<int, List<ConversationToolCall>> entry,
  }) async {
    final turn = state.turns.values.firstWhere(
      (candidate) => candidate.id == entry.key,
    );
    final pending = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(request.workspaceId) &
          table.turnId.equals(turn.id) &
          table.status.equals('pending'),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    final shouldResume = pending.isEmpty;
    final updatedTurn = await ConversationTurn.db.updateRow(
      session,
      turn.copyWith(
        status: shouldResume
            ? ConversationStatuses.queued
            : ConversationStatuses.awaitingApproval,
        terminalAt: null,
        revision: turn.revision + 1,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    final conversation = state.conversations.values.firstWhere(
      (candidate) => candidate.id == updatedTurn.conversationId,
    );
    final execution = conversation.activeExecutionId == null
        ? null
        : await ConversationExecution.db.findById(
            session,
            conversation.activeExecutionId!,
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
    final projected = await Conversation.db.updateRow(
      session,
      conversation.copyWith(
        eventSequence: conversation.eventSequence + 1,
        projectionRevision: conversation.projectionRevision + 1,
        executionState: shouldResume
            ? 'running'
            : ConversationStatuses.awaitingApproval,
        activeExecutionId: conversation.activeExecutionId,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    await ConversationEvent.db.insertRow(
      session,
      ConversationEvent(
        workspaceId: request.workspaceId,
        conversationId: projected.id!,
        sequence: projected.eventSequence,
        eventId: const Uuid().v7(),
        actorUserId: userId,
        requestId: request.requestId,
        kind: ConversationEventType.toolDecisionRecorded,
        payloadJson: jsonEncode({
          'toolCallIds': entry.value.map((call) => call.stableId).toList(),
          'decision': request.decision,
        }),
        createdAt: now,
      ),
      transaction: transaction,
    );
    if (!shouldResume || execution == null) return;

    final languageCode = await _languageCodeForTurn(
      session,
      workspaceId: turn.workspaceId,
      turnId: turn.id!,
      transaction: transaction,
    );

    await ConversationExecution.db.updateRow(
      session,
      execution.copyWith(
        status: 'running',
        terminalAt: null,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    state.jobs.add(
      await _insertJob(
        session,
        workspaceId: turn.workspaceId,
        conversationId: turn.conversationId,
        turnId: turn.id,
        providerGrantId: turn.providerGrantId,
        sharingConsentRequired: turn.sharingConsentRequired,
        requestId: '${request.requestId}:${turn.requestId}',
        kind: ConversationJobKinds.turn,
        payloadJson: conversation_repo.conversationTurnJobPayload(
          turn.initiatorUserId,
          executionId: execution.stableId,
          a2uiSupportedComponents: request.a2uiSupportedComponents,
          languageCode: languageCode,
          parentTurnId: conversation_repo
              .conversationParentTurnIdForExecutionSettings(
                execution.settingsJson,
              ),
          parentToolCallId: conversation_repo
              .conversationParentToolCallIdForExecutionSettings(
                execution.settingsJson,
              ),
        ),
        now: now,
        transaction: transaction,
      ),
    );
  }

  Future<ConversationMutationResult> cancelTurn(
    Session session, {
    required String userId,
    required CancelTurnRequest request,
  }) async {
    String? cancelledConversationId;
    final result = await session.db.transaction((transaction) async {
      _requireId(request.requestId);
      await _lockActorWorkspaceMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final turn = await _requireTurnForMutation(
        session,
        userId: userId,
        workspaceId: request.workspaceId,
        turnId: request.turnId,
        expectedRevision: request.expectedTurnRevision,
        transaction: transaction,
      );
      if (ConversationStatuses.isTerminal(turn.status) ||
          turn.cancellationRequestedAt != null) {
        return _mutationResult(session, turn);
      }
      final now = DateTime.now().toUtc();
      final updated = await ConversationTurn.db.updateRow(
        session,
        turn.copyWith(
          status: ConversationStatuses.cancelRequested,
          cancellationRequestedAt: now,
          revision: turn.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      await _cancelQueuedTurnJobs(
        session,
        workspaceId: request.workspaceId,
        turnId: turn.id!,
        now: now,
        transaction: transaction,
      );
      await _cancelChildTurnJobs(
        session,
        workspaceId: request.workspaceId,
        parentTurnId: turn.id!,
        now: now,
        transaction: transaction,
      );
      await _cancelWaitingSubAgentTurnJobs(
        session,
        workspaceId: request.workspaceId,
        turnId: turn.id!,
        now: now,
        transaction: transaction,
      );
      final leasedJob = await _findLeasedTurnJob(
        session,
        workspaceId: request.workspaceId,
        turnId: turn.id!,
        transaction: transaction,
      );
      if (leasedJob != null) return _mutationResult(session, updated);
      await _cancelWaitingTurnToolCalls(
        session,
        workspaceId: request.workspaceId,
        turnId: turn.id!,
        userId: userId,
        now: now,
        transaction: transaction,
      );
      await _cancelAssistantMessage(
        session,
        turn: turn,
        now: now,
        transaction: transaction,
      );
      final cancelled = await ConversationTurn.db.updateRow(
        session,
        updated.copyWith(
          status: ConversationStatuses.cancelled,
          terminalAt: now,
          revision: updated.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      final conversation = await Conversation.db.findById(
        session,
        cancelled.conversationId,
        transaction: transaction,
      );
      cancelledConversationId = conversation?.stableId;
      return _mutationResult(session, cancelled);
    });
    if (cancelledConversationId != null) {
      await SyncWakeups.publishConversation(
        session,
        workspaceId: request.workspaceId,
        conversationId: cancelledConversationId!,
      );
    }
    return result;
  }

  Future<void> _cancelQueuedTurnJobs(
    Session session, {
    required int workspaceId,
    required int turnId,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final jobs = await ConversationJob.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.turnId.equals(turnId) &
          table.status.equals(ConversationJobStatuses.queued),
      transaction: transaction,
    );
    for (final job in jobs) {
      await ConversationJob.db.updateRow(
        session,
        job.copyWith(
          status: ConversationJobStatuses.cancelled,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelChildTurnJobs(
    Session session, {
    required int workspaceId,
    required int parentTurnId,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final jobs = await ConversationJob.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.kind.equals(ConversationJobKinds.turn),
      transaction: transaction,
    );
    for (final job in jobs) {
      if (conversation_repo.conversationParentTurnIdForJob(job.payloadJson) !=
          parentTurnId) {
        continue;
      }
      final parentToolCallId = conversation_repo
          .conversationParentToolCallIdForJob(job.payloadJson);
      if (parentToolCallId != null) {
        final parentCall = await ConversationToolCall.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(workspaceId) &
              table.stableId.equals(parentToolCallId),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        final workId = parentCall?.backgroundWorkStableId;
        if (parentCall != null && workId != null) {
          final work = await BackgroundWorkRecord.db.findFirstRow(
            session,
            where: (table) =>
                table.workspaceId.equals(workspaceId) &
                table.conversationId.equals(parentCall.conversationId) &
                table.conversationToolCallId.equals(parentCall.id) &
                table.stableId.equals(workId),
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
          if (work?.status == 'running' || work?.status == 'stopRequested') {
            // The worker needs to observe the parent cancellation and record
            // one terminal background-work event for this child.
            continue;
          }
        }
      }
      await _cancelChildJob(
        session,
        job,
        now: now,
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelWaitingSubAgentTurnJobs(
    Session session, {
    required int workspaceId,
    required int turnId,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final jobs = await ConversationJob.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.turnId.equals(turnId) &
          table.status.equals(ConversationJobStatuses.waitingForSubAgents),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final job in jobs) {
      await ConversationJob.db.updateRow(
        session,
        job.copyWith(
          status: ConversationJobStatuses.cancelled,
          leaseOwner: null,
          leaseToken: null,
          leaseExpiresAt: null,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<ConversationJob?> _findLeasedTurnJob(
    Session session, {
    required int workspaceId,
    required int turnId,
    required Transaction transaction,
  }) => ConversationJob.db.findFirstRow(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) &
        table.turnId.equals(turnId) &
        table.status.equals(ConversationJobStatuses.leased),
    transaction: transaction,
    lockMode: LockMode.forUpdate,
  );

  Future<void> _cancelWaitingTurnToolCalls(
    Session session, {
    required int workspaceId,
    required int turnId,
    required String userId,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final calls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.turnId.equals(turnId) &
          (table.status.equals('pending') |
              table.status.equals('awaitingSubAgents')),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final call in calls) {
      final projection = projectToolOutput(
        _cancelledSubAgentResult(call.resultJson),
      );
      await ConversationToolCall.db.updateRow(
        session,
        call.copyWith(
          decision: call.decision ?? 'deny',
          decisionByUserId: call.decisionByUserId ?? userId,
          decisionAt: call.decisionAt ?? now,
          status: 'cancelled',
          resultJson: projection.persistedText,
          revision: call.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelAssistantMessage(
    Session session, {
    required ConversationTurn turn,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final assistantId = turn.assistantMessageId;
    if (assistantId == null) return;
    final assistant = await ConversationMessage.db.findById(
      session,
      assistantId,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (assistant == null ||
        ConversationStatuses.isMessageTerminal(assistant.status)) {
      return;
    }
    await ConversationMessage.db.updateRow(
      session,
      assistant.copyWith(
        content: '',
        status: ConversationStatuses.cancelled,
        metadataJson: _cancelledMessageMetadata,
        revision: assistant.revision + 1,
        updatedAt: now,
      ),
      transaction: transaction,
    );
  }

  Future<void> _cancelChildJob(
    Session session,
    ConversationJob job, {
    required DateTime now,
    required Transaction transaction,
  }) async {
    final turnId = job.turnId;
    if (turnId == null) return;
    final turn = await ConversationTurn.db.findFirstRow(
      session,
      where: (table) =>
          table.id.equals(turnId) & table.workspaceId.equals(job.workspaceId),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (turn == null || ConversationStatuses.isTerminal(turn.status)) return;
    final lockedJob = await ConversationJob.db.findById(
      session,
      job.id!,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (lockedJob == null) return;
    if (lockedJob.status == ConversationJobStatuses.leased) {
      await ConversationTurn.db.updateRow(
        session,
        turn.copyWith(
          status: ConversationStatuses.cancelRequested,
          cancellationRequestedAt: now,
          revision: turn.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      return;
    }
    final assistant = turn.assistantMessageId == null
        ? null
        : await ConversationMessage.db.findById(
            session,
            turn.assistantMessageId!,
            transaction: transaction,
            lockMode: LockMode.forUpdate,
          );
    if (assistant != null) {
      await ConversationMessage.db.updateRow(
        session,
        assistant.copyWith(
          content: '',
          status: ConversationStatuses.cancelled,
          metadataJson: _cancelledMessageMetadata,
          revision: assistant.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
    final activeToolCalls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.turnId.equals(turn.id) &
          (table.status.equals('pending') |
              table.status.equals('running') |
              table.status.equals('awaitingSubAgents')),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final toolCall in activeToolCalls) {
      final projection = projectToolOutput(
        _cancelledSubAgentResult(toolCall.resultJson),
      );
      await ConversationToolCall.db.updateRow(
        session,
        toolCall.copyWith(
          decision: toolCall.decision ?? 'deny',
          decisionByUserId: toolCall.decisionByUserId ?? turn.initiatorUserId,
          decisionAt: toolCall.decisionAt ?? now,
          status: 'cancelled',
          resultJson: projection.persistedText,
          revision: toolCall.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
    await ConversationTurn.db.updateRow(
      session,
      turn.copyWith(
        status: ConversationStatuses.cancelled,
        terminalAt: now,
        revision: turn.revision + 1,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    await ConversationJob.db.updateRow(
      session,
      lockedJob.copyWith(
        status: ConversationJobStatuses.cancelled,
        leaseOwner: null,
        leaseToken: null,
        leaseExpiresAt: null,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    final conversation = await Conversation.db.findFirstRow(
      session,
      where: (table) =>
          table.id.equals(job.conversationId) &
          table.workspaceId.equals(job.workspaceId),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (conversation == null || conversation.activeExecutionId == null) return;
    final execution = await ConversationExecution.db.findById(
      session,
      conversation.activeExecutionId!,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (execution == null ||
        ConversationStatuses.isTerminal(execution.status)) {
      return;
    }
    await ConversationExecution.db.updateRow(
      session,
      execution.copyWith(
        status: ConversationStatuses.cancelled,
        terminalAt: now,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    await Conversation.db.updateRow(
      session,
      conversation.copyWith(
        executionState: 'idle',
        activeExecutionId: null,
        eventSequence: conversation.eventSequence + 1,
        projectionRevision: conversation.projectionRevision + 1,
        updatedAt: now,
      ),
      transaction: transaction,
    );
    await ConversationEvent.db.insertRow(
      session,
      ConversationEvent(
        workspaceId: job.workspaceId,
        conversationId: conversation.id!,
        sequence: conversation.eventSequence + 1,
        eventId: const Uuid().v7(),
        actorUserId: turn.initiatorUserId,
        requestId: job.requestId,
        kind: ConversationEventType.executionStopped,
        payloadJson: jsonEncode({
          'executionId': execution.stableId,
          'status': ConversationStatuses.cancelled,
        }),
        createdAt: now,
      ),
      transaction: transaction,
    );
  }

  String _cancelledSubAgentResult(String? source) {
    if (source == null) {
      return jsonEncode(const {
        'status': 'cancelled',
        'content': _subAgentCancelledMessage,
      });
    }
    try {
      final decoded = jsonDecode(source);
      if (decoded is Map && decoded['children'] is List) {
        return jsonEncode({
          'children': [
            for (final child in (decoded['children'] as List).whereType<Map>())
              {
                'conversationId': child['conversationId'],
                'status': 'cancelled',
                'content': _subAgentCancelledMessage,
                if (child['agentId'] is String) 'agentId': child['agentId'],
              },
          ],
        });
      }
      if (decoded is Map && decoded['conversationId'] is String) {
        return jsonEncode({
          'conversationId': decoded['conversationId'],
          'status': 'cancelled',
          'content': _subAgentCancelledMessage,
          if (decoded['agentId'] is String) 'agentId': decoded['agentId'],
        });
      }
    } on Object catch (_) {}
    return jsonEncode(const {
      'status': 'cancelled',
      'content': _subAgentCancelledMessage,
    });
  }

  Future<ConversationSnapshot> restoreCompactionCheckpoint(
    Session session, {
    required String userId,
    required RestoreConversationCheckpointRequest request,
  }) async {
    await _mutate<ConversationMutationResult>(
      session,
      userId: userId,
      workspaceId: request.workspaceId,
      endpoint: 'conversation.restoreCompactionCheckpoint',
      requestId: request.requestId,
      requestBody: request.toJson(),
      decode: ConversationMutationResult.fromJson,
      run: (transaction, now) async {
        final conversation = await _repository.findConversationByStableId(
          session,
          workspaceId: request.workspaceId,
          conversationId: request.conversationId,
          transaction: transaction,
          lock: true,
        );
        if (conversation == null) _fail(ConversationErrorCode.notFound);
        if (conversation.revision != request.expectedConversationRevision) {
          _fail(ConversationErrorCode.staleRevision);
        }
        if (conversation.executionState != 'idle' ||
            conversation.activeExecutionId != null ||
            await _repository.hasActiveMutation(
              session,
              workspaceId: request.workspaceId,
              conversationId: conversation.id!,
              transaction: transaction,
            )) {
          _fail(ConversationErrorCode.checkpointRestoreConflict);
        }
        final checkpoint = await ConversationMessage.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.conversationId.equals(conversation.id!) &
              table.stableId.equals(request.checkpointMessageId) &
              table.role.equals('system') &
              table.status.equals('sent'),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (checkpoint == null ||
            _tryDecodeJson(checkpoint.metadataJson ?? '') is! Map ||
            (_tryDecodeJson(checkpoint.metadataJson ?? '')
                    as Map)['isCompactionSummary'] !=
                true) {
          _fail(ConversationErrorCode.checkpointRestoreConflict);
        }
        final unresolvedCalls = await ConversationToolCall.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.conversationId.equals(conversation.id!) &
              table.status.inSet(_transientToolCallStatuses),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (unresolvedCalls != null) {
          _fail(ConversationErrorCode.checkpointRestoreConflict);
        }
        final activeTurns = await ConversationTurn.db.findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(request.workspaceId) &
              table.conversationId.equals(conversation.id!) &
              table.status.inSet(_transientMessageStatuses),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        if (activeTurns != null) {
          _fail(ConversationErrorCode.checkpointRestoreConflict);
        }
        final updated = await Conversation.db.updateRow(
          session,
          conversation.copyWith(
            activeCompactionCheckpointId: request.checkpointMessageId,
            revision: conversation.revision + 1,
            projectionRevision: conversation.projectionRevision + 1,
            eventSequence: conversation.eventSequence + 1,
            updatedAt: now,
          ),
          transaction: transaction,
        );
        await ConversationEvent.db.insertRow(
          session,
          ConversationEvent(
            workspaceId: request.workspaceId,
            conversationId: conversation.id!,
            sequence: updated.eventSequence,
            eventId: const Uuid().v7(),
            actorUserId: userId,
            requestId: request.requestId,
            kind: ConversationEventType.settingsChanged,
            payloadJson: jsonEncode({
              'activeCompactionCheckpointId': request.checkpointMessageId,
            }),
            createdAt: now,
          ),
          transaction: transaction,
        );
        return _Mutation(
          ConversationMutationResult(
            conversationId: updated.stableId,
            revision: updated.revision,
            status: 'checkpointRestored',
          ),
          'checkpointRestored',
          updated.stableId,
        );
      },
    );
    return getConversationSnapshot(
      session,
      userId: userId,
      request: GetConversationRequest(
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
      ),
    );
  }

  Future<ConversationMutationResult> compact(
    Session session, {
    required String userId,
    required CompactConversationRequest request,
  }) async {
    late ConversationJob job;
    final result = await session.db.transaction((transaction) async {
      _requireId(request.requestId);
      await _lockActorWorkspaceMember(
        session,
        workspaceId: request.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final conversation = await _repository.findConversationByStableId(
        session,
        workspaceId: request.workspaceId,
        conversationId: request.conversationId,
        transaction: transaction,
        lock: true,
      );
      if (conversation == null) _fail(ConversationErrorCode.notFound);
      final existing = await ConversationJob.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(request.workspaceId) &
            table.requestId.equals(request.requestId) &
            table.kind.equals(ConversationJobKinds.compact),
        transaction: transaction,
      );
      if (existing != null) {
        if (existing.conversationId != conversation.id ||
            existing.providerGrantId != request.providerGrantId) {
          _fail(ConversationErrorCode.idempotencyConflict);
        }
        job = existing;
        return ConversationMutationResult(
          conversationId: conversation.stableId,
          revision: conversation.revision,
          status: existing.status,
        );
      }
      if (conversation.revision != request.expectedConversationRevision) {
        _fail(ConversationErrorCode.staleRevision);
      }
      final grantId = request.providerGrantId;
      if (grantId != null) {
        await _requireProviderGrant(
          session,
          grantId,
          conversation,
          userId,
          transaction,
        );
      }
      if (await _repository.hasActiveMutation(
        session,
        workspaceId: request.workspaceId,
        conversationId: conversation.id!,
        transaction: transaction,
      )) {
        _fail(ConversationErrorCode.turnConflict);
      }
      final now = DateTime.now().toUtc();
      job = await _insertJob(
        session,
        workspaceId: request.workspaceId,
        conversationId: conversation.id!,
        requestId: request.requestId,
        kind: ConversationJobKinds.compact,
        providerGrantId: request.providerGrantId,
        payloadJson: conversation_repo.conversationTurnJobPayload(userId),
        now: now,
        transaction: transaction,
      );
      final updated = await Conversation.db.updateRow(
        session,
        conversation.copyWith(
          revision: conversation.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
      return ConversationMutationResult(
        conversationId: updated.stableId,
        revision: updated.revision,
        status: ConversationJobStatuses.queued,
      );
    });
    await _publishConversationJob(session, job);
    return result;
  }

  Future<void> _requireActiveParentTurn(
    Session session, {
    required int workspaceId,
    required int parentTurnId,
    required Transaction transaction,
  }) async {
    final parent = await _repository.findTurn(
      session,
      workspaceId: workspaceId,
      turnId: parentTurnId,
      transaction: transaction,
      lock: true,
    );
    if (parent == null ||
        parent.cancellationRequestedAt != null ||
        ConversationStatuses.isTerminal(parent.status)) {
      throw const ConversationCancelledException();
    }
  }

  Future<ConversationTurn> _requireTurnForMutation(
    Session session, {
    required String userId,
    required int workspaceId,
    required String turnId,
    int? expectedRevision,
    required Transaction transaction,
    bool initiatorOnly = false,
  }) async {
    final turn = await _repository.findTurnByStableId(
      session,
      workspaceId: workspaceId,
      turnId: turnId,
      transaction: transaction,
      lock: true,
    );
    if (turn == null) _fail(ConversationErrorCode.notFound);
    await _requireTurnMutationAuthorization(
      session,
      userId: userId,
      workspaceId: workspaceId,
      turn: turn,
      transaction: transaction,
      initiatorOnly: initiatorOnly,
    );
    if (expectedRevision != null && turn.revision != expectedRevision) {
      _fail(ConversationErrorCode.staleRevision);
    }
    return turn;
  }

  Future<void> _requireTurnMutationAuthorization(
    Session session, {
    required String userId,
    required int workspaceId,
    required ConversationTurn turn,
    required Transaction transaction,
    bool initiatorOnly = false,
  }) async {
    final member = await _requireMember(
      session,
      workspaceId: workspaceId,
      userId: userId,
      transaction: transaction,
    );
    final canCancelAny =
        member.role == WorkspaceRoles.owner ||
        member.role == WorkspaceRoles.admin;
    if (turn.initiatorUserId != userId && (initiatorOnly || !canCancelAny)) {
      _fail(ConversationErrorCode.permissionDenied);
    }
  }

  Future<WorkspaceMember> _requireMember(
    Session session, {
    required int workspaceId,
    required String userId,
    Transaction? transaction,
  }) async {
    final member = await WorkspaceMember.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.userId.equals(userId) &
          table.removedAt.equals(null),
      transaction: transaction,
    );
    if (member == null) _fail(ConversationErrorCode.permissionDenied);
    return member;
  }

  Future<T> _withActiveWorkspaceRead<T>(
    Session session, {
    required int workspaceId,
    required String userId,
    required Future<T> Function(Transaction transaction) read,
  }) => session.db.transaction((transaction) async {
    await _lockActorWorkspaceMember(
      session,
      workspaceId: workspaceId,
      userId: userId,
      transaction: transaction,
    );
    return await read(transaction);
  });

  Future<WorkspaceMember> _lockActorWorkspaceMember(
    Session session, {
    required int workspaceId,
    required String userId,
    required Transaction transaction,
  }) async {
    final authUser = await const AuthUserLock().lock(
      session,
      userId: userId,
      transaction: transaction,
    );
    if (authUser == null) _fail(ConversationErrorCode.permissionDenied);
    final workspace = await CloudWorkspace.db.findById(
      session,
      workspaceId,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (workspace == null) _fail(ConversationErrorCode.permissionDenied);
    if (workspace.erasureRequestedAt != null) {
      _fail(ConversationErrorCode.permissionDenied);
    }
    if (workspace.deletedAt != null) _fail(ConversationErrorCode.notFound);
    return _requireMember(
      session,
      workspaceId: workspaceId,
      userId: userId,
      transaction: transaction,
    );
  }

  Future<ConversationTurn> _bindDecisionGrant(
    Session session,
    int grantId,
    Conversation conversation,
    ConversationTurn turn,
    String userId,
    Transaction transaction,
  ) async {
    await _requireProviderGrant(
      session,
      grantId,
      conversation,
      userId,
      transaction,
    );
    final existingGrantId = turn.providerGrantId;
    if (existingGrantId == null) {
      if (turn.sharingConsentRequired || turn.initiatorUserId != userId) {
        _fail(ConversationErrorCode.permissionDenied);
      }
      return ConversationTurn.db.updateRow(
        session,
        turn.copyWith(providerGrantId: grantId, sharingConsentRequired: true),
        transaction: transaction,
      );
    }
    final existingGrant = await CloudProviderGrant.db.findById(
      session,
      existingGrantId,
      transaction: transaction,
    );
    if (existingGrant == null) _fail(ConversationErrorCode.permissionDenied);
    await _requireMember(
      session,
      workspaceId: conversation.workspaceId,
      userId: existingGrant.userId,
      transaction: transaction,
    );
    await _requireProviderGrant(
      session,
      existingGrantId,
      conversation,
      existingGrant.userId,
      transaction,
    );
    if (turn.additionalSharingConsentRequired &&
        (turn.additionalProviderGrantIds == null ||
            turn.additionalProviderGrantIds!.isEmpty)) {
      _fail(ConversationErrorCode.permissionDenied);
    }
    if (existingGrantId == grantId) return turn;
    final additionalGrantIds = <int>{
      ...?turn.additionalProviderGrantIds,
      grantId,
    };
    return ConversationTurn.db.updateRow(
      session,
      turn.copyWith(
        additionalProviderGrantIds: additionalGrantIds.toList(),
        additionalSharingConsentRequired: true,
      ),
      transaction: transaction,
    );
  }

  Future<void> _requireProviderGrant(
    Session session,
    int grantId,
    Conversation conversation,
    String userId,
    Transaction transaction,
  ) async {
    final grant = await CloudProviderGrant.db.findById(
      session,
      grantId,
      transaction: transaction,
    );
    final selectionId = conversation.modelId;
    final selection = selectionId == null
        ? null
        : await const VirtualWorkspaceModelSelectionResolver().resolve(
            session,
            workspaceId: conversation.workspaceId,
            selectionId: selectionId,
            transaction: transaction,
          );
    final route = selection == null
        ? null
        : cloudProviderRoute(selection.connection, selection.model.modelId);
    if (grant == null ||
        grant.workspaceId != conversation.workspaceId ||
        grant.userId != userId ||
        grant.revokedAt != null ||
        grant.scopeRevision != cloudProviderScopeRevision ||
        route == null ||
        grant.routeRevision != route.revision ||
        grant.recipient != route.recipient) {
      _fail(ConversationErrorCode.permissionDenied);
    }
  }

  Future<ConversationJob> _insertJob(
    Session session, {
    required int workspaceId,
    required int conversationId,
    required String requestId,
    required String kind,
    required DateTime now,
    required Transaction transaction,
    int? turnId,
    int? providerGrantId,
    bool sharingConsentRequired = false,
    String? payloadJson,
  }) => ConversationJob.db.insertRow(
    session,
    ConversationJob(
      workspaceId: workspaceId,
      conversationId: conversationId,
      turnId: turnId,
      providerGrantId: providerGrantId,
      sharingConsentRequired: sharingConsentRequired || providerGrantId != null,
      requestId: requestId,
      kind: kind,
      payloadJson: payloadJson,
      status: ConversationJobStatuses.queued,
      attempt: 0,
      maxAttempts: 3,
      availableAt: now,
      createdAt: now,
      updatedAt: now,
    ),
    transaction: transaction,
  );

  Future<StartTurnResult> _startResult(
    Session session,
    ConversationTurn turn,
  ) async {
    final userMessage = await _repository.findMessage(
      session,
      workspaceId: turn.workspaceId,
      messageId: turn.userMessageId!,
    );
    final assistantMessage = await _repository.findMessage(
      session,
      workspaceId: turn.workspaceId,
      messageId: turn.assistantMessageId!,
    );
    if (userMessage == null || assistantMessage == null) {
      _fail(ConversationErrorCode.notFound);
    }
    return StartTurnResult(
      turnId: turn.requestId,
      userMessageId: userMessage.stableId,
      assistantMessageId: assistantMessage.stableId,
      acceptedSequence: turn.acceptedSequence,
      turnRevision: turn.revision,
      status: turn.status,
    );
  }

  Future<ConversationMutationResult> _mutationResult(
    Session session,
    ConversationTurn turn,
  ) async {
    final conversation = await _repository.findConversation(
      session,
      workspaceId: turn.workspaceId,
      conversationId: turn.conversationId,
    );
    if (conversation == null) _fail(ConversationErrorCode.notFound);
    return ConversationMutationResult(
      turnId: turn.requestId,
      conversationId: conversation.stableId,
      revision: turn.revision,
      status: turn.status,
    );
  }

  Future<Conversation> _requireConversation(
    Session session,
    int workspaceId,
    String conversationId, {
    Transaction? transaction,
  }) async {
    final conversation = await _repository.findConversationByStableId(
      session,
      workspaceId: workspaceId,
      conversationId: conversationId,
      transaction: transaction,
    );
    if (conversation == null) _fail(ConversationErrorCode.notFound);
    return conversation;
  }

  Future<ConversationPage> _page(
    Session session, {
    required ListConversationsRequest request,
    Transaction? transaction,
  }) async {
    final selectedLabelIds = request.labelIds?.toSet() ?? const <String>{};
    if (selectedLabelIds.length > _maxSelectedConversationLabels) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final matchingConversationIds = selectedLabelIds.isEmpty
        ? null
        : await _repository.conversationIdsForLabels(
            session,
            workspaceId: request.workspaceId,
            labelStableIds: selectedLabelIds,
            transaction: transaction,
          );
    if (matchingConversationIds?.isEmpty == true) {
      return ConversationPage(conversations: const [], nextCursor: null);
    }
    final cursor = _decodeCursor(request.cursor);
    final conversations = await _repository.listConversations(
      session,
      workspaceId: request.workspaceId,
      conversationIds: matchingConversationIds,
      search: request.search,
      beforeIsPinned: cursor?.isPinned,
      beforeUpdatedAt: cursor?.updatedAt,
      beforeStableId: cursor?.stableId,
      limit: request.limit + 1,
      offset: request.offset ?? 0,
      transaction: transaction,
    );
    final hasMore = conversations.length > request.limit;
    final page = conversations.take(request.limit).toList();
    final labelsByConversationId = await _conversationLabelsForPage(
      session,
      workspaceId: request.workspaceId,
      conversations: page,
      transaction: transaction,
    );
    return ConversationPage(
      conversations: page
          .map(
            (conversation) => _summary(
              conversation,
              labels: labelsByConversationId[conversation.id] ?? const [],
            ),
          )
          .toList(),
      nextCursor: hasMore && page.isNotEmpty ? _encodeCursor(page.last) : null,
    );
  }

  Future<Map<int, List<ConversationLabelSummary>>> _conversationLabelsForPage(
    Session session, {
    required int workspaceId,
    required List<Conversation> conversations,
    required Transaction? transaction,
  }) async {
    if (conversations.isEmpty) return const {};
    final assignments = await ConversationLabelAssignment.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.inSet(
            conversations.map((conversation) => conversation.id!).toSet(),
          ),
      transaction: transaction,
    );
    if (assignments.isEmpty) return const {};
    final labelsById = {
      for (final label in await ConversationLabel.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.id.inSet(assignments.map((row) => row.labelId).toSet()),
        orderBy: (table) => table.normalizedName,
        transaction: transaction,
      ))
        label.id!: _labelSummary(label),
    };
    final result = <int, List<ConversationLabelSummary>>{};
    for (final assignment in assignments) {
      final label = labelsById[assignment.labelId];
      if (label == null) continue;
      result.putIfAbsent(assignment.conversationId, () => []).add(label);
    }
    return result;
  }

  _ConversationCursor? _decodeCursor(String? value) {
    if (value == null) return null;
    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(value))),
      );
      if (decoded is! Map<String, dynamic> ||
          decoded['updatedAt'] is! String ||
          decoded['stableId'] is! String ||
          (decoded['isPinned'] != null && decoded['isPinned'] is! bool)) {
        _fail(ConversationErrorCode.validationFailed);
      }
      return _ConversationCursor(
        DateTime.parse(decoded['updatedAt'] as String).toUtc(),
        decoded['stableId'] as String,
        decoded['isPinned'] as bool?,
      );
    } on FormatException {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  String _encodeCursor(Conversation conversation) => base64Url.encode(
    utf8.encode(
      jsonEncode({
        'isPinned': conversation.isPinned,
        'updatedAt': conversation.updatedAt.toIso8601String(),
        'stableId': conversation.stableId,
      }),
    ),
  );

  Future<String> _copyConversationTitle(
    Session session, {
    required int workspaceId,
    required Conversation source,
    required Transaction transaction,
    String suffix = 'Copy',
  }) async {
    final sourceTitle = source.title?.trim();
    if (sourceTitle == null || sourceTitle.isEmpty) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final titles = (await _repository.listConversations(
      session,
      workspaceId: workspaceId,
      transaction: transaction,
    )).map((conversation) => conversation.title).whereType<String>().toSet();

    for (var index = 1; ; index++) {
      final candidate = index == 1
          ? '$sourceTitle $suffix'
          : '$sourceTitle $suffix $index';
      if (!titles.contains(candidate)) return candidate;
    }
  }

  Future<List<ConversationMessage>> _effectiveMessages(
    Session session, {
    required Conversation source,
    Transaction? transaction,
  }) async {
    final messages = <ConversationMessage>[];
    if (source.forkSourceConversationId != null &&
        source.forkMaterializedAt == null) {
      final parent = await _repository.findConversationByStableId(
        session,
        workspaceId: source.workspaceId,
        conversationId: source.forkSourceConversationId!,
        transaction: transaction,
      );
      if (parent != null) {
        final inherited = await _durableMessages(
          session,
          messages: await _effectiveMessages(
            session,
            source: parent,
            transaction: transaction,
          ),
          workspaceId: source.workspaceId,
          transaction: transaction,
        );
        final boundary = source.forkThroughMessageId;
        if (boundary != null) {
          final boundaryIndex = inherited.indexWhere(
            (message) => message.stableId == boundary,
          );
          if (boundaryIndex < 0) {
            _fail(ConversationErrorCode.validationFailed);
          }
          inherited.removeRange(boundaryIndex + 1, inherited.length);
        }
        messages.addAll(inherited);
      }
    }
    messages.addAll(
      await ConversationMessage.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(source.workspaceId) &
            table.conversationId.equals(source.id!),
        orderBy: (table) => table.id,
        transaction: transaction,
      ),
    );
    return messages..sort((left, right) {
      final created = left.createdAt.compareTo(right.createdAt);
      return created == 0 ? left.id!.compareTo(right.id!) : created;
    });
  }

  bool _isDurableMessage(ConversationMessage message) =>
      message.pendingOrder == null &&
      !_transientMessageStatuses.contains(message.status) &&
      _isTerminalMessage(message);

  bool _canBookmark(ConversationMessage message) =>
      (message.role == 'user' || message.role == 'assistant') &&
      (message.kind == 'text' || message.kind == 'image') &&
      message.status == ConversationStatuses.completed &&
      _isDurableMessage(message);

  Future<ConversationMessage> _bookmarkSourceMessage(
    Session session, {
    required Conversation source,
    required ({String sourceConversationId, String messageId}) sourceIds,
    required Transaction transaction,
  }) async {
    _requireId(sourceIds.messageId);
    _requireId(sourceIds.sourceConversationId);
    final visibleMessage = (await _effectiveMessages(
      session,
      source: source,
      transaction: transaction,
    )).where((message) => message.stableId == sourceIds.messageId).firstOrNull;
    if (visibleMessage == null || !_canBookmark(visibleMessage)) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final owningConversation = await Conversation.db.findById(
      session,
      visibleMessage.conversationId,
      transaction: transaction,
    );
    if (owningConversation?.stableId != sourceIds.sourceConversationId ||
        owningConversation?.deletedAt != null) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return visibleMessage;
  }

  Future<List<ConversationMessage>> _durableMessages(
    Session session, {
    required List<ConversationMessage> messages,
    required int workspaceId,
    Transaction? transaction,
  }) async {
    if (messages.isEmpty) return const [];
    final transientToolMessageIds =
        (await _repository.listToolCallsByTurnIds(
              session,
              workspaceId: workspaceId,
              turnIds: messages
                  .map((message) => message.turnId)
                  .whereType<int>(),
              transaction: transaction,
            ))
            .where((call) => _transientToolCallStatuses.contains(call.status))
            .map((call) => call.messageId)
            .toSet();

    return messages
        .where(
          (message) =>
              _isDurableMessage(message) &&
              !transientToolMessageIds.contains(message.id),
        )
        .toList();
  }

  bool _isTerminalMessage(ConversationMessage message) =>
      ConversationStatuses.isMessageTerminal(message.status);

  Future<String?> _automaticForkBoundary(
    Session session, {
    required Conversation source,
    required List<ConversationMessage> messages,
    required List<ConversationMessage> durableMessages,
    Transaction? transaction,
  }) async {
    final durableIds = durableMessages
        .map((message) => message.id)
        .whereType<int>()
        .toSet();
    final activeIndex = await _automaticForkActiveIndex(
      session,
      source: source,
      messages: messages,
      durableIds: durableIds,
      transaction: transaction,
    );

    if (activeIndex < 0) {
      return durableMessages.lastOrNull?.stableId;
    }
    final turnStart = await _automaticForkTurnStart(
      session,
      messages: messages,
      activeIndex: activeIndex,
      transaction: transaction,
    );
    return _lastDurableAssistantId(
      messages,
      turnStart: turnStart,
      durableIds: durableIds,
    );
  }

  Future<int> _automaticForkActiveIndex(
    Session session, {
    required Conversation source,
    required List<ConversationMessage> messages,
    required Set<int> durableIds,
    Transaction? transaction,
  }) async {
    var activeIndex = messages.indexWhere(
      (message) => message.id == null || !durableIds.contains(message.id),
    );
    final executionId = source.activeExecutionId;
    if (executionId == null) return activeIndex;
    final execution = await ConversationExecution.db.findById(
      session,
      executionId,
      transaction: transaction,
    );
    final assistantId = execution?.assistantMessageId;
    final executionAssistantIndex = assistantId == null
        ? null
        : messages.indexWhere((message) => message.id == assistantId);
    if (executionAssistantIndex != null && executionAssistantIndex >= 0) {
      if (activeIndex < 0 || executionAssistantIndex < activeIndex) {
        activeIndex = executionAssistantIndex;
      }
    } else if (activeIndex < 0) {
      activeIndex = messages.length;
    }
    return activeIndex;
  }

  Future<int> _automaticForkTurnStart(
    Session session, {
    required List<ConversationMessage> messages,
    required int activeIndex,
    Transaction? transaction,
  }) async {
    var turnStart = activeIndex;
    if (activeIndex >= messages.length) return turnStart;
    final activeMessage = messages[activeIndex];
    if (activeMessage.turnId case final turnId?) {
      final turn = await ConversationTurn.db.findById(
        session,
        turnId,
        transaction: transaction,
      );
      final userMessageId = turn?.userMessageId;
      final userIndex = userMessageId == null
          ? -1
          : messages.indexWhere((message) => message.id == userMessageId);
      if (userIndex >= 0 && userIndex < turnStart) turnStart = userIndex;
    }
    if (turnStart == activeIndex &&
        activeMessage.role != 'user' &&
        activeIndex > 0 &&
        messages[activeIndex - 1].role == 'user') {
      turnStart--;
    }
    return turnStart;
  }

  String? _lastDurableAssistantId(
    List<ConversationMessage> messages, {
    required int turnStart,
    required Set<int> durableIds,
  }) {
    for (var index = turnStart - 1; index >= 0; index--) {
      final candidate = messages[index];
      if (candidate.role == 'assistant' &&
          candidate.id != null &&
          durableIds.contains(candidate.id)) {
        return candidate.stableId;
      }
    }
    return null;
  }

  Future<void> _copyConversationResources(
    Session session, {
    required int workspaceId,
    required Conversation source,
    required Conversation fork,
    required Transaction transaction,
  }) async {
    final resources = await WorkspaceResource.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.deletedAt.equals(null) &
          table.resourceKind.inSet({
            WorkspaceResourceKind.conversationToolSelection,
            WorkspaceResourceKind.conversationSkillSelection,
          }),
      transaction: transaction,
    );
    for (final resource in resources) {
      Map<String, dynamic> data;
      try {
        final decoded = jsonDecode(resource.data);
        if (decoded is! Map) continue;
        data = Map<String, dynamic>.from(decoded);
      } on Object {
        continue;
      }
      if (data['conversationId'] != source.stableId) continue;
      final suffix = resource.resourceId.startsWith('${source.stableId}:')
          ? resource.resourceId.substring(source.stableId.length + 1)
          : resource.resourceId;
      final resourceId = '${fork.stableId}:$suffix';
      data['id'] = resourceId;
      data['conversationId'] = fork.stableId;
      await WorkspaceResource.db.insertRow(
        session,
        WorkspaceResource(
          workspaceId: workspaceId,
          resourceKind: resource.resourceKind,
          resourceId: resourceId,
          data: jsonEncode(data),
          revision: 1,
          createdAt: resource.createdAt,
          updatedAt: resource.updatedAt,
        ),
        transaction: transaction,
      );
    }
  }

  Future<Map<String, String>> _materializeFork(
    Session session, {
    required _ForkMaterializationContext context,
  }) async {
    final sourceMessages = await _materializeForkSourceMessages(
      session,
      context,
    );
    final sourceTurns = await ConversationTurn.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(context.source.workspaceId) &
          table.id.inSet(
            sourceMessages
                .map((message) => message.turnId)
                .whereType<int>()
                .toSet(),
          ),
      transaction: context.transaction,
    );
    final detachedToolCallIdsByMessageId = await _detachedBackgroundToolCallIds(
      session,
      context,
      sourceMessages,
    );
    final copies = (
      sourceMessages: sourceMessages,
      targetBySourceId: <int, ConversationMessage>{},
      turnIds: <int, int>{},
      messageIds: <int, int>{},
      stableMessageIds: <String, String>{},
      detachedToolCallIdsByMessageId: detachedToolCallIdsByMessageId,
    );
    await _copyForkMessages(session, context, copies);
    await _copyForkTurns(session, context, sourceTurns, copies);
    await _updateForkMessageReferences(session, context, copies);
    await _copyForkToolCalls(session, context, copies);
    final materialized = await Conversation.db.updateRow(
      session,
      context.fork.copyWith(
        forkThroughMessageId: context.fork.forkThroughMessageId == null
            ? null
            : copies.stableMessageIds[context.fork.forkThroughMessageId!] ??
                  context.fork.forkThroughMessageId,
        activeCompactionCheckpointId:
            context.fork.activeCompactionCheckpointId == null
            ? null
            : copies.stableMessageIds[context
                  .fork
                  .activeCompactionCheckpointId!],
        forkMaterializedAt: context.now,
        revision: context.fork.revision + 1,
        projectionRevision: context.fork.projectionRevision + 1,
        eventSequence: context.fork.eventSequence + 1,
        updatedAt: context.now,
      ),
      transaction: context.transaction,
    );
    await ConversationEvent.db.insertRow(
      session,
      ConversationEvent(
        workspaceId: context.fork.workspaceId,
        conversationId: context.fork.id!,
        sequence: materialized.eventSequence,
        eventId: const Uuid().v7(),
        actorUserId: context.actorUserId,
        requestId: context.requestId,
        kind: ConversationEventType.settingsChanged,
        payloadJson: jsonEncode({'forkMaterialized': true}),
        createdAt: context.now,
      ),
      transaction: context.transaction,
    );
    return copies.stableMessageIds;
  }

  Future<List<ConversationMessage>> _materializeForkSourceMessages(
    Session session,
    _ForkMaterializationContext context,
  ) async {
    final sourceMessages = await _durableMessages(
      session,
      messages: await _effectiveMessages(
        session,
        source: context.source,
        transaction: context.transaction,
      ),
      workspaceId: context.source.workspaceId,
      transaction: context.transaction,
    );
    final boundary =
        context.boundaryOverride ?? context.fork.forkThroughMessageId;
    if (context.boundaryWasCaptured && boundary == null) {
      sourceMessages.clear();
    }
    if (boundary != null) {
      final boundaryIndex = sourceMessages.indexWhere(
        (message) => message.stableId == boundary,
      );
      if (boundaryIndex < 0) _fail(ConversationErrorCode.validationFailed);
      sourceMessages.removeRange(boundaryIndex + 1, sourceMessages.length);
    }
    return sourceMessages;
  }

  Future<Map<int, Set<String>>> _detachedBackgroundToolCallIds(
    Session session,
    _ForkMaterializationContext context,
    List<ConversationMessage> sourceMessages,
  ) => _repository.listBackgroundWorkToolCallIdsByMessageId(
    session,
    workspaceId: context.source.workspaceId,
    messages: sourceMessages,
    transaction: context.transaction,
  );

  Future<void> _copyForkMessages(
    Session session,
    _ForkMaterializationContext context,
    _ForkCopies copies,
  ) async {
    final referencesByMessage = <int, List<ObjectReference>>{};
    final sourceIds = copies.sourceMessages
        .map((message) => message.id!)
        .toList();
    for (var offset = 0; offset < sourceIds.length; offset += 500) {
      final references = await ObjectReference.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(context.source.workspaceId) &
            table.messageId.inSet(sourceIds.skip(offset).take(500).toSet()) &
            table.deletedAt.equals(null),
        transaction: context.transaction,
      );
      for (final reference in references) {
        (referencesByMessage[reference.messageId] ??= []).add(reference);
      }
    }
    for (var offset = 0; offset < copies.sourceMessages.length; offset += 200) {
      final sources = copies.sourceMessages.skip(offset).take(200).toList();
      final pending = [
        for (final message in sources)
          ConversationMessage(
            workspaceId: context.fork.workspaceId,
            conversationId: context.fork.id!,
            stableId: const Uuid().v7(),
            role: message.role,
            kind: message.kind,
            status: message.status,
            content: message.content,
            metadataJson: conversation_repo.forkSafeConversationMetadataJson(
              message.metadataJson,
              copies.detachedToolCallIdsByMessageId[message.id] ?? const {},
            ),
            compactedThroughMessageId: null,
            revision: message.revision,
            createdAt: message.createdAt,
            updatedAt: message.updatedAt,
          ),
      ];
      final inserted = await ConversationMessage.db.insert(
        session,
        pending,
        transaction: context.transaction,
      );
      final byStableId = {for (final copy in inserted) copy.stableId: copy};
      final references = <ObjectReference>[];
      for (var index = 0; index < sources.length; index++) {
        final message = sources[index];
        final copy = byStableId[pending[index].stableId]!;
        copies.messageIds[message.id!] = copy.id!;
        copies.stableMessageIds[message.stableId] = copy.stableId;
        copies.targetBySourceId[message.id!] = copy;
        for (final reference
            in referencesByMessage[message.id] ?? <ObjectReference>[]) {
          references.add(
            ObjectReference(
              workspaceId: context.fork.workspaceId,
              objectId: reference.objectId,
              messageId: copy.id!,
              createdAt: reference.createdAt,
            ),
          );
        }
      }
      for (var start = 0; start < references.length; start += 200) {
        await ObjectReference.db.insert(
          session,
          references.skip(start).take(200).toList(),
          transaction: context.transaction,
        );
      }
    }
  }

  Future<void> _copyForkTurns(
    Session session,
    _ForkMaterializationContext context,
    List<ConversationTurn> sourceTurns,
    _ForkCopies copies,
  ) async {
    final sourceByRequest = <String, int>{};
    final pending = <ConversationTurn>[];
    for (final turn in sourceTurns) {
      if (!ConversationStatuses.isTerminal(turn.status)) continue;
      final requestId = const Uuid().v7();
      sourceByRequest[requestId] = turn.id!;
      pending.add(
        ConversationTurn(
          workspaceId: context.fork.workspaceId,
          conversationId: context.fork.id!,
          requestId: requestId,
          requestHash: turn.requestHash,
          initiatorUserId: turn.initiatorUserId,
          userMessageId: copies.messageIds[turn.userMessageId],
          assistantMessageId: copies.messageIds[turn.assistantMessageId],
          status: turn.status,
          revision: turn.revision,
          acceptedSequence: turn.acceptedSequence,
          cancellationRequestedAt: turn.cancellationRequestedAt,
          terminalAt: turn.terminalAt,
          createdAt: turn.createdAt,
          updatedAt: turn.updatedAt,
        ),
      );
    }
    for (var start = 0; start < pending.length; start += 200) {
      final inserted = await ConversationTurn.db.insert(
        session,
        pending.skip(start).take(200).toList(),
        transaction: context.transaction,
      );
      for (final copy in inserted) {
        copies.turnIds[sourceByRequest[copy.requestId]!] = copy.id!;
      }
    }
  }

  Future<void> _ensureForkCapacity(
    Session session, {
    required int workspaceId,
    required Transaction transaction,
  }) async {
    final pendingForks = await Conversation.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.forkSourceConversationId.notEquals(null) &
          table.forkMaterializedAt.equals(null) &
          table.deletedAt.equals(null),
      limit: ConversationLimits.maxPendingForksPerWorkspace,
      transaction: transaction,
    );
    if (pendingForks.length >= ConversationLimits.maxPendingForksPerWorkspace) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  Future<void> _updateForkMessageReferences(
    Session session,
    _ForkMaterializationContext context,
    _ForkCopies copies,
  ) async {
    final updates = <ConversationMessage>[];
    for (final message in copies.sourceMessages) {
      final turnId = copies.turnIds[message.turnId];
      final checkpointId = copies.messageIds[message.compactedThroughMessageId];
      if (turnId == null && checkpointId == null) continue;
      updates.add(
        copies.targetBySourceId[message.id]!.copyWith(
          turnId: turnId,
          compactedThroughMessageId: checkpointId,
        ),
      );
    }
    for (var start = 0; start < updates.length; start += 200) {
      await ConversationMessage.db.update(
        session,
        updates.skip(start).take(200).toList(),
        columns: (row) => [row.turnId, row.compactedThroughMessageId],
        noReturn: true,
        transaction: context.transaction,
      );
    }
  }

  Future<void> _copyForkToolCalls(
    Session session,
    _ForkMaterializationContext context,
    _ForkCopies copies,
  ) async {
    final calls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(context.source.workspaceId) &
          table.turnId.inSet(copies.turnIds.keys.toSet()),
      transaction: context.transaction,
    );
    for (final call in calls) {
      if (!copies.messageIds.containsKey(call.messageId)) continue;
      final newTurnId = copies.turnIds[call.turnId];
      final newMessageId = copies.messageIds[call.messageId];
      if (newTurnId == null || newMessageId == null) continue;
      if (copies.detachedToolCallIdsByMessageId[call.messageId]?.contains(
            call.stableId,
          ) ==
          true) {
        continue;
      }
      await ConversationToolCall.db.insertRow(
        session,
        ConversationToolCall(
          workspaceId: context.fork.workspaceId,
          conversationId: context.fork.id!,
          turnId: newTurnId,
          messageId: newMessageId,
          stableId: const Uuid().v7(),
          name: call.name,
          argumentsJson: call.argumentsJson,
          argumentsDigest: call.argumentsDigest,
          userFacingDescription: call.userFacingDescription,
          status: call.status,
          decision: call.decision,
          decisionByUserId: call.decisionByUserId,
          decisionAt: call.decisionAt,
          resultJson: call.resultJson,
          revision: call.revision,
          createdAt: call.createdAt,
          updatedAt: call.updatedAt,
        ),
        transaction: context.transaction,
      );
    }
  }

  Future<void> _purgeConversation(
    Session session, {
    required Conversation conversation,
    required Transaction transaction,
  }) async {
    await _purgeConversationObjects(
      session,
      conversation: conversation,
      transaction: transaction,
    );
    await _purgeConversationRows(
      session,
      conversation: conversation,
      transaction: transaction,
    );
    await _purgeConversationResources(
      session,
      conversation: conversation,
      transaction: transaction,
    );
    await Conversation.db.deleteRow(
      session,
      conversation,
      transaction: transaction,
    );
  }

  Future<List<ConversationMessage>> _purgeConversationObjects(
    Session session, {
    required Conversation conversation,
    required Transaction transaction,
  }) async {
    final workspaceId = conversation.workspaceId;
    final messages = await ConversationMessage.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    final messageIds = messages.map((message) => message.id!).toSet();
    final references = await ObjectReference.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.messageId.inSet(messageIds),
      transaction: transaction,
    );
    final objectIds = references.map((reference) => reference.objectId).toSet();
    for (final reference in references) {
      await ObjectReference.db.deleteRow(
        session,
        reference,
        transaction: transaction,
      );
    }
    for (final objectId in objectIds) {
      final object = await WorkspaceObject.db.findById(
        session,
        objectId,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (object == null ||
          object.status != 'active' ||
          object.deletedAt != null) {
        continue;
      }
      final liveReference = await ObjectReference.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.objectId.equals(objectId) &
            table.deletedAt.equals(null),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (liveReference != null ||
          await ObjectRetainedAssets(
            session,
            workspaceId,
            transaction,
          ).retained(objectId)) {
        continue;
      }
      final existingDeletion = await ObjectDeletion.db.findFirstRow(
        session,
        where: (table) => table.objectId.equals(objectId),
        transaction: transaction,
      );
      if (existingDeletion != null) continue;
      final now = DateTime.now().toUtc();
      await WorkspaceObject.db.updateRow(
        session,
        object.copyWith(
          status: 'deleted',
          revision: object.revision + 1,
          updatedAt: now,
          deletedAt: now,
        ),
        transaction: transaction,
      );
      await ObjectDeletion.db.insertRow(
        session,
        ObjectDeletion(
          workspaceId: workspaceId,
          objectId: objectId,
          objectKey: object.objectKey,
          requestId: 'conversation-purge:${conversation.stableId}:$objectId',
          expectedRevision: object.revision,
          requestedAt: now,
          attempts: 0,
          availableAt: now,
        ),
        transaction: transaction,
      );
    }
    return messages;
  }

  Future<void> _purgeConversationRows(
    Session session, {
    required Conversation conversation,
    required Transaction transaction,
  }) async {
    final workspaceId = conversation.workspaceId;
    await ConversationToolCall.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationJob.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationExecution.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationUsage.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationTurn.db.updateWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      columnValues: (table) => [
        table.userMessageId(null),
        table.assistantMessageId(null),
      ],
      transaction: transaction,
    );
    await ConversationMessage.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationTurn.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
    await ConversationEvent.db.deleteWhere(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.conversationId.equals(conversation.id!),
      transaction: transaction,
    );
  }

  Future<void> _purgeConversationResources(
    Session session, {
    required Conversation conversation,
    required Transaction transaction,
  }) async {
    final resources = await WorkspaceResource.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.resourceKind.inSet({
            WorkspaceResourceKind.conversationToolSelection,
            WorkspaceResourceKind.conversationSkillSelection,
          }) &
          table.deletedAt.equals(null),
      transaction: transaction,
    );
    for (final resource in resources) {
      try {
        final data = jsonDecode(resource.data);
        if (data is Map && data['conversationId'] == conversation.stableId) {
          await WorkspaceResource.db.deleteRow(
            session,
            resource,
            transaction: transaction,
          );
        }
      } on Object {
        continue;
      }
    }
  }

  Future<List<Conversation>> _lockHiddenDescendants(
    Session session, {
    required Conversation root,
    required Transaction transaction,
  }) async {
    final descendants = <Conversation>[];
    final pending = <String>[root.stableId];
    while (pending.isNotEmpty) {
      final parentId = pending.removeAt(0);
      final children = await Conversation.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(root.workspaceId) &
            table.parentConversationStableId.equals(parentId) &
            table.deletedAt.equals(null),
        orderBy: (table) => table.id,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      for (final child in children) {
        descendants.add(child);
        pending.add(child.stableId);
      }
    }

    return descendants;
  }

  Future<Map<String, String?>> _captureForkBoundariesForDelete(
    Session session, {
    required Conversation source,
    required Transaction transaction,
  }) async {
    final boundaries = <String, String?>{};
    final pendingSources = <Conversation>[source];
    while (pendingSources.isNotEmpty) {
      final current = pendingSources.removeAt(0);
      final effectiveMessages = await _effectiveMessages(
        session,
        source: current,
        transaction: transaction,
      );
      final durableMessages = await _durableMessages(
        session,
        messages: effectiveMessages,
        workspaceId: current.workspaceId,
        transaction: transaction,
      );
      final forks = await Conversation.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(current.workspaceId) &
            table.forkSourceConversationId.equals(current.stableId) &
            table.forkMaterializedAt.equals(null) &
            table.deletedAt.equals(null),
        orderBy: (table) => table.id,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      for (final fork in forks) {
        final requestedBoundary = fork.forkThroughMessageId;
        boundaries[fork.stableId] =
            requestedBoundary != null &&
                durableMessages.any(
                  (message) => message.stableId == requestedBoundary,
                )
            ? requestedBoundary
            : await _automaticForkBoundary(
                session,
                source: current,
                messages: effectiveMessages,
                durableMessages: durableMessages,
                transaction: transaction,
              );
        pendingSources.add(fork);
      }
    }

    return boundaries;
  }

  Future<void> _cancelForDeletion(
    Session session, {
    required Conversation conversation,
    required DateTime now,
    required Transaction transaction,
  }) async {
    await _cancelDeletionTurns(
      session,
      conversation: conversation,
      now: now,
      transaction: transaction,
    );
    await _cancelDeletionJobs(
      session,
      conversation: conversation,
      now: now,
      transaction: transaction,
    );
    await _cancelDeletionExecutions(
      session,
      conversation: conversation,
      now: now,
      transaction: transaction,
    );
    await _cancelDeletionToolCalls(
      session,
      conversation: conversation,
      now: now,
      transaction: transaction,
    );
    if (conversation.activeExecutionId != null ||
        conversation.executionState != 'idle') {
      await Conversation.db.updateRow(
        session,
        conversation.copyWith(
          activeExecutionId: null,
          executionState: 'idle',
          projectionRevision: conversation.projectionRevision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelDeletionTurns(
    Session session, {
    required Conversation conversation,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final turns = await ConversationTurn.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final turn in turns) {
      if (!ConversationStatuses.isTerminal(turn.status)) {
        await ConversationTurn.db.updateRow(
          session,
          turn.copyWith(
            status: ConversationStatuses.cancelled,
            cancellationRequestedAt: turn.cancellationRequestedAt ?? now,
            terminalAt: now,
            revision: turn.revision + 1,
            updatedAt: now,
          ),
          transaction: transaction,
        );
      }
    }
    final ids = turns
        .map((turn) => turn.assistantMessageId)
        .whereType<int>()
        .toList();
    for (var start = 0; start < ids.length; start += 200) {
      final batch = ids.skip(start).take(200).toSet();
      final assistants = await ConversationMessage.db.find(
        session,
        where: (row) => row.id.inSet(batch),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      for (final assistant in assistants) {
        if (ConversationStatuses.isMessageTerminal(assistant.status)) continue;
        await ConversationMessage.db.updateRow(
          session,
          assistant.copyWith(
            status: ConversationStatuses.cancelled,
            metadataJson: _cancelledMessageMetadata,
            revision: assistant.revision + 1,
            updatedAt: now,
          ),
          transaction: transaction,
        );
      }
    }
  }

  Future<void> _cancelDeletionJobs(
    Session session, {
    required Conversation conversation,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final jobs = await ConversationJob.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final job in jobs) {
      if (job.status == ConversationJobStatuses.completed ||
          job.status == ConversationJobStatuses.cancelled ||
          job.status == ConversationJobStatuses.failed) {
        continue;
      }
      await ConversationJob.db.updateRow(
        session,
        job.copyWith(
          status: ConversationJobStatuses.cancelled,
          leaseOwner: null,
          leaseToken: null,
          leaseExpiresAt: null,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelDeletionExecutions(
    Session session, {
    required Conversation conversation,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final executions = await ConversationExecution.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final execution in executions) {
      if (ConversationStatuses.isTerminal(execution.status)) continue;
      await ConversationExecution.db.updateRow(
        session,
        execution.copyWith(
          status: ConversationStatuses.cancelled,
          terminalAt: now,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _cancelDeletionToolCalls(
    Session session, {
    required Conversation conversation,
    required DateTime now,
    required Transaction transaction,
  }) async {
    final toolCalls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    for (final toolCall in toolCalls) {
      if (!_transientToolCallStatuses.contains(toolCall.status)) continue;
      await ConversationToolCall.db.updateRow(
        session,
        toolCall.copyWith(
          status: 'cancelled',
          revision: toolCall.revision + 1,
          updatedAt: now,
        ),
        transaction: transaction,
      );
    }
  }

  Future<void> _validateReferences(
    Session session, {
    required int workspaceId,
    required String? modelId,
    required String? agentId,
    required String? parentConversationId,
    required Transaction transaction,
  }) async {
    if (modelId != null &&
        await _repository.resolveModelSelection(
              session,
              workspaceId: workspaceId,
              modelId: modelId,
              transaction: transaction,
            ) ==
            null) {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (agentId != null &&
        !await _repository.resourceExists(
          session,
          workspaceId: workspaceId,
          kind: WorkspaceResourceKind.agent,
          resourceId: agentId,
          transaction: transaction,
        )) {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (parentConversationId != null &&
        await _repository.findConversationByStableId(
              session,
              workspaceId: workspaceId,
              conversationId: parentConversationId,
              transaction: transaction,
            ) ==
            null) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  Future<void> _ensurePinnedCapacity(
    Session session, {
    required int workspaceId,
    required Transaction transaction,
  }) async {
    final count = await _repository.countPinnedConversations(
      session,
      workspaceId: workspaceId,
      transaction: transaction,
    );
    if (count >= ConversationLimits.maxPinnedPerWorkspace) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  Future<void> _validateStartTurnReferences(
    Session session, {
    required int workspaceId,
    required String? modelSelectionId,
    required String? agentId,
    required Transaction transaction,
  }) async {
    if (modelSelectionId != null) {
      final selection = await _repository.resolveModelSelection(
        session,
        workspaceId: workspaceId,
        modelId: modelSelectionId,
        transaction: transaction,
      );
      if (selection == null) _fail(ConversationErrorCode.validationFailed);
      await _validateReferences(
        session,
        workspaceId: workspaceId,
        modelId: null,
        agentId: agentId,
        parentConversationId: null,
        transaction: transaction,
      );
      return;
    }
    await _validateReferences(
      session,
      workspaceId: workspaceId,
      modelId: null,
      agentId: agentId,
      parentConversationId: null,
      transaction: transaction,
    );
  }

  Future<T> _mutate<T>(
    Session session, {
    required String userId,
    required int workspaceId,
    required String endpoint,
    required String requestId,
    required Map<String, dynamic> requestBody,
    required T Function(Map<String, dynamic>) decode,
    required Future<_Mutation<T>> Function(
      Transaction transaction,
      DateTime now,
    )
    run,
  }) async {
    var affectedConversationIds = const <String>[];
    var publishWorkspaceWakeup = true;
    final result = await session.db.transaction((transaction) async {
      _requireId(requestId);
      final authUser = await const AuthUserLock().lock(
        session,
        userId: userId,
        transaction: transaction,
      );
      if (authUser == null) {
        _fail(ConversationErrorCode.permissionDenied);
      }
      final hash = base64UrlEncode(
        (await Sha256().hash(utf8.encode(jsonEncode(requestBody)))).bytes,
      );
      await _requireMember(
        session,
        workspaceId: workspaceId,
        userId: userId,
        transaction: transaction,
      );
      final workspace = await CloudWorkspace.db.findFirstRow(
        session,
        where: (table) =>
            table.id.equals(workspaceId) &
            table.deletedAt.equals(null) &
            table.erasureRequestedAt.equals(null),
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      if (workspace == null) _fail(ConversationErrorCode.permissionDenied);
      final receipt = await WorkspaceMutationReceipt.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.actorUserId.equals(userId) &
            table.scopeKey.equals('workspace:$workspaceId') &
            table.endpoint.equals(endpoint) &
            table.requestId.equals(requestId),
        transaction: transaction,
      );
      if (receipt != null) {
        if (receipt.requestHash != hash) {
          _fail(ConversationErrorCode.idempotencyConflict);
        }
        return decode(_decodeMutationResponse(receipt.responseJson));
      }
      final lockedReceipt = await WorkspaceMutationReceipt.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.actorUserId.equals(userId) &
            table.scopeKey.equals('workspace:$workspaceId') &
            table.endpoint.equals(endpoint) &
            table.requestId.equals(requestId),
        transaction: transaction,
      );
      if (lockedReceipt != null) {
        if (lockedReceipt.requestHash != hash) {
          _fail(ConversationErrorCode.idempotencyConflict);
        }
        return decode(_decodeMutationResponse(lockedReceipt.responseJson));
      }
      final now = DateTime.now().toUtc();
      final mutation = await run(transaction, now);
      publishWorkspaceWakeup = mutation.recordWorkspaceMutation;
      if (mutation.recordWorkspaceMutation) {
        final sequence = workspace.sequence + 1;
        await CloudWorkspace.db.updateRow(
          session,
          workspace.copyWith(sequence: sequence, updatedAt: now),
          transaction: transaction,
        );
        await WorkspaceEvent.db.insertRow(
          session,
          WorkspaceEvent(
            eventId: const Uuid().v7(),
            workspaceId: workspaceId,
            sequence: sequence,
            actorUserId: userId,
            kind: mutation.operation,
            resourceKind: WorkspaceResourceKind.conversation.name,
            resourceId: mutation.resourceId,
            createdAt: now,
          ),
          transaction: transaction,
        );
        await WorkspaceAuditRecord.db.insertRow(
          session,
          WorkspaceAuditRecord(
            workspaceId: workspaceId,
            sequence: sequence,
            actorUserId: userId,
            operation: mutation.operation,
            targetKind: WorkspaceResourceKind.conversation.name,
            targetId: mutation.resourceId,
            createdAt: now,
          ),
          transaction: transaction,
        );
      }
      await WorkspaceMutationReceipt.db.insertRow(
        session,
        WorkspaceMutationReceipt(
          workspaceId: workspaceId,
          actorUserId: userId,
          scopeKey: 'workspace:$workspaceId',
          endpoint: endpoint,
          requestId: requestId,
          requestHash: hash,
          responseJson: jsonEncode(mutation.value),
          createdAt: now,
        ),
        transaction: transaction,
      );
      affectedConversationIds = mutation.affectedConversationIds;
      return mutation.value as T;
    });
    if (publishWorkspaceWakeup) {
      await SyncWakeups.publishWorkspace(session, workspaceId);
    }
    for (final conversationId in affectedConversationIds) {
      await SyncWakeups.publishConversation(
        session,
        workspaceId: workspaceId,
        conversationId: conversationId,
      );
    }
    return result;
  }

  Map<String, dynamic> _decodeMutationResponse(String responseJson) {
    final decoded = jsonDecode(responseJson);
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  ConversationLabelSummary _labelSummary(ConversationLabel label) =>
      ConversationLabelSummary(
        id: label.stableId,
        workspaceId: label.workspaceId,
        name: label.name,
        createdAt: label.createdAt,
        updatedAt: label.updatedAt,
      );

  ConversationSummary _summary(
    Conversation conversation, {
    List<ConversationLabelSummary> labels = const [],
  }) => ConversationSummary(
    id: conversation.stableId,
    title: conversation.title ?? '',
    isPinned: conversation.isPinned,
    toolAccessMode: conversation.toolAccessMode,
    modelId: conversation.modelId,
    agentId: conversation.agentId,
    reasoningConfigJson: conversation.reasoningConfigJson,
    taskBrief: conversation.taskBrief,
    parentConversationId: conversation.parentConversationStableId,
    forkSourceConversationId: conversation.forkSourceConversationId,
    forkSourceTitle: conversation.forkSourceTitle,
    forkThroughMessageId: conversation.forkThroughMessageId,
    forkMaterializedAt: conversation.forkMaterializedAt,
    revision: conversation.revision,
    activeCompactionCheckpointId: conversation.activeCompactionCheckpointId,
    createdAt: conversation.createdAt,
    updatedAt: conversation.updatedAt,
    labels: labels,
  );

  ConversationMessageView _messageView(
    ConversationMessage message,
    String conversationId,
    String? turnId, {
    required Set<String> a2uiSupportedComponents,
    bool isForkReference = false,
  }) => ConversationMessageView(
    id: message.stableId,
    conversationId: conversationId,
    turnId: turnId,
    role: message.role,
    kind: message.kind,
    status: message.status,
    content: message.content,
    isForkReference: isForkReference,
    metadataJson: cloudA2uiMetadataForClient(
      message.metadataJson,
      a2uiSupportedComponents,
    ),
    toolCalls: const [],
    revision: message.revision,
    createdAt: message.createdAt,
    updatedAt: message.updatedAt,
  );

  ConversationTurnView _turnView(
    ConversationTurn turn,
    String conversationId,
    List<ConversationMessage> messages,
  ) => ConversationTurnView(
    id: turn.requestId,
    conversationId: conversationId,
    userMessageId: messages
        .where((message) => message.id == turn.userMessageId)
        .firstOrNull
        ?.stableId,
    assistantMessageId: messages
        .where((message) => message.id == turn.assistantMessageId)
        .firstOrNull
        ?.stableId,
    status: turn.status,
    revision: turn.revision,
    acceptedSequence: turn.acceptedSequence,
    cancellationRequestedAt: turn.cancellationRequestedAt,
    terminalAt: turn.terminalAt,
    createdAt: turn.createdAt,
    updatedAt: turn.updatedAt,
  );

  Future<Map<String, String>> _visibleTableTargets(
    Session session,
    Iterable<ConversationToolCall> calls,
    String userId,
    Transaction transaction,
  ) async {
    final targets = <String, String>{};
    final members = <int, WorkspaceMember>{};
    final visibility = <(int, String, String), bool>{};
    Future<bool> canReadTable(WorkspaceMember member, String id) async {
      final key = (member.workspaceId, 'table', id);
      if (!visibility.containsKey(key)) {
        final table = await WorkspaceResource.db.findFirstRow(
          session,
          where: (row) =>
              row.workspaceId.equals(member.workspaceId) &
              row.resourceKind.equals(WorkspaceResourceKind.table) &
              row.resourceId.equals(id),
          transaction: transaction,
        );
        visibility[key] =
            table != null &&
            await WorkspaceTableAccess(transaction: transaction)
                .canReadTable(session, member, table);
      }
      return visibility[key]!;
    }

    for (final call in calls) {
      if (!isWorkspaceToolName(call.name) ||
          call.status != 'success' ||
          call.resultJson == null) {
        continue;
      }
      final arguments = _tryJsonMap(call.argumentsJson);
      final action = workspaceActionForTool(call.name, arguments);
      if (!const {
        'createTable',
        'renameTable',
        'saveColumn',
        'createRecord',
        'updateRecord',
        'createView',
        'saveView',
      }.contains(action)) {
        continue;
      }
      final result = _tryJsonMap(call.resultJson!);
      if (action == 'createView' || action == 'saveView') {
        final id = result['kind'] == 'view' ? result['id'] : null;
        if (id is! String || id.isEmpty) continue;
        final member = members[call.workspaceId] ??= await _requireMember(
          session,
          workspaceId: call.workspaceId,
          userId: userId,
          transaction: transaction,
        );
        final key = (call.workspaceId, 'view', id);
        if (!visibility.containsKey(key)) {
          try {
            final view = await WorkspaceViewStore(
              session,
              member,
              transaction,
            ).read(id);
            final tableId = _tryJsonMap(view.data)['tableId'];
            visibility[key] =
                tableId is String &&
                tableId.isNotEmpty &&
                await canReadTable(member, tableId);
          } on CloudWorkspaceException {
            visibility[key] = false;
          }
        }
        if (visibility[key]!) {
          targets[call.stableId] = jsonEncode({
            'kind': 'view',
            'id': id,
          });
        }
        continue;
      }
      final id = result['kind'] == 'table'
          ? result['id']
          : result['kind'] == 'record'
          ? result['tableId']
          : null;
      if (id is! String || id.isEmpty) continue;
      final member = members[call.workspaceId] ??= await _requireMember(
        session,
        workspaceId: call.workspaceId,
        userId: userId,
        transaction: transaction,
      );
      if (await canReadTable(member, id)) {
        targets[call.stableId] = jsonEncode({
          'kind': 'table',
          'id': id,
        });
      }
    }
    return targets;
  }

  ConversationToolCallView _toolCallView(
    ConversationToolCall call,
    ConversationTurn turn,
    List<ConversationMessage> messages,
    String? target,
  ) {
    final redact = isWorkspaceToolName(call.name) && call.status != 'pending';
    final stored = call.resultJson;
    final result = stored == null
        ? null
        : redact
        ? target ?? '{}'
        : safeWorkspaceResult(call, stored);
    final projection = result == null ? null : projectToolOutput(result);
    final truncated = projection?.truncated ?? false;

    return ConversationToolCallView(
      id: call.stableId,
      turnId: turn.requestId,
      messageId:
          messages
              .where((message) => message.id == call.messageId)
              .firstOrNull
              ?.stableId ??
          '',
      name: call.name,
      argumentsJson: redact ? '{}' : call.argumentsJson,
      argumentsDigest: call.argumentsDigest,
      userFacingDescription: call.userFacingDescription,
      backgroundEligible: call.backgroundEligible,
      backgroundWorkStableId: call.backgroundWorkStableId,
      status: call.status,
      decision: call.decision,
      resultJson: result,
      resultContextJson: projection == null || projection.text == result
          ? null
          : projection.text,
      resultOutputTruncated: truncated,
      resultOriginalBytes: truncated ? projection!.originalBytes : null,
      revision: call.revision,
      createdAt: call.createdAt,
      updatedAt: call.updatedAt,
    );
  }

  void _validateMetadata(
    String? title,
    String? modelId,
    String? agentId, {
    bool allowNullTitle = false,
  }) {
    if ((!allowNullTitle || title != null) &&
        (title == null || title.trim().isEmpty || title.length > 500)) {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (modelId != null) _requireId(modelId);
    if (agentId != null) _requireId(agentId);
  }

  void _validateTaskBrief(String? taskBrief) {
    if (taskBrief != null && taskBrief.trim().isEmpty) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  Future<String?> _validatedReasoningConfig(
    Session session, {
    required int workspaceId,
    required String? modelId,
    required String? value,
    required Transaction transaction,
  }) async {
    if (value == null) return null;
    if (value.length > ReasoningConfiguration.maxEncodedLength) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final configuration = ReasoningConfiguration.decode(value);
    if (configuration == null || modelId == null) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final selection = await _repository.resolveModelSelection(
      session,
      workspaceId: workspaceId,
      modelId: modelId,
      transaction: transaction,
    );
    if (selection == null ||
        !configuration.isValidFor(
          ReasoningOption.decodeJsonList(
            selection.model.reasoningOptionsJson,
            supportsReasoning: selection.model.supportsReasoning,
          ),
        )) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final normalized = configuration.encode();
    if (normalized.length > ReasoningConfiguration.maxEncodedLength) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return normalized;
  }

  Future<void> _validateA2uiActionAssociation(
    Session session, {
    required Transaction transaction,
    required Conversation conversation,
    required String metadataJson,
  }) async {
    if (conversation.parentConversationStableId != null) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final decoded = _tryDecodeJson(metadataJson);
    if (!A2uiChatContract.isValidAction(
      decoded,
      conversationId: conversation.stableId,
    )) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final action = Map<String, Object?>.from(decoded as Map);
    final turnId = action['turnId']! as String;
    final assistantMessageId =
        action['assistantMessageId'] as String? ?? turnId;
    final surfaceId = action['surfaceId']! as String;
    final assistant = await ConversationMessage.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id) &
          table.stableId.equals(assistantMessageId) &
          table.role.equals('assistant'),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (assistant == null ||
        assistant.status != ConversationStatuses.awaitingUserAction ||
        assistant.stableId != assistantMessageId ||
        assistant.stableId != turnId) {
      _fail(ConversationErrorCode.validationFailed);
    }
    final existingUserMessages = await ConversationMessage.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(conversation.workspaceId) &
          table.conversationId.equals(conversation.id) &
          table.role.equals('user'),
      transaction: transaction,
    );
    if (existingUserMessages.any(
      (message) => _sameA2uiAction(
        message.metadataJson == null
            ? null
            : _tryDecodeJson(message.metadataJson!),
        action,
      ),
    )) {
      _fail(ConversationErrorCode.validationFailed);
    }
    if (!surfaceId.startsWith('$turnId:') ||
        !_assistantOwnsA2uiComponent(assistant, action)) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  bool _assistantOwnsA2uiComponent(
    ConversationMessage assistant,
    Map<String, Object?> action,
  ) {
    final metadata = assistant.metadataJson;
    if (metadata == null) return false;
    final decoded = jsonDecode(metadata);
    if (decoded is! Map || decoded['a2uiMessages'] is! List) return false;
    final surfaceId = action['surfaceId']! as String;
    final prefix = '${assistant.stableId}:';
    if (!surfaceId.startsWith(prefix)) return false;
    final derivedWireSurfaceId = surfaceId.substring(prefix.length);
    if (derivedWireSurfaceId.isEmpty) return false;
    final suppliedWireSurfaceId = action['wireSurfaceId'] as String?;
    if (suppliedWireSurfaceId != null &&
        suppliedWireSurfaceId != derivedWireSurfaceId) {
      return false;
    }
    final wireSurfaceId = suppliedWireSurfaceId ?? derivedWireSurfaceId;
    final componentId = action['componentId']! as String;
    var ownsRequiredFormSurface = false;
    final formComponents = <String, Map<String, Object?>>{};
    final issueMap = decoded['a2uiIssuesBySurface'];
    if (issueMap is Map && issueMap[wireSurfaceId] is List) return false;
    for (final payload
        in (decoded['a2uiMessages'] as List).whereType<String>()) {
      final value = _tryDecodeJson(payload);
      if (value is! Map) continue;
      final message = value['message'];
      if (message is! Map) continue;
      final interactionMode = value['interactionMode'];
      for (final key in const [
        'createSurface',
        'updateComponents',
        'updateDataModel',
        'deleteSurface',
      ]) {
        final body = message[key];
        if (body is! Map || body['surfaceId'] != wireSurfaceId) continue;
        if (key == 'deleteSurface') return false;
        if (key == 'createSurface' &&
            body['catalogId'] == a2uiChatFormCatalogId &&
            interactionMode == 'requiresUserAction') {
          ownsRequiredFormSurface = true;
        }
        if (key == 'updateComponents') {
          final components = body['components'];
          if (components is! List) return false;
          for (final component in components) {
            if (component is! Map || component['id'] is! String) return false;
            formComponents[component['id']! as String] =
                Map<String, Object?>.from(component);
          }
        }
      }
    }
    if (!ownsRequiredFormSurface ||
        componentId != a2uiChatFormSubmitComponentId ||
        action['actionName'] != a2uiChatFormSubmitActionName ||
        action['answers'] is! Map) {
      return false;
    }
    final answers = Map<String, Object?>.from(action['answers']! as Map);
    final touchedPaths =
        (action['touchedPaths'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    if (touchedPaths.any((path) => !path.startsWith('/'))) return false;
    final validation = A2uiChatContract.validateFormValues(
      components: formComponents.values,
      values: answers,
      touchedPaths: touchedPaths,
    );
    final unanswered =
        (action['unansweredPaths'] as List?)?.whereType<String>().toSet() ??
        const <String>{};
    return validation.isValid &&
        unanswered.length == validation.unansweredPaths.length &&
        unanswered.containsAll(validation.unansweredPaths);
  }

  bool _sameA2uiAction(Object? value, Map<String, Object?> action) {
    if (value is! Map) return false;
    const keys = [
      'protocolVersion',
      'conversationId',
      'turnId',
      'surfaceId',
      'componentId',
      'actionName',
    ];
    if (!keys.every((key) => value[key] == action[key])) return false;
    return (value['assistantMessageId'] ?? value['turnId']) ==
        (action['assistantMessageId'] ?? action['turnId']);
  }

  Object? _tryDecodeJson(String source) {
    try {
      return jsonDecode(source);
    } on Object catch (_) {
      return null;
    }
  }

  void _requireId(String value) {
    if (value.trim().isEmpty || value.length > 200) {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  int _parseObjectId(String value) {
    final id = int.tryParse(value);
    if (id == null || id < 1) _fail(ConversationErrorCode.validationFailed);
    return id;
  }

  void _requireJsonObject(String value) {
    try {
      if (jsonDecode(value) is! Map<String, dynamic>) {
        _fail(ConversationErrorCode.validationFailed);
      }
    } on FormatException {
      _fail(ConversationErrorCode.validationFailed);
    }
  }

  String _normalizedConversationLabelName(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty ||
        normalized.length > _maxConversationLabelNameLength) {
      _fail(ConversationErrorCode.validationFailed);
    }
    return normalized;
  }

  Never _fail(ConversationErrorCode code) =>
      throw ConversationException(code: code);
}

class const _ContinueConversationReplay();

class const _ConversationCursor(
  final DateTime updatedAt,
  final String stableId,
  final bool? isPinned,
);

class const _Mutation<T>(
  final T? value,
  final String operation,
  final String resourceId, {
  final List<String> affectedConversationIds = const [],
  final bool recordWorkspaceMutation = true,
});

String _batchCallSortKey(SubmitToolDecisionBatchCall call) =>
    '${call.conversationId}:${call.turnId}:${call.toolCallId}';

String _batchCallIdentity(SubmitToolDecisionBatchCall call) =>
    _batchCallSortKey(call);
