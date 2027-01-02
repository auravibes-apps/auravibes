import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:genkit/plugin.dart';
import 'package:serverpod/serverpod.dart';

import '../../../generated/protocol.dart';
import '../../accounts/auth_user_lock.dart';
import '../../model_connections/domain/virtual_workspace_model_selection.dart';
import '../../model_connections/usecases/model_connection_usecases.dart';
import '../../workspace_state/workspace_secret_cipher.dart';
import '../../workspace_state/workspace_secret_resolver.dart';
import '../domain/conversation_values.dart';
import '../repositories/conversation_repository.dart' as conversation_repo;
import 'a2ui_protocol.dart';
import 'cloud_provider_route.dart';
import 'conversation_host_effects.dart';
import 'server_agent_guidance.dart';
import 'server_tool_executor.dart';
import 'server_tool_runtime.dart';
import 'workspace_prompt_projection.dart';

class const ConversationEngineResult({
  required final String content,
  required final String finishReason,
  required final int inputTokens,
  required final int outputTokens,
  required final int totalTokens,
  final bool awaitingApproval = false,
  final bool awaitingSubAgents = false,
  final List<String> awaitingSubAgentToolCallIds = const [],
  final bool requiresUserAction = false,
  final List<String> a2uiMessages = const [],
  final List<String> a2uiDiagnosticPayloads = const [],
  final Map<String, List<String>> a2uiIssuesBySurface = const {},
  final List<String> a2uiMessageIssues = const [],
});

class const ConversationCompactionResult({
  required final String summary,
  required final AgentCompactionRangeSelected range,
  required final String providerId,
  required final String modelId,
});

String appendDurableSkillActivations(
  String summary,
  Iterable<String> activations,
) {
  final unique = <String>{
    for (final activation in activations)
      if (activation.isNotEmpty) activation,
  };
  if (unique.isEmpty) return summary;

  return '$summary\n\n<durable_skill_activations>\n'
      '${unique.join('\n\n')}\n'
      '</durable_skill_activations>';
}

String _toolResultForContext(ConversationToolCall call) {
  if (isWorkspaceToolName(call.name)) return workspaceContextUnavailable;
  final result = call.resultJson ?? call.status;

  return toolOutputContextText(result);
}

bool _isDetachedBackgroundToolCall(
  ConversationToolCall call,
  Map<int, Set<String>> detachedToolCallIdsByMessageId,
) =>
    detachedToolCallIdsByMessageId[call.messageId]?.contains(call.stableId) ??
    false;

typedef ConversationProviderTransport =
    Future<ProviderTransportResponse> Function(Map<String, dynamic> body);

typedef ConversationHostLookup = Future<List<InternetAddress>> Function(
  String host,
);

typedef _CloudSkillCatalogCandidate = ({
  String id,
  String slug,
  String title,
  String description,
  AgentContextProvenance provenance,
});

String providerCredential(String providerId, String secret) {
  if (providerId != 'openai-codex') return secret;
  final value = jsonDecode(secret);
  if (value is! Map || value['access_token'] is! String) {
    throw const ConversationEngineConfigurationException('provider_secret');
  }

  return value['access_token']! as String;
}

List<Map<String, dynamic>> buildCloudSkillContextMessages({
  String? agentContent,
  AgentContextProvenance agentContentProvenance =
      AgentContextProvenance.unknown,
  required Iterable<SkillCatalogEntry> skillCatalog,
  String? catalogRevision,
  required Iterable<AgentSkill> agentSkills,
}) => const BuildSkillContextMessages()
    .compose(
      agentContent: agentContent,
      agentContentProvenance: agentContentProvenance,
      conversationSkills: const [],
      skillCatalog: skillCatalog,
      catalogRevision: catalogRevision,
      agentSkills: agentSkills,
    )
    .map((message) => {'role': message.role.name, 'content': message.content})
    .toList(growable: false);

Future<List<WorkspaceResource>> _skillContextResources(
  Session session,
  int workspaceId,
) => WorkspaceResource.db.find(
  session,
  where: (table) =>
      table.workspaceId.equals(workspaceId) &
      table.deletedAt.equals(null) &
      table.resourceKind.inSet({.skill, .skillSetting, .serviceConnection}),
);

Future<List<SkillCatalogEntry>> buildCloudSkillCatalog(
  Session session, {
  required int workspaceId,
  required Iterable<String> activeSkillIds,
  required bool isChildConversation,
  Set<String>? a2uiSupportedComponents,
  String? languageCode,
}) async {
  final resources = await _skillContextResources(session, workspaceId);
  final userSkills = resources
      .where(
        (resource) =>
            resource.resourceKind == WorkspaceResourceKind.skill &&
            _jsonObject(resource.data)['source'] != 'app',
      )
      .map(
        (resource) => {
          'id': resource.resourceId,
          ..._jsonObject(resource.data),
        },
      )
      .toList(growable: false);
  final appSkillSettings = resources
      .where(
        (resource) =>
            resource.resourceKind == WorkspaceResourceKind.skillSetting,
      )
      .map((resource) => _jsonObject(resource.data))
      .toList(growable: false);
  final modelConnections = await WorkspaceModelConnection.db.find(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) & table.deletedAt.equals(null),
  );
  final serviceConnections = [
    ...resources
        .where(
          (resource) =>
              resource.resourceKind == WorkspaceResourceKind.serviceConnection,
        )
        .map(
          (resource) => {
            'id': resource.resourceId,
            ..._jsonObject(resource.data),
          },
        ),
    for (final connection in modelConnections)
      {
        'id': connection.connectionId,
        'name': connection.name,
        'kind': 'modelProvider',
        'providerId': connection.providerId,
        'hasSecret': connection.hasSecret,
      },
  ];
  final candidates = _cloudSkillCatalogCandidates(
    userSkills: userSkills,
    serviceConnections: serviceConnections,
    appSkillSettings: appSkillSettings,
    isChildConversation: isChildConversation,
    a2uiSupportedComponents: a2uiSupportedComponents,
  );
  final entries = <SkillCatalogEntry>[];
  for (final candidate in candidates) {
    final manifest = await buildCloudSkillManifest(
      slug: candidate.slug,
      userSkills: userSkills,
      languageCode: languageCode,
    );
    if (manifest == null) continue;
    entries.add(
      SkillCatalogEntry(
        slug: candidate.slug,
        title: candidate.title,
        description: candidate.description,
        revision: manifest.revision,
        active:
            activeSkillIds.contains(candidate.id) ||
            activeSkillIds.contains(candidate.slug),
        provenance: candidate.provenance,
      ),
    );
  }

  return entries..sort((left, right) => left.slug.compareTo(right.slug));
}

List<_CloudSkillCatalogCandidate> _cloudSkillCatalogCandidates({
  required Iterable<Map<String, dynamic>> userSkills,
  required Iterable<Map<String, dynamic>> serviceConnections,
  required Iterable<Map<String, dynamic>> appSkillSettings,
  required bool isChildConversation,
  Set<String>? a2uiSupportedComponents,
}) {
  final candidates = <_CloudSkillCatalogCandidate>[
    ..._cloudUserSkillCatalogCandidates(
      userSkills: userSkills,
      serviceConnections: serviceConnections,
    ),
    if (!isChildConversation &&
        cloudAppSkillEnabled(agentsSkillSlug, appSkillSettings))
      (
        id: agentsSkillSlug,
        slug: agentsSkillSlug,
        title: agentsSkillTitle,
        description: '',
        provenance: AgentContextProvenance.applicationSkill,
      ),
    ..._cloudServiceSkillCatalogCandidates(
      serviceConnections: serviceConnections,
    ),
  ];
  if (!isChildConversation &&
      (a2uiSupportedComponents == null || a2uiSupportedComponents.isNotEmpty)) {
    candidates.addAll(
      internalAppSkillDefinitions
          .where((skill) => skill.contentOnly)
          .map(
            (skill) => (
              id: skill.identifier,
              slug: skill.slug,
              title: skill.title,
              description: skill.description,
              provenance: AgentContextProvenance.applicationSkill,
            ),
          ),
    );
  }

  return candidates;
}

Iterable<_CloudSkillCatalogCandidate> _cloudUserSkillCatalogCandidates({
  required Iterable<Map<String, dynamic>> userSkills,
  required Iterable<Map<String, dynamic>> serviceConnections,
}) sync* {
  for (final skill in userSkills) {
    final id = skill['id'];
    final slug = skill['slug'];
    final title = skill['title'];
    if (id is! String ||
        slug is! String ||
        title is! String ||
        !cloudUserSkillReady(skill, serviceConnections)) {
      continue;
    }
    yield (
      id: id,
      slug: slug,
      title: title,
      description: skill['description'] as String? ?? '',
      provenance: AgentContextProvenance.importedSkill,
    );
  }
}

Iterable<_CloudSkillCatalogCandidate> _cloudServiceSkillCatalogCandidates({
  required Iterable<Map<String, dynamic>> serviceConnections,
}) => serviceSkillDefinitions
    .where(
      (skill) => cloudServiceSkillReady(skill, serviceConnections),
    )
    .map(
      (skill) => (
        id: skill.identifier,
        slug: skill.slug,
        title: skill.title,
        description: skill.description,
        provenance: AgentContextProvenance.applicationSkill,
      ),
    );

List<Map<String, dynamic>> cloudRequestMessagesWithToolExchanges({
  required Iterable<Map<String, dynamic>> baseMessages,
  required Iterable<Map<String, dynamic>> toolExchanges,
}) => composeProviderRequestMessages(
  baseMessages: baseMessages,
  toolExchanges: toolExchanges,
).map((message) => Map<String, dynamic>.from(message)).toList(growable: false);

const _providerToolBatchesMetadataKey = 'providerToolBatches';

Future<void> persistProviderToolBatch(
  Session session, {
  required int assistantMessageId,
  required Map<String, dynamic> assistantMessage,
  required Iterable<ServerToolRequest> requests,
}) => session.db.transaction((transaction) async {
  final assistant = await ConversationMessage.db.findById(
    session,
    assistantMessageId,
    transaction: transaction,
    lockMode: LockMode.forUpdate,
  );
  if (assistant == null ||
      ConversationStatuses.isMessageTerminal(assistant.status)) {
    throw const ConversationEngineConfigurationException('assistant_message');
  }
  final metadata = assistant.metadataJson == null
      ? <String, dynamic>{}
      : _jsonObject(assistant.metadataJson!);
  final batches = List<dynamic>.from(
    metadata[_providerToolBatchesMetadataKey] as List? ?? const [],
  );
  batches.add({
    'assistant': assistantMessage,
    'toolCallIds': requests.map((request) => request.id).toList(),
  });
  metadata[_providerToolBatchesMetadataKey] = batches;
  await ConversationMessage.db.updateRow(
    session,
    assistant.copyWith(
      metadataJson: jsonEncode(metadata),
      revision: assistant.revision + 1,
      updatedAt: DateTime.now().toUtc(),
    ),
    transaction: transaction,
  );
});

List<Map<String, dynamic>> persistedProviderToolExchanges({
  required Iterable<ConversationMessage> messages,
  required Iterable<ConversationToolCall> calls,
}) {
  final callsById = {
    for (final call in calls.where((call) => call.status != 'running'))
      call.stableId: call,
  };
  final replayedCallIds = <String>{};
  final exchanges = <Map<String, dynamic>>[];
  for (final message in messages) {
    if (message.metadataJson == null) continue;
    final batches = _jsonObject(
      message.metadataJson!,
    )[_providerToolBatchesMetadataKey];
    if (batches is! List) continue;
    for (final batch in batches.whereType<Map>()) {
      final assistant = batch['assistant'];
      final callIds = batch['toolCallIds'];
      if (assistant is! Map || callIds is! List) continue;
      final batchCalls = callIds
          .whereType<String>()
          .map(callsById.remove)
          .whereType<ConversationToolCall>()
          .toList(growable: false);
      if (batchCalls.isEmpty) continue;
      replayedCallIds.addAll(batchCalls.map((call) => call.stableId));
      exchanges.addAll(
        providerToolExchangeMessages(
          [
            for (final call in batchCalls)
              ProviderToolCallRecord(
                id: call.stableId,
                name: call.name,
                arguments: isWorkspaceToolName(call.name)
                    ? workspaceToolArgumentsForContext(
                        call.name,
                        _jsonObject(call.argumentsJson),
                      )
                    : Map<String, Object?>.from(
                        jsonDecode(call.argumentsJson) as Map,
                      ),
              ),
          ],
          assistantContent: assistant['content'] as String?,
          resultsByCallId: {
            for (final call in batchCalls)
              call.stableId: _toolResultForContext(call),
          },
        ).map((message) => Map<String, dynamic>.from(message)),
      );
    }
  }
  final unbatchedCalls = calls
      .where(
        (call) =>
            call.status != 'running' &&
            !replayedCallIds.contains(call.stableId),
      )
      .toList(growable: false);
  if (unbatchedCalls.isNotEmpty) {
    exchanges.addAll(
      providerToolExchangeMessages(
        [
          for (final call in unbatchedCalls)
            ProviderToolCallRecord(
              id: call.stableId,
              name: call.name,
              arguments: isWorkspaceToolName(call.name)
                  ? workspaceToolArgumentsForContext(
                      call.name,
                      _jsonObject(call.argumentsJson),
                    )
                  : Map<String, Object?>.from(
                      jsonDecode(call.argumentsJson) as Map,
                    ),
            ),
        ],
        resultsByCallId: {
          for (final call in unbatchedCalls)
            call.stableId: _toolResultForContext(call),
        },
      ).map((message) => Map<String, dynamic>.from(message)),
    );
  }

  return exchanges;
}

List<AgentSkill> cloudAppSkillsForIds(
  Iterable<String> skillIds, {
  String? languageCode,
}) {
  final appSkills = <AgentSkill>[];
  for (final skillId in skillIds) {
    if (skillId == agentsSkillSlug) {
      appSkills.add(
        AgentSkill(
          title: agentsSkillTitle,
          content: serverAgentsSkillContentForLanguageCode(languageCode),
          identity: agentsSkillSlug,
        ),
      );
      continue;
    }
    for (final definition in serviceSkillDefinitions) {
      if (definition.identifier == skillId || definition.slug == skillId) {
        appSkills.add(
          AgentSkill(
            title: definition.title,
            content: definition.content,
            identity: definition.identifier,
          ),
        );
        break;
      }
    }
  }

  return appSkills;
}

abstract interface class ConversationEngineHost {
  Future<ConversationEngineResult> executeTurn(
    Session session, {
    required ConversationJob job,
    required ConversationTurn turn,
    required List<ConversationMessage> messages,
    required ConversationProgressPublisher liveTurns,
    Future<void>? leaseLost,
  });

  Future<ConversationCompactionResult> compact(
    Session session, {
    required ConversationJob job,
    required List<ConversationMessage> messages,
    Future<void>? leaseLost,
  });
}

final class const ServerConversationEngineHost({
  final ConversationCancellationProbe cancellationProbe =
      const DatabaseConversationCancellationProbe(),
  final ConversationAdmissionGate admissionGate =
      const DatabaseConversationAdmissionGate(),
  final ConversationAttachmentReader attachmentReader =
      const ServerConversationAttachmentReader(),
  final ServerToolRuntime? toolRuntime,
  final ConversationProviderTransport? providerTransport,
  final ConversationHostLookup lookup = InternetAddress.lookup,
}) implements ConversationEngineHost {
  @override
  Future<ConversationEngineResult> executeTurn(
    Session session, {
    required ConversationJob job,
    required ConversationTurn turn,
    required List<ConversationMessage> messages,
    required ConversationProgressPublisher liveTurns,
    Future<void>? leaseLost,
  }) async {
    if (await cancellationProbe.isCancelled(session, turn.id!)) {
      throw const ConversationCancelledException();
    }
    if (_actorUserId(job) != turn.initiatorUserId) {
      throw const ConversationCancelledException();
    }
    final config = await _loadConfig(session, job, messages);
    final conversation = await Conversation.db.findById(
      session,
      job.conversationId,
    );
    if (conversation == null) {
      throw const ConversationEngineConfigurationException('conversation');
    }
    final languageCode = conversation_repo.conversationLanguageCodeForJob(
      job.payloadJson,
    );
    final a2uiComponents = cloudA2uiSupportedComponents(
      job.payloadJson,
      isChildConversation: conversation.parentConversationStableId != null,
    );
    final a2uiEnabled = a2uiComponents.isNotEmpty;
    var requestMessages = await _requestMessages(
      session,
      job,
      messages,
      conversationStableId: conversation.stableId,
      a2uiSupportedComponents: a2uiComponents,
    );
    requestMessages.insertAll(
      0,
      await _agentContextMessages(
        session,
        job,
        a2uiSupportedComponents: a2uiComponents,
      ),
    );
    final toolExchanges = <Map<String, dynamic>>[];
    final codec = ChatCompletionsCodec(
      errorLabel: config.providerId,
      supportsStrictToolSampling: config.providerSupportsStrictToolSampling,
      strictToolSamplingProfile: config.strictToolSamplingProfile,
      customize: (modelName, _) => (
        model: modelName,
        extraBody: reasoningRequestBody(
          config.providerId,
          config.reasoningConfiguration,
        ),
      ),
    );
    final response = ConversationResponseAccumulator(
      publisher: liveTurns,
      a2uiSupportedComponents: a2uiComponents,
    );
    final a2uiDecoder = A2uiTextDecoder();
    final runtime =
        toolRuntime ??
        ServerToolRuntime(
          executor: ServerToolExecutorService(
            a2uiSupportedComponents: a2uiComponents,
          ).call,
        );
    final assistantStableId = turn.assistantMessageId == null
        ? null
        : (await ConversationMessage.db.findById(
            session,
            turn.assistantMessageId!,
          ))?.stableId;
    final debugA2ui = session.serverpod.runMode == ServerpodRunMode.development;
    void traceA2ui(String stage, Map<String, Object?> details) {
      if (!debugA2ui) return;
      session.log(
        '[A2UI cloud] ${jsonEncode({
          'stage': stage,
          'conversation': conversation.stableId,
          'message': assistantStableId,
          'turn': turn.id,
          ...details,
        })}',
      );
    }

    traceA2ui('start', {'enabled': a2uiEnabled, 'model': config.modelId});
    var tools = await runtime.loadTools(
      session,
      workspaceId: job.workspaceId,
      conversationStableId: conversation.stableId,
      languageCode: languageCode,
    );
    final resumedCalls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.turnId.equals(turn.id),
      orderBy: (table) => table.id,
    );
    final replayableCalls = resumedCalls
        .where(
          (call) =>
              call.status == 'approved' ||
              call.status == 'running' ||
              call.status == 'awaitingSubAgents',
        )
        .toList(growable: false);
    if (resumedCalls.isNotEmpty) {
      final dispositions = await Future.wait(
        replayableCalls.map(
          (call) async => (
            call: call,
            disposition: await runtime.handle(
              session,
              turn: turn,
              messageId: turn.assistantMessageId!,
              request: ServerToolRequest(
                id: call.stableId,
                name: call.name,
                arguments: _jsonObject(call.argumentsJson),
                userFacingDescription: call.userFacingDescription,
                languageCode: languageCode,
              ),
            ),
          ),
        ),
      );
      final awaitingSubAgentToolCallIds = [
        for (final entry in dispositions)
          if (entry.disposition == ServerToolDisposition.awaitingSubAgents)
            entry.call.stableId,
      ];
      final awaitingApproval = dispositions.any(
        (entry) => entry.disposition == ServerToolDisposition.awaitingApproval,
      );
      if (awaitingSubAgentToolCallIds.isNotEmpty) {
        return ConversationEngineResult(
          content: '',
          finishReason: 'awaiting_sub_agents',
          inputTokens: 0,
          outputTokens: 0,
          totalTokens: 0,
          awaitingSubAgents: true,
          awaitingSubAgentToolCallIds: awaitingSubAgentToolCallIds,
        );
      }
      if (awaitingApproval) {
        return const ConversationEngineResult(
          content: '',
          finishReason: 'awaiting_approval',
          inputTokens: 0,
          outputTokens: 0,
          totalTokens: 0,
          awaitingApproval: true,
        );
      }
      final completedCalls = await ConversationToolCall.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(job.workspaceId) &
            table.turnId.equals(turn.id),
        orderBy: (table) => table.id,
      );
      final pendingCalls = completedCalls
          .where((call) => call.status == 'pending')
          .toList(growable: false);
      if (pendingCalls.isNotEmpty) {
        return const ConversationEngineResult(
          content: '',
          finishReason: 'awaiting_approval',
          inputTokens: 0,
          outputTokens: 0,
          totalTokens: 0,
          awaitingApproval: true,
        );
      }

      if (completedCalls.any((call) => call.status == 'running')) {
        throw const ConversationEngineConfigurationException(
          'tool_execution_in_progress',
        );
      }
      final resolvedCalls = await ConversationToolCall.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(job.workspaceId) &
            table.messageId.inSet(
              messages.map((message) => message.id).whereType<int>().toSet(),
            ) &
            table.status.notEquals('running'),
      );
      final inheritedDetachedToolCallIdsByMessageId =
          await _inheritedDetachedBackgroundToolCallIds(
            session,
            workspaceId: job.workspaceId,
            conversationId: job.conversationId,
            messages: messages,
          );
      toolExchanges.addAll(
        persistedProviderToolExchanges(
          messages: messages,
          calls: resolvedCalls.where(
            (call) => !_isDetachedBackgroundToolCall(
              call,
              inheritedDetachedToolCallIdsByMessageId,
            ),
          ),
        ),
      );
      requestMessages = await _refreshedRequestMessages(
        session,
        job,
        messages,
        toolExchanges,
        conversationStableId: conversation.stableId,
        a2uiSupportedComponents: a2uiComponents,
      );
      tools = await runtime.loadTools(
        session,
        workspaceId: job.workspaceId,
        conversationStableId: conversation.stableId,
        languageCode: languageCode,
      );
    }
    ModelResponse providerResponse;
    for (var iteration = 0; ; iteration++) {
      final debugOutput = StringBuffer();
      var outputCharacters = 0;
      if (iteration >= 20) {
        throw const ConversationEngineConfigurationException('tool_loop_limit');
      }
      final toolSampling = evaluateCloudToolSampling(
        codec,
        tools,
        policy: config.toolSamplingPolicy,
        modelSupportsStrict: config.modelSupportsStrictToolSampling,
      );
      if (debugA2ui) {
        for (final decision in toolSampling.decisions) {
          if (decision.policy == ToolSamplingPolicy.off) continue;
          session.log(
            'Tool sampling: ${jsonEncode(decision.toDiagnostic())}',
          );
        }
      }
      toolSampling.requireStrict();
      providerResponse = await admissionGate
          .run(
            session,
            job: job,
            providerId: config.providerId,
            body: (admissionLost) async => codec.stream(
              (body) => _startFencedProviderTransport(
                session,
                workspaceId: job.workspaceId,
                userId: turn.initiatorUserId,
                turnId: turn.id!,
                config: config,
                start: () =>
                    providerTransport?.call(body) ??
                    _transport(
                      config,
                      body,
                      session: session,
                      workspaceId: job.workspaceId,
                      userId: turn.initiatorUserId,
                      turnId: turn.id!,
                      leaseLost: _first(leaseLost, admissionLost),
                    ),
              ),
              {
                'model': config.modelId,
                'messages': await const WorkspacePromptProjection().call(
                  session,
                  turn,
                  requestMessages,
                ),
                if (tools.isNotEmpty) 'tools': toolSampling.definitions,
                'stream': true,
                'stream_options': {'include_usage': true},
              },
              (chunk) {
                final text = chunk.content
                    .where((part) => part.isText)
                    .map((part) => part.text ?? '')
                    .join();
                outputCharacters += text.length;
                if (debugA2ui && debugOutput.length < 65536) {
                  final remaining = 65536 - debugOutput.length;
                  debugOutput.write(
                    text.length <= remaining
                        ? text
                        : text.substring(0, remaining),
                  );
                }
                a2uiDecoder.add(
                  text,
                  onText: response.addText,
                  onMessage: (message) {
                    traceA2ui('decoded', {
                      'iteration': iteration,
                      'surface': message.operation.surfaceId,
                      'operation': message.operation.kind.name,
                      'mode': message.interactionMode,
                    });
                    if (!a2uiEnabled || assistantStableId == null) return;
                    final payload =
                        jsonDecode(message.payloadJson) as Map<String, dynamic>
                          ..['assistantMessageId'] = assistantStableId;
                    response.addA2uiMessage(jsonEncode(payload));
                  },
                  onInvalid: (result) {
                    traceA2ui('parser_rejected', {
                      'iteration': iteration,
                      'charactersReceived': outputCharacters,
                      'issue': result.issue?.name,
                      'surface': result.wireSurfaceId,
                    });
                    if (!a2uiEnabled) return;
                    response.addA2uiIssue(
                      result.issue ?? A2uiIssueCode.malformedPayload,
                      wireSurfaceId: result.wireSurfaceId,
                      diagnosticPayloadJson: result.diagnosticPayloadJson,
                    );
                  },
                );
              },
            ),
          )
          .onError<Object>((error, stackTrace) {
            traceA2ui('generation_failed', {
              'iteration': iteration,
              'errorType': error.runtimeType.toString(),
              'charactersReceived': outputCharacters,
              'outputTruncated': outputCharacters > debugOutput.length,
              'modelOutput': debugOutput.toString(),
            });
            Error.throwWithStackTrace(error, stackTrace);
          });
      await _requireProviderDispatchAccess(
        session,
        workspaceId: job.workspaceId,
        userId: turn.initiatorUserId,
      );
      a2uiDecoder.close(
        onText: response.addText,
        onInvalid: (result) {
          traceA2ui('parser_rejected_at_completion', {
            'iteration': iteration,
            'charactersReceived': outputCharacters,
            'issue': result.issue?.name,
            'surface': result.wireSurfaceId,
          });
          if (!a2uiEnabled) return;
          response.addA2uiIssue(
            result.issue ?? A2uiIssueCode.malformedPayload,
            wireSurfaceId: result.wireSurfaceId,
            diagnosticPayloadJson: result.diagnosticPayloadJson,
          );
        },
      );
      traceA2ui('iteration_complete', {
        'iteration': iteration,
        'finishReason': providerResponse.finishReason.value,
        'charactersReceived': outputCharacters,
        'acceptedPayloads': response.a2uiMessages.length,
        'surfaceIssues': response.a2uiIssuesBySurface,
        'messageIssues': response.a2uiMessageIssues,
        'textCharacters': response.content.length,
        'requiresUserAction': response.requiresUserAction,
        'outputTruncated': outputCharacters > debugOutput.length,
        'modelOutput': debugOutput.toString(),
      });
      final requests = _toolRequests(
        providerResponse.raw,
        languageCode: languageCode,
      );
      if (requests.isEmpty) break;
      final assistantToolMessage = _assistantToolMessage(providerResponse.raw);
      final userFacingDescription = normalizeToolCallUserFacingDescription(
        assistantToolMessage['content'],
      );
      final describedRequests = [
        for (final request in requests)
          ServerToolRequest(
            id: request.id,
            name: request.name,
            arguments: request.arguments,
            userFacingDescription: userFacingDescription,
            languageCode: languageCode,
          ),
      ];
      await persistProviderToolBatch(
        session,
        assistantMessageId: turn.assistantMessageId!,
        assistantMessage: assistantToolMessage,
        requests: describedRequests,
      );

      final dispositions = await Future.wait(
        describedRequests.map(
          (request) async => (
            request: request,
            disposition: await runtime.handle(
              session,
              turn: turn,
              messageId: turn.assistantMessageId!,
              request: request,
            ),
          ),
        ),
      );
      final paused = dispositions.any(
        (entry) => entry.disposition == ServerToolDisposition.awaitingApproval,
      );
      final awaitingSubAgentToolCallIds = [
        for (final entry in dispositions)
          if (entry.disposition == ServerToolDisposition.awaitingSubAgents)
            entry.request.id,
      ];
      if (awaitingSubAgentToolCallIds.isNotEmpty) {
        await _requireProviderDispatchAccess(
          session,
          workspaceId: job.workspaceId,
          userId: turn.initiatorUserId,
        );
        await response.close();

        return ConversationEngineResult(
          content: response.content,
          finishReason: 'awaiting_sub_agents',
          inputTokens: 0,
          outputTokens: 0,
          totalTokens: 0,
          awaitingSubAgents: true,
          awaitingSubAgentToolCallIds: awaitingSubAgentToolCallIds,
          a2uiMessages: response.a2uiMessages,
          a2uiDiagnosticPayloads: response.a2uiDiagnosticPayloads,
          a2uiIssuesBySurface: response.a2uiIssuesBySurface,
          a2uiMessageIssues: response.a2uiMessageIssues,
        );
      }
      if (paused) {
        await _requireProviderDispatchAccess(
          session,
          workspaceId: job.workspaceId,
          userId: turn.initiatorUserId,
        );
        await response.close();

        return ConversationEngineResult(
          content: response.content,
          finishReason: 'stop',
          inputTokens: 0,
          outputTokens: 0,
          totalTokens: 0,
          awaitingApproval: true,
          a2uiMessages: response.a2uiMessages,
          a2uiDiagnosticPayloads: response.a2uiDiagnosticPayloads,
          a2uiIssuesBySurface: response.a2uiIssuesBySurface,
          a2uiMessageIssues: response.a2uiMessageIssues,
        );
      }
      final calls = await ConversationToolCall.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(job.workspaceId) &
            table.turnId.equals(turn.id),
      );
      final toolResults = <Map<String, dynamic>>[];
      for (final request in describedRequests) {
        final call = calls.where((item) => item.stableId == request.id).first;
        toolResults.add({
          'role': 'tool',
          'tool_call_id': request.id,
          'content': _toolResultForContext(call),
        });
      }
      toolExchanges
        ..add(assistantToolMessage)
        ..addAll(toolResults);
      requestMessages = await _refreshedRequestMessages(
        session,
        job,
        messages,
        toolExchanges,
        conversationStableId: conversation.stableId,
        a2uiSupportedComponents: a2uiComponents,
      );
      tools = await runtime.loadTools(
        session,
        workspaceId: job.workspaceId,
        conversationStableId: conversation.stableId,
        languageCode: languageCode,
      );
    }
    await response.close();
    traceA2ui('published', {
      'acceptedPayloads': response.a2uiMessages.length,
      'surfaceIssues': response.a2uiIssuesBySurface,
      'messageIssues': response.a2uiMessageIssues,
      'textCharacters': response.content.length,
    });
    await _requireProviderDispatchAccess(
      session,
      workspaceId: job.workspaceId,
      userId: turn.initiatorUserId,
    );
    if (await cancellationProbe.isCancelled(session, turn.id!)) {
      throw const ConversationCancelledException();
    }
    final usage = providerResponse.usage;

    return ConversationEngineResult(
      content: response.content,
      finishReason: providerResponse.finishReason.value,
      inputTokens: usage?.inputTokens?.toInt() ?? 0,
      outputTokens: usage?.outputTokens?.toInt() ?? 0,
      totalTokens: usage?.totalTokens?.toInt() ?? 0,
      a2uiMessages: response.a2uiMessages,
      a2uiDiagnosticPayloads: response.a2uiDiagnosticPayloads,
      a2uiIssuesBySurface: response.a2uiIssuesBySurface,
      a2uiMessageIssues: response.a2uiMessageIssues,
      requiresUserAction: response.requiresUserAction,
    );
  }

  Future<List<Map<String, dynamic>>> _requestMessages(
    Session session,
    ConversationJob job,
    List<ConversationMessage> messages, {
    required String conversationStableId,
    required Set<String> a2uiSupportedComponents,
  }) async {
    final conversation = await Conversation.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.stableId.equals(conversationStableId),
    );
    final activeCheckpointTranscriptId =
        conversationPromptCheckpointTranscriptId(
          messages: messages,
          activeCheckpointStableId: conversation?.activeCompactionCheckpointId,
        );
    final selectedMessageIds = selectAgentPromptHistory(
      AgentContextSnapshot(messages.map(_messageSnapshot).toList()),
      activeCompactionCheckpointId: activeCheckpointTranscriptId,
    ).messageIds.toSet();
    final result = <Map<String, dynamic>>[];
    for (final message in messages.where(
      (message) =>
          message.status != 'queued' &&
          selectedMessageIds.contains('${message.id}'),
    )) {
      final metadata = message.metadataJson == null
          ? const <String, dynamic>{}
          : _jsonObject(message.metadataJson!);
      final attachmentIds =
          (metadata['attachmentIds'] as List?)?.whereType<int>().toList() ??
          const <int>[];
      final action = A2uiChatContract.decodeActionMetadata(
        metadata,
        conversationId: conversationStableId,
      );
      var content = A2uiChatContract.appendAnswersToPrompt(
        message.content,
        action,
      );
      if (message.role == 'assistant') {
        final filteredMetadata = cloudA2uiMetadataForClient(
          message.metadataJson,
          a2uiSupportedComponents,
        );
        content = appendA2uiSurfacesToPrompt(
          content,
          filteredMetadata == null ? null : _jsonObject(filteredMetadata),
        );
        if (content.isEmpty) continue;
      }
      final attachments = await attachmentReader.read(
        session,
        workspaceId: job.workspaceId,
        objectIds: attachmentIds,
      );
      result.add({
        'role': message.role,
        'content': attachments.isEmpty
            ? content
            : [
                {'type': 'text', 'text': content},
                for (final attachment in attachments)
                  {
                    'type': 'image_url',
                    'image_url': {
                      'url':
                          'data:${attachment.mimeType};base64,${base64Encode(attachment.bytes)}',
                    },
                  },
              ],
      });
    }

    return result;
  }

  Future<List<Map<String, dynamic>>> _refreshedRequestMessages(
    Session session,
    ConversationJob job,
    List<ConversationMessage> messages,
    List<Map<String, dynamic>> toolExchanges, {
    required String conversationStableId,
    required Set<String> a2uiSupportedComponents,
  }) async {
    final baseMessages = await _requestMessages(
      session,
      job,
      messages,
      conversationStableId: conversationStableId,
      a2uiSupportedComponents: a2uiSupportedComponents,
    );
    baseMessages.insertAll(
      0,
      await _agentContextMessages(
        session,
        job,
        a2uiSupportedComponents: a2uiSupportedComponents,
      ),
    );

    return cloudRequestMessagesWithToolExchanges(
      baseMessages: baseMessages,
      toolExchanges: toolExchanges,
    );
  }

  Future<List<Map<String, dynamic>>> _agentContextMessages(
    Session session,
    ConversationJob job, {
    Set<String>? a2uiSupportedComponents,
  }) async {
    final conversation = await Conversation.db.findById(
      session,
      job.conversationId,
    );
    if (conversation == null) return const [];
    final languageCode = conversation_repo.conversationLanguageCodeForJob(
      job.payloadJson,
    );
    final selections = await WorkspaceResource.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.resourceKind.equals(
            WorkspaceResourceKind.conversationSkillSelection,
          ) &
          table.deletedAt.equals(null),
    );
    final conversationSkillIds = selections
        .map((selection) => _jsonObject(selection.data))
        .where((data) => data['conversationId'] == conversation.stableId)
        .map((data) => data['skillId'])
        .whereType<String>()
        .toSet();
    final agentContext = await _agentContext(
      session,
      job,
      conversation: conversation,
    );
    final skillCatalog = await buildCloudSkillCatalog(
      session,
      workspaceId: job.workspaceId,
      activeSkillIds: {...conversationSkillIds, ...agentContext.skillIds},
      isChildConversation: conversation.parentConversationStableId != null,
      a2uiSupportedComponents: a2uiSupportedComponents,
      languageCode: languageCode,
    );
    final messages = [
      {'role': 'system', 'content': toolCallNarrationInstruction},
      ...buildCloudSkillContextMessages(
        agentContent: agentContext.content,
        agentContentProvenance: AgentContextProvenance.userAgentConfiguration,
        skillCatalog: skillCatalog,
        agentSkills: await _skillsForIds(
          session,
          job.workspaceId,
          agentContext.skillIds,
          isChildConversation: conversation.parentConversationStableId != null,
          languageCode: languageCode,
        ),
      ),
      if (conversation.taskBrief case final brief? when brief.trim().isNotEmpty)
        {
          'role': 'user',
          'content': 'User-authored conversation brief:\n\n$brief',
        },
    ];

    return messages;
  }

  Future<({String? content, Set<String> skillIds})> _agentContext(
    Session session,
    ConversationJob job, {
    required Conversation conversation,
  }) async {
    final agentId = conversation.agentId;
    if (agentId == null) return (content: null, skillIds: <String>{});
    final agent = await _activeResource(
      session,
      job.workspaceId,
      WorkspaceResourceKind.agent,
      agentId,
    );
    if (agent == null) return (content: null, skillIds: <String>{});
    final agentData = _jsonObject(agent.data);
    final visibility = agentData['visibility'];
    final isChild = conversation.parentConversationStableId != null;
    if (agentData['isEnabled'] == false ||
        (isChild && visibility == 'chatSelector') ||
        (!isChild && visibility == 'subAgentList')) {
      return (content: null, skillIds: <String>{});
    }
    final associations = await WorkspaceResource.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.resourceKind.equals(WorkspaceResourceKind.agentAssociation) &
          table.deletedAt.equals(null),
    );

    return (
      content: switch (agentData['content']) {
        final String content => content,
        _ => null,
      },
      skillIds: associations
          .map((association) => _jsonObject(association.data))
          .where((data) => data['agentId'] == agentId)
          .map((data) => data['skillId'])
          .whereType<String>()
          .toSet(),
    );
  }

  Future<List<AgentSkill>> _skillsForIds(
    Session session,
    int workspaceId,
    Iterable<String> skillIds, {
    required bool isChildConversation,
    String? languageCode,
  }) async {
    final skills = <AgentSkill>[];
    for (final skillId in skillIds) {
      final skill = await _activeResource(
        session,
        workspaceId,
        WorkspaceResourceKind.skill,
        skillId,
      );
      if (skill == null) continue;
      final data = _jsonObject(skill.data);
      if (data['source'] == 'app' ||
          data['isEnabled'] == false ||
          data['title'] is! String ||
          data['content'] is! String) {
        continue;
      }
      skills.add(
        AgentSkill(
          title: data['title']! as String,
          content: data['content']! as String,
          identity: skillId,
        ),
      );
    }
    final appResources = await _skillContextResources(session, workspaceId);
    final appSettings = appResources
        .where(
          (resource) =>
              resource.resourceKind == WorkspaceResourceKind.skillSetting,
        )
        .map((resource) => _jsonObject(resource.data));
    final appModelConnections = await WorkspaceModelConnection.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) & table.deletedAt.equals(null),
    );
    final serviceConnections = [
      ...appResources
          .where(
            (resource) =>
                resource.resourceKind ==
                WorkspaceResourceKind.serviceConnection,
          )
          .map(
            (resource) => {
              'id': resource.resourceId,
              ..._jsonObject(resource.data),
            },
          ),
      for (final connection in appModelConnections)
        {
          'id': connection.connectionId,
          'name': connection.name,
          'kind': 'modelProvider',
          'providerId': connection.providerId,
          'hasSecret': connection.hasSecret,
        },
    ];
    final enabledAppSkillIds = skillIds.where((skillId) {
      if (skillId == agentsSkillSlug) {
        return cloudAppSkillEnabled(agentsSkillSlug, appSettings);
      }
      final definition = serviceSkillDefinitions
          .where(
            (candidate) =>
                candidate.identifier == skillId || candidate.slug == skillId,
          )
          .firstOrNull;

      return definition != null &&
          cloudServiceSkillReady(definition, serviceConnections);
    });
    skills.addAll(
      cloudAppSkillsForIds(enabledAppSkillIds, languageCode: languageCode),
    );
    final userSkills = appResources
        .where(
          (resource) =>
              resource.resourceKind == WorkspaceResourceKind.skill &&
              _jsonObject(resource.data)['source'] != 'app',
        )
        .map(
          (resource) => {
            'id': resource.resourceId,
            ..._jsonObject(resource.data),
          },
        )
        .toList(growable: false);
    final withManifests = <AgentSkill>[];
    for (final skill in skills) {
      final user = userSkills
          .where((candidate) => candidate['id'] == skill.identity)
          .firstOrNull;
      final app = serviceSkillDefinitions
          .where((candidate) => candidate.identifier == skill.identity)
          .firstOrNull;
      final slug = user?['slug'] as String? ?? app?.slug ?? skill.identity;
      final manifest = slug == null
          ? null
          : await buildCloudSkillManifest(
              slug: slug,
              userSkills: userSkills,
              languageCode: languageCode,
            );
      withManifests.add(
        AgentSkill(
          title: skill.title,
          content: skill.content,
          identity: skill.identity,
          manifest: manifest,
        ),
      );
    }

    return withManifests;
  }

  Future<WorkspaceResource?> _activeResource(
    Session session,
    int workspaceId,
    WorkspaceResourceKind kind,
    String id,
  ) => WorkspaceResource.db.findFirstRow(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) &
        table.resourceKind.equals(kind) &
        table.resourceId.equals(id) &
        table.deletedAt.equals(null),
  );

  @override
  Future<ConversationCompactionResult> compact(
    Session session, {
    required ConversationJob job,
    required List<ConversationMessage> messages,
    Future<void>? leaseLost,
  }) async {
    final actorUserId = _actorUserId(job);
    final config = await _loadConfig(session, job, messages);
    final toolCalls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.messageId.inSet(
            messages.map((message) => message.id).whereType<int>().toSet(),
          ),
    );
    final inheritedDetachedToolCallIdsByMessageId =
        await _inheritedDetachedBackgroundToolCallIds(
          session,
          workspaceId: job.workspaceId,
          conversationId: job.conversationId,
          messages: messages,
        );
    final toolCallsByMessageId = <int, List<ConversationToolCall>>{};
    for (final toolCall in toolCalls.where(
      (call) => !_isDetachedBackgroundToolCall(
        call,
        inheritedDetachedToolCallIdsByMessageId,
      ),
    )) {
      (toolCallsByMessageId[toolCall.messageId] ??= []).add(toolCall);
    }
    final range = selectConversationCompactionRange(
      messages,
      toolCallsByMessageId: toolCallsByMessageId,
      limitContext: config.limitContext,
      limitOutput: config.limitOutput,
      reserveTokens: config.reserveTokens,
      keepRecentTokens: config.keepRecentTokens,
    );
    if (range is! AgentCompactionRangeSelected) {
      throw const ConversationEngineConfigurationException(
        'compaction_range',
      );
    }
    final compactableIds = range.messageIds.toSet();
    final compactable = messages
        .where((message) => compactableIds.contains('${message.id}'))
        .toList();
    final codec = ChatCompletionsCodec(
      errorLabel: config.providerId,
      customize: (modelName, _) => (model: modelName, extraBody: const {}),
    );
    final response = await codec.complete(
      (body) => _startFencedProviderTransport(
        session,
        workspaceId: job.workspaceId,
        userId: actorUserId,
        turnId: null,
        config: config,
        start: () =>
            providerTransport?.call(body) ??
            _transport(
              config,
              body,
              session: session,
              workspaceId: job.workspaceId,
              userId: actorUserId,
              leaseLost: leaseLost,
            ),
      ),
      {
        'model': config.modelId,
        'messages': [
          {'role': 'system', 'content': conversationCompactionSystemPrompt},
          for (final message in compactable)
            {'role': message.role, 'content': message.content},
          {
            'role': 'user',
            'content': conversationCompactionRequestPrompt,
          },
        ],
        'stream': false,
      },
    );
    await _requireProviderDispatchAccess(
      session,
      workspaceId: job.workspaceId,
      userId: actorUserId,
    );
    final summaryText =
        response.message?.content
            .where((part) => part.isText)
            .map((part) => part.text ?? '')
            .join() ??
        '';
    late final String summary;
    try {
      summary = requireCompactionSummary(summaryText);
    } on FormatException {
      throw const ConversationEngineConfigurationException(
        'compaction_summary',
      );
    }

    return ConversationCompactionResult(
      summary: appendDurableSkillActivations(
        summary,
        await _durableSkillActivations(
          session,
          job.workspaceId,
          range,
          excludedToolCallIdsByMessageId:
              inheritedDetachedToolCallIdsByMessageId,
        ),
      ),
      range: range,
      providerId: config.providerId,
      modelId: config.modelId,
    );
  }

  Future<List<String>> _durableSkillActivations(
    Session session,
    int workspaceId,
    AgentCompactionRangeSelected range, {
    required Map<int, Set<String>> excludedToolCallIdsByMessageId,
  }) async {
    final messageIds = range.messageIds.map(int.parse).toSet();
    if (messageIds.isEmpty) return const [];
    final calls = await ConversationToolCall.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.messageId.inSet(messageIds) &
          table.name.equals(activateSkillToolName),
      orderBy: (table) => table.id,
    );
    final latestBySkill = <String, String>{};
    for (final call in calls.where(
      (call) => !_isDetachedBackgroundToolCall(
        call,
        excludedToolCallIdsByMessageId,
      ),
    )) {
      final result = call.resultJson;
      if (result == null || !result.startsWith('<skill_content ')) continue;
      latestBySkill[_activationSkillKey(call)] = result;
    }

    return latestBySkill.values.toList(growable: false);
  }

  Future<Map<int, Set<String>>> _inheritedDetachedBackgroundToolCallIds(
    Session session, {
    required int workspaceId,
    required int conversationId,
    required Iterable<ConversationMessage> messages,
  }) async {
    final inheritedMessageIds = messages
        .where((message) => message.conversationId != conversationId)
        .map((message) => message.id)
        .whereType<int>()
        .toSet();
    if (inheritedMessageIds.isEmpty) return const {};
    final workRecords = await BackgroundWorkRecord.db.find(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.originatingMessageId.inSet(inheritedMessageIds),
    );
    final toolCallIdsByMessageId = <int, Set<String>>{};
    for (final work in workRecords) {
      final messageId = work.originatingMessageId;
      if (messageId == null) continue;
      (toolCallIdsByMessageId[messageId] ??= <String>{}).add(work.toolCallId);
    }

    return toolCallIdsByMessageId;
  }

  Future<_ProviderConfig> _loadConfig(
    Session session,
    ConversationJob job,
    List<ConversationMessage> messages,
  ) async {
    final turnId = job.turnId;
    final turn = turnId == null
        ? null
        : await ConversationTurn.db.findById(session, turnId);
    if ((turnId != null && turn == null) ||
        (job.sharingConsentRequired &&
            job.kind == ConversationJobKinds.turn &&
            turnId == null) ||
        (job.sharingConsentRequired && job.providerGrantId == null) ||
        (turn?.sharingConsentRequired == true &&
            turn?.providerGrantId == null) ||
        (turn?.additionalSharingConsentRequired == true &&
            (turn?.additionalProviderGrantIds == null ||
                turn!.additionalProviderGrantIds!.isEmpty)) ||
        (turn?.additionalProviderGrantIds != null &&
            turn?.providerGrantId == null)) {
      throw const ConversationEngineConfigurationException('provider_grant');
    }
    final grantId = job.providerGrantId ?? turn?.providerGrantId;
    if (job.providerGrantId != null &&
        turn?.providerGrantId != null &&
        job.providerGrantId != turn!.providerGrantId) {
      throw const ConversationEngineConfigurationException('provider_grant');
    }
    final payload = job.payloadJson;
    final payloadObject = payload == null
        ? const <String, dynamic>{}
        : _jsonObject(payload);
    final actorUserId = payloadObject['actorUserId'];
    if (actorUserId is! String) {
      throw const ConversationEngineConfigurationException('initiator');
    }
    if (!await hasActiveConversationAccess(
      session,
      workspaceId: job.workspaceId,
      userId: actorUserId,
    )) {
      throw const ConversationCancelledException();
    }
    final metadata = messages.reversed
        .where((message) => message.role == 'user')
        .map((message) => message.metadataJson)
        .whereType<String>()
        .map(_jsonObject)
        .firstOrNull;
    final selectionId = metadata?['modelSelectionId'];
    if (selectionId is! String || selectionId.isEmpty) {
      throw const ConversationEngineConfigurationException('model_selection');
    }
    final conversation = await Conversation.db.findById(
      session,
      job.conversationId,
    );
    if (conversation == null) {
      throw const ConversationEngineConfigurationException('conversation');
    }
    final selection = await const VirtualWorkspaceModelSelectionResolver()
        .resolve(
          session,
          workspaceId: job.workspaceId,
          selectionId: selectionId,
        );
    if (selection == null) {
      throw const ConversationEngineConfigurationException('model');
    }
    final selectionPolicy = await WorkspaceModelSelectionToolSamplingPolicy.db
        .findFirstRow(
          session,
          where: (table) =>
              table.workspaceId.equals(job.workspaceId) &
              table.connectionId.equals(selection.connection.connectionId) &
              table.modelId.equals(selection.model.modelId),
        );
    final reasoningOptions = _reasoningOptions(
      selection.model.reasoningOptionsJson,
      selection.model.supportsReasoning,
    );
    final persistedReasoning = payloadObject['reasoningConfigJson'];
    final reasoningJson = payloadObject.containsKey('reasoningConfigJson')
        ? persistedReasoning is String
              ? persistedReasoning
              : null
        : conversation.reasoningConfigJson;
    final configuredReasoning = ReasoningConfiguration.decode(
      reasoningJson,
    );
    final reasoningConfiguration =
        configuredReasoning != null &&
            configuredReasoning.isValidFor(reasoningOptions)
        ? configuredReasoning
        : null;
    final connection = selection.connection;
    final validated = await validatePublicHttpsUri(
      connection.url ?? defaultProviderUrl(connection.providerId),
      lookup: lookup,
    );
    final secret = await const WorkspaceSecretResolver().findForInitiator(
      session,
      workspaceId: job.workspaceId,
      kind: WorkspaceSecretKind.provider,
      initiatorUserId: actorUserId,
      resourceId: connection.connectionId,
      allowWorkspaceFallback: true,
    );
    if (secret == null) {
      throw const ConversationEngineConfigurationException('provider_secret');
    }
    if (!await hasActiveConversationAccess(
      session,
      workspaceId: job.workspaceId,
      userId: actorUserId,
    )) {
      throw const ConversationCancelledException();
    }
    final uri = providerRequestUri(connection.providerId, validated.uri);
    final compactionResource = await WorkspaceResource.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(job.workspaceId) &
          table.resourceKind.equals(WorkspaceResourceKind.compactionSetting) &
          table.resourceId.equals('workspace') &
          table.deletedAt.equals(null),
    );
    Map<String, dynamic> compactionSettings = const {};
    if (compactionResource != null) {
      try {
        final decoded = jsonDecode(compactionResource.data);
        if (decoded is Map<String, dynamic>) compactionSettings = decoded;
      } on FormatException {
        // Invalid optional budgets preserve legacy compaction selection.
      }
    }
    final overrides = compactionSettings['modelOverrides'];
    final modelOverride = overrides is Map
        ? overrides['${connection.providerId}/${selection.model.modelId}']
        : null;
    final override = modelOverride is Map ? modelOverride : const {};
    int? nonNegativeInt(String key) {
      final value = override[key];

      return value is int && value >= 0 ? value : null;
    }

    session.log(
      'Conversation provider request: job=${job.id}, '
      'provider=${connection.providerId}, model=${selection.model.modelId}.',
    );
    final profile = strictToolSamplingProfile(
      connection.providerId,
      selection.model.modelId,
      validated.uri.toString(),
    );
    final providerSupportsStrict = profile != null;
    final modelSupportsStrict =
        providerSupportsStrict && selection.model.supportsToolCalls;
    final toolSamplingPolicy = selectionPolicy != null
        ? ToolSamplingPolicy.fromJson(selectionPolicy.toolSamplingPolicy)
        : payloadObject.containsKey('toolSamplingPolicy')
        ? ToolSamplingPolicy.fromJson(payloadObject['toolSamplingPolicy'])
        : modelSupportsStrict
        ? ToolSamplingPolicy.prefer
        : ToolSamplingPolicy.off;

    return _ProviderConfig(
      connection: connection,
      providerGrantId: grantId,
      additionalProviderGrantIds: turn?.additionalProviderGrantIds ?? const [],
      providerId: connection.providerId,
      modelId: selection.model.modelId,
      providerSupportsStrictToolSampling: providerSupportsStrict,
      modelSupportsStrictToolSampling: modelSupportsStrict,
      strictToolSamplingProfile: profile,
      toolSamplingPolicy: toolSamplingPolicy,
      uri: uri,
      address: validated.address,
      headers: providerHeaders(
        connection.providerId,
        providerCredential(
          connection.providerId,
          await const WorkspaceSecretCipher().decrypt(session, secret),
        ),
      ),
      reasoningConfiguration: reasoningConfiguration,
      limitContext: selection.model.limitContext,
      limitOutput: selection.model.limitOutput,
      reserveTokens: nonNegativeInt('reserveTokens'),
      keepRecentTokens: nonNegativeInt('keepRecentTokens'),
    );
  }

  Future<ProviderTransportResponse> _transport(
    _ProviderConfig config,
    Map<String, dynamic> body, {
    required Session session,
    required int workspaceId,
    required String userId,
    int? turnId,
    Future<void>? leaseLost,
  }) async {
    final client = pinnedHttpClient(config.address);
    final transportDone = Completer<void>();
    if (turnId != null) {
      unawaited(
        _closeOnAbort(client, session, turnId, leaseLost, transportDone),
      );
    }
    try {
      final request = await client.postUrl(config.uri);
      config.headers.forEach(request.headers.set);
      request.headers.contentType = ContentType.json;
      if (config.providerGrantId != null) request.followRedirects = false;
      final encodedBody = jsonEncode(body);
      final grantOwners = await _grantOwners(session, config);
      final dispatch = await session.db.transaction((transaction) async {
        await _lockProviderDispatchAccess(
          session,
          workspaceId: workspaceId,
          userId: userId,
          additionalUserIds: grantOwners.values,
          transaction: transaction,
        );
        await _requireProviderGrant(
          session,
          config: config,
          workspaceId: workspaceId,
          grantOwners: grantOwners,
          transaction: transaction,
        );
        request.write(encodedBody);
        // Keep the Future nested in a record. Awaiting request.close here would
        // hold the account/workspace locks for the provider response latency.
        return (
          response: request.close(),
        );
      });
      final response = await dispatch.response.timeout(
        const Duration(seconds: 90),
      );
      final responseBody = response.timeout(const Duration(seconds: 90));
      final providerStream = turnId == null
          ? _closeClientAfter(responseBody, client, transportDone)
          : cancellationCheckedStream(
              _closeClientAfter(responseBody, client, transportDone),
              () => cancellationProbe.isCancelled(session, turnId),
            );

      return ProviderTransportResponse(
        statusCode: response.statusCode,
        retryAfter: _providerRetryAfter(response.headers.value('retry-after')),
        body: _classifyProviderTransportStream(providerStream),
      );
    } on SocketException catch (error, stackTrace) {
      client.close(force: true);
      if (!transportDone.isCompleted) transportDone.complete();
      Error.throwWithStackTrace(
        ProviderTransientFailureException(error),
        stackTrace,
      );
    } on HttpException catch (error, stackTrace) {
      client.close(force: true);
      if (!transportDone.isCompleted) transportDone.complete();
      Error.throwWithStackTrace(
        ProviderTransientFailureException(error),
        stackTrace,
      );
    } on Object {
      client.close(force: true);
      if (!transportDone.isCompleted) transportDone.complete();
      rethrow;
    }
  }

  Future<ProviderTransportResponse> _startFencedProviderTransport(
    Session session, {
    required int workspaceId,
    required String userId,
    required int? turnId,
    required _ProviderConfig config,
    required Future<ProviderTransportResponse> Function() start,
  }) async {
    final grantOwners = await _grantOwners(session, config);
    final dispatch = await session.db.transaction((transaction) async {
      await _lockProviderDispatchAccess(
        session,
        workspaceId: workspaceId,
        userId: userId,
        additionalUserIds: grantOwners.values,
        transaction: transaction,
      );
      await _requireProviderGrant(
        session,
        config: config,
        workspaceId: workspaceId,
        grantOwners: grantOwners,
        transaction: transaction,
      );
      // Start the callback under the fence but keep its Future nested so the
      // transaction releases before provider or injected transport latency.
      return (
        response: start(),
      );
    });
    final response = await dispatch.response;
    return ProviderTransportResponse(
      statusCode: response.statusCode,
      contentLength: response.contentLength,
      retryAfter: response.retryAfter,
      body: cancellationCheckedStream(
        response.body,
        () => _providerDispatchIsCancelled(
          session,
          workspaceId: workspaceId,
          userId: userId,
          turnId: turnId,
        ),
      ),
    );
  }

  Future<bool> _providerDispatchIsCancelled(
    Session session, {
    required int workspaceId,
    required String userId,
    required int? turnId,
  }) async {
    if (turnId != null &&
        await cancellationProbe.isCancelled(session, turnId)) {
      return true;
    }
    try {
      await _requireProviderDispatchAccess(
        session,
        workspaceId: workspaceId,
        userId: userId,
      );
      return false;
    } on ConversationCancelledException {
      return true;
    }
  }

  Future<void> _requireProviderDispatchAccess(
    Session session, {
    required int workspaceId,
    required String userId,
  }) => session.db.transaction((transaction) async {
    await _lockProviderDispatchAccess(
      session,
      workspaceId: workspaceId,
      userId: userId,
      transaction: transaction,
    );
  });

  Future<void> _lockProviderDispatchAccess(
    Session session, {
    required int workspaceId,
    required String userId,
    required Transaction transaction,
    Iterable<String> additionalUserIds = const [],
  }) async {
    final userIds = {userId, ...additionalUserIds}.toList()..sort();
    for (final lockedUserId in userIds) {
      final authUser = await const AuthUserLock().lock(
        session,
        userId: lockedUserId,
        transaction: transaction,
      );
      if (authUser == null) throw const ConversationCancelledException();
    }
    final workspace = await CloudWorkspace.db.findFirstRow(
      session,
      where: (table) =>
          table.id.equals(workspaceId) &
          table.deletedAt.equals(null) &
          table.erasureRequestedAt.equals(null),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (workspace == null) throw const ConversationCancelledException();
    final member = await WorkspaceMember.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.userId.equals(userId) &
          table.removedAt.equals(null),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (member == null) throw const ConversationCancelledException();
  }

  Future<void> _requireProviderGrant(
    Session session, {
    required _ProviderConfig config,
    required int workspaceId,
    required Map<int, String> grantOwners,
    required Transaction transaction,
  }) async {
    final grantId = config.providerGrantId;
    if (grantId == null) return;
    final grant = await CloudProviderGrant.db.findById(
      session,
      grantId,
      transaction: transaction,
    );
    final current = await WorkspaceModelConnection.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.connectionId.equals(config.connection.connectionId) &
          table.deletedAt.equals(null),
      transaction: transaction,
    );
    final route = current == null
        ? null
        : cloudProviderRoute(current, config.modelId);
    final loadedRoute = cloudProviderRoute(config.connection, config.modelId);
    if (grant == null ||
        grant.workspaceId != workspaceId ||
        grant.userId != grantOwners[grantId] ||
        grant.revokedAt != null ||
        grant.scopeRevision != cloudProviderScopeRevision ||
        route == null ||
        loadedRoute == null ||
        route != loadedRoute ||
        grant.routeRevision != route.revision ||
        grant.recipient != route.recipient) {
      throw const ConversationCancelledException();
    }
    final primaryMember = await WorkspaceMember.db.findFirstRow(
      session,
      where: (table) =>
          table.workspaceId.equals(workspaceId) &
          table.userId.equals(grant.userId) &
          table.removedAt.equals(null),
      transaction: transaction,
    );
    if (primaryMember == null) throw const ConversationCancelledException();
    for (final additionalId in config.additionalProviderGrantIds) {
      final additional = await CloudProviderGrant.db.findById(
        session,
        additionalId,
        transaction: transaction,
      );
      if (additional == null ||
          additional.userId != grantOwners[additionalId] ||
          additional.workspaceId != workspaceId ||
          additional.revokedAt != null ||
          additional.scopeRevision != cloudProviderScopeRevision ||
          additional.routeRevision != route.revision ||
          additional.recipient != route.recipient) {
        throw const ConversationCancelledException();
      }
      final additionalMember = await WorkspaceMember.db.findFirstRow(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.userId.equals(additional.userId) &
            table.removedAt.equals(null),
        transaction: transaction,
      );
      if (additionalMember == null) {
        throw const ConversationCancelledException();
      }
    }
  }

  Future<Map<int, String>> _grantOwners(
    Session session,
    _ProviderConfig config,
  ) async {
    final owners = <int, String>{};
    for (final id in {
      if (config.providerGrantId != null) config.providerGrantId!,
      ...config.additionalProviderGrantIds,
    }) {
      final grant = await CloudProviderGrant.db.findById(session, id);
      if (grant == null) throw const ConversationCancelledException();
      owners[id] = grant.userId;
    }
    return owners;
  }
}

String _actorUserId(ConversationJob job) {
  final payload = job.payloadJson;
  if (payload == null) {
    throw const ConversationEngineConfigurationException('initiator');
  }
  final actorUserId = _jsonObject(payload)['actorUserId'];
  if (actorUserId is! String) {
    throw const ConversationEngineConfigurationException('initiator');
  }
  return actorUserId;
}

Stream<List<int>> _classifyProviderTransportStream(
  Stream<List<int>> stream,
) async* {
  try {
    yield* stream;
  } on SocketException catch (error, stackTrace) {
    Error.throwWithStackTrace(
      ProviderTransientFailureException(error),
      stackTrace,
    );
  } on HttpException catch (error, stackTrace) {
    Error.throwWithStackTrace(
      ProviderTransientFailureException(error),
      stackTrace,
    );
  }
}

Duration? _providerRetryAfter(String? value) {
  final header = value?.trim();
  if (header == null || header.isEmpty) return null;

  const maximumDelay = Duration(seconds: 60);
  final seconds = int.tryParse(header);
  if (seconds != null) {
    if (seconds <= 0) return .zero;
    if (seconds > 60) return maximumDelay;
    final delay = Duration(seconds: seconds);

    return delay > maximumDelay ? maximumDelay : delay;
  }

  try {
    final difference = HttpDate.parse(header)
        .difference(DateTime.now().toUtc());
    if (difference <= Duration.zero) return .zero;

    return difference > maximumDelay ? maximumDelay : difference;
  } on FormatException {
    return null;
  }
}

String _activationSkillKey(ConversationToolCall call) {
  try {
    final arguments = jsonDecode(call.argumentsJson);
    if (arguments is Map && arguments['slug'] is String) {
      return arguments['slug']! as String;
    }
  } on FormatException {
    // Fall back to the tool-call identity for malformed historical input.
  }

  return call.stableId;
}

ToolSamplingResult evaluateCloudToolSampling(
  ChatCompletionsCodec codec,
  Iterable<ServerResolvedTool> tools, {
  required ToolSamplingPolicy policy,
  required bool modelSupportsStrict,
}) => codec.evaluateTools(
  tools: [
    for (final tool in tools)
      ToolDefinition(
        name: tool.spec.name,
        description: tool.spec.description,
        inputSchema: tool.spec.inputJsonSchema,
      ),
  ],
  policy: policy,
  modelSupportsStrict: modelSupportsStrict,
);

Uri providerRequestUri(String providerId, Uri baseUri) {
  final endpoint = switch (providerId) {
    'openai-codex' => 'responses',
    'anthropic' => 'messages',
    _ => 'chat/completions',
  };
  final path = baseUri.path.replaceFirst(RegExp(r'/$'), '');

  return baseUri.replace(path: '$path/$endpoint', query: null);
}

List<ServerToolRequest> _toolRequests(
  Map<String, dynamic>? raw, {
  String? languageCode,
}) {
  final choices = raw?['choices'];
  if (choices is! List || choices.isEmpty || choices.first is! Map) {
    return const [];
  }
  final message = (choices.first as Map)['message'];
  final calls = message is Map ? message['tool_calls'] : null;
  if (calls is! List) return const [];

  return calls
      .map((value) {
        if (value is! Map ||
            value['id'] is! String ||
            value['function'] is! Map) {
          throw const FormatException('Invalid provider tool call.');
        }
        final function = value['function']! as Map;
        final arguments = jsonDecode('${function['arguments'] ?? '{}'}');
        if (function['name'] is! String || arguments is! Map<String, dynamic>) {
          throw const FormatException('Invalid provider tool call.');
        }

        return ServerToolRequest(
          id: value['id']! as String,
          name: function['name']! as String,
          arguments: arguments,
          languageCode: languageCode,
        );
      })
      .toList(growable: false);
}

Map<String, dynamic> _assistantToolMessage(Map<String, dynamic>? raw) {
  final message = ((raw!['choices'] as List).first as Map)['message'] as Map;

  return Map<String, dynamic>.from(message);
}

Stream<List<int>> _closeClientAfter(
  Stream<List<int>> body,
  HttpClient client,
  Completer<void> transportDone,
) async* {
  try {
    yield* body;
  } finally {
    client.close(force: true);
    if (!transportDone.isCompleted) transportDone.complete();
  }
}

Future<void> _first(Future<void>? first, Future<void> second) =>
    first == null ? second : Future.any([first, second]);

Future<void> _closeOnAbort(
  HttpClient client,
  Session session,
  int turnId,
  Future<void>? leaseLost,
  Completer<void> transportDone,
) async {
  final cancellation = _waitForCancellation(session, turnId);
  final winner = await Future.any([
    transportDone.future.then((_) => _AbortSource.transportDone),
    cancellation.then((_) => _AbortSource.durableCancellation),
    ?leaseLost?.then((_) => _AbortSource.leaseLost),
  ]);
  if (transportDone.isCompleted) return;
  session.log(
    'Force-closing provider transport after abort: turn=$turnId, '
    'source=${switch (winner) {
      _AbortSource.durableCancellation => 'durable-cancellation',
      _AbortSource.leaseLost => 'lease-lost',
      _AbortSource.transportDone => 'transport-completed',
    }}.',
    level: LogLevel.info,
  );
  client.close(force: true);
}

enum _AbortSource { transportDone, durableCancellation, leaseLost }

Future<void> _waitForCancellation(Session session, int turnId) async {
  while (!await const DatabaseConversationCancellationProbe().isCancelled(
    session,
    turnId,
  )) {
    await Future<void>.delayed(const Duration(seconds: 1));
  }
}

AgentCompactionRangeSelection selectConversationCompactionRange(
  List<ConversationMessage> messages, {
  Map<int, List<ConversationToolCall>> toolCallsByMessageId = const {},
  int? limitContext,
  int? limitOutput,
  int? reserveTokens,
  int? keepRecentTokens,
}) => selectAgentCompactionRange(
  AgentContextSnapshot(
    messages
        .map(
          (message) => _messageSnapshot(
            message,
            toolCalls: toolCallsByMessageId[message.id] ?? const [],
          ),
        )
        .toList(),
  ),
  limitContext: limitContext,
  limitOutput: limitOutput,
  reserveTokens: reserveTokens,
  keepRecentTokens: keepRecentTokens,
);
String? conversationPromptCheckpointTranscriptId({
  required Iterable<ConversationMessage> messages,
  required String? activeCheckpointStableId,
}) {
  if (activeCheckpointStableId == null) return null;
  for (final message in messages) {
    if (message.stableId == activeCheckpointStableId) return '${message.id}';
  }

  return null;
}

AgentTranscriptMessageSnapshot _messageSnapshot(
  ConversationMessage message, {
  List<ConversationToolCall> toolCalls = const [],
}) {
  final metadata = switch (message.metadataJson) {
    final String source => _jsonObject(source),
    null => const <String, dynamic>{},
  };

  return AgentTranscriptMessageSnapshot(
    id: '${message.id}',
    role: switch (message.role) {
      'user' => AgentTranscriptRole.user,
      'system' => AgentTranscriptRole.system,
      _ => AgentTranscriptRole.model,
    },
    kind: message.kind == 'text'
        ? AgentTranscriptKind.text
        : AgentTranscriptKind.system,
    status: switch (message.status) {
      'sent' => AgentTranscriptStatus.sent,
      'sending' || 'queued' => AgentTranscriptStatus.sending,
      'unfinished' => AgentTranscriptStatus.unfinished,
      _ => AgentTranscriptStatus.error,
    },
    textCharacterCount: message.content.length,
    toolCalls: [
      for (final call in toolCalls)
        AgentTranscriptToolCallSnapshot(
          id: call.stableId,
          lifecycle: switch (call.status) {
            'pending' ||
            'running' ||
            'needsConfirmation' ||
            'approved' ||
            'granted' ||
            'awaitingSubAgents' => AgentToolCallLifecycle.pending,
            'success' => AgentToolCallLifecycle.success,
            'skippedByUser' => AgentToolCallLifecycle.skippedByUser,
            'stoppedByUser' ||
            'cancelled' => AgentToolCallLifecycle.stoppedByUser,
            _ => AgentToolCallLifecycle.failed,
          },
          argumentCharacterCount: call.argumentsJson.length,
          resultCharacterCount: call.resultJson?.length ?? 0,
        ),
    ],
    latestCumulativeTokenCount: null,
    isCompactionSummary: metadata['isCompactionSummary'] == true,
    compactedThroughMessageId: switch (message.compactedThroughMessageId) {
      final int id => '$id',
      null => null,
    },
    excludedMessageIds: switch (metadata['compactedMessageIds']) {
      final List<dynamic> ids => ids.map((id) => '$id').toList(),
      _ => const [],
    },
  );
}

final class const ConversationEngineConfigurationException(final String code)
    implements Exception;

Map<String, dynamic> _jsonObject(String source) {
  final value = jsonDecode(source);
  if (value is! Map<String, dynamic>) {
    throw const ConversationEngineConfigurationException('resource_data');
  }

  return value;
}

class const _ProviderConfig({
  required final WorkspaceModelConnection connection,
  required final int? providerGrantId,
  required final List<int> additionalProviderGrantIds,
  required final String providerId,
  required final String modelId,
  required final bool providerSupportsStrictToolSampling,
  required final bool modelSupportsStrictToolSampling,
  required final StrictToolSamplingProfile? strictToolSamplingProfile,
  required final ToolSamplingPolicy toolSamplingPolicy,
  required final Uri uri,
  required final InternetAddress address,
  required final Map<String, String> headers,
  final ReasoningConfiguration? reasoningConfiguration,
  final int? limitContext,
  final int? limitOutput,
  final int? reserveTokens,
  final int? keepRecentTokens,
});

List<ReasoningOption> _reasoningOptions(
  String? value,
  bool supportsReasoning,
) {
  if (value == null) {
    return supportsReasoning ? const [ReasoningOption.toggle()] : const [];
  }

  try {
    final decoded = jsonDecode(value);
    if (decoded is! List) {
      return supportsReasoning ? const [ReasoningOption.toggle()] : const [];
    }
    final options = [
      for (final item in decoded) ?ReasoningOption.fromJson(item),
    ];

    return options.isEmpty && supportsReasoning
        ? const [ReasoningOption.toggle()]
        : options;
  } on FormatException {
    return supportsReasoning ? const [ReasoningOption.toggle()] : const [];
  }
}

Map<String, dynamic> reasoningRequestBody(
  String providerId,
  ReasoningConfiguration? configuration,
) {
  if (configuration == null) return const {};

  if (providerId == 'openrouter') {
    if (configuration.enabled == false) {
      return const {
        'reasoning': {'enabled': false},
      };
    }
    if (configuration.effort == null && configuration.budgetTokens == null) {
      return const {};
    }

    return {
      'reasoning': {
        'effort': ?configuration.effort,
        'max_tokens': ?configuration.budgetTokens,
      },
    };
  }

  if (providerId == 'anthropic') {
    if (configuration.enabled == false) {
      return const {
        'thinking': {'type': 'disabled'},
      };
    }
    if (configuration.effort == null && configuration.budgetTokens == null) {
      return const {};
    }

    return {
      'thinking': configuration.budgetTokens == null
          ? null
          : {
              'type': 'enabled',
              'budget_tokens': configuration.budgetTokens,
            },
      'output_config': configuration.effort == null
          ? null
          : {'effort': configuration.effort},
    }..removeWhere((key, value) => value == null);
  }

  if (providerId == 'openai' || providerId == 'openai-codex') {
    return OpenAICompatReasoningOptions(
      reasoningEffort: configuration.effort,
    ).toReasoningBody(enabled: configuration.enabled != false);
  }

  return const {};
}
