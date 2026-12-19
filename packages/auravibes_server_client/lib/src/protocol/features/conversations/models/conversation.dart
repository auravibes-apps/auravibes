/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class Conversation
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Conversation._({
    this.id,
    required this.workspaceId,
    required this.stableId,
    this.title,
    required this.isPinned,
    String? toolAccessMode,
    this.modelId,
    this.agentId,
    this.reasoningConfigJson,
    this.taskBrief,
    this.parentConversationStableId,
    required this.revision,
    int? projectionRevision,
    int? eventSequence,
    String? executionState,
    this.activeExecutionId,
    this.activeCompactionCheckpointId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.forkSourceConversationId,
    this.forkSourceTitle,
    this.forkThroughMessageId,
    this.forkMaterializedAt,
  }) : toolAccessMode = toolAccessMode ?? 'default',
       projectionRevision = projectionRevision ?? 1,
       eventSequence = eventSequence ?? 0,
       executionState = executionState ?? 'idle';

  factory Conversation({
    int? id,
    required int workspaceId,
    required String stableId,
    String? title,
    required bool isPinned,
    String? toolAccessMode,
    String? modelId,
    String? agentId,
    String? reasoningConfigJson,
    String? taskBrief,
    String? parentConversationStableId,
    required int revision,
    int? projectionRevision,
    int? eventSequence,
    String? executionState,
    int? activeExecutionId,
    String? activeCompactionCheckpointId,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? deletedAt,
    String? forkSourceConversationId,
    String? forkSourceTitle,
    String? forkThroughMessageId,
    DateTime? forkMaterializedAt,
  }) = _ConversationImpl;

  factory Conversation.fromJson(Map<String, dynamic> jsonSerialization) {
    return Conversation(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      stableId: jsonSerialization['stableId'] as String,
      title: jsonSerialization['title'] as String?,
      isPinned: _isc.BoolJsonExtension.fromJson(jsonSerialization['isPinned']),
      toolAccessMode: jsonSerialization['toolAccessMode'] as String?,
      modelId: jsonSerialization['modelId'] as String?,
      agentId: jsonSerialization['agentId'] as String?,
      reasoningConfigJson: jsonSerialization['reasoningConfigJson'] as String?,
      taskBrief: jsonSerialization['taskBrief'] as String?,
      parentConversationStableId:
          jsonSerialization['parentConversationStableId'] as String?,
      revision: jsonSerialization['revision'] as int,
      projectionRevision: jsonSerialization['projectionRevision'] as int?,
      eventSequence: jsonSerialization['eventSequence'] as int?,
      executionState: jsonSerialization['executionState'] as String?,
      activeExecutionId: jsonSerialization['activeExecutionId'] as int?,
      activeCompactionCheckpointId:
          jsonSerialization['activeCompactionCheckpointId'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
      forkSourceConversationId:
          jsonSerialization['forkSourceConversationId'] as String?,
      forkSourceTitle: jsonSerialization['forkSourceTitle'] as String?,
      forkThroughMessageId:
          jsonSerialization['forkThroughMessageId'] as String?,
      forkMaterializedAt: jsonSerialization['forkMaterializedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['forkMaterializedAt'],
            ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int workspaceId;

  String stableId;

  String? title;

  bool isPinned;

  String toolAccessMode;

  String? modelId;

  String? agentId;

  String? reasoningConfigJson;

  String? taskBrief;

  String? parentConversationStableId;

  int revision;

  int projectionRevision;

  int eventSequence;

  String executionState;

  int? activeExecutionId;

  String? activeCompactionCheckpointId;

  DateTime createdAt;

  DateTime updatedAt;

  DateTime? deletedAt;

  String? forkSourceConversationId;

  String? forkSourceTitle;

  String? forkThroughMessageId;

  DateTime? forkMaterializedAt;

  /// Returns a shallow copy of this [Conversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Conversation copyWith({
    int? id,
    int? workspaceId,
    String? stableId,
    String? title,
    bool? isPinned,
    String? toolAccessMode,
    String? modelId,
    String? agentId,
    String? reasoningConfigJson,
    String? taskBrief,
    String? parentConversationStableId,
    int? revision,
    int? projectionRevision,
    int? eventSequence,
    String? executionState,
    int? activeExecutionId,
    String? activeCompactionCheckpointId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt = const _isc.$UndefinedDateTime(),
    String? forkSourceConversationId,
    String? forkSourceTitle,
    String? forkThroughMessageId,
    DateTime? forkMaterializedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Conversation',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'stableId': stableId,
      if (title != null) 'title': title,
      'isPinned': isPinned,
      'toolAccessMode': toolAccessMode,
      if (modelId != null) 'modelId': modelId,
      if (agentId != null) 'agentId': agentId,
      if (reasoningConfigJson != null)
        'reasoningConfigJson': reasoningConfigJson,
      if (taskBrief != null) 'taskBrief': taskBrief,
      if (parentConversationStableId != null)
        'parentConversationStableId': parentConversationStableId,
      'revision': revision,
      'projectionRevision': projectionRevision,
      'eventSequence': eventSequence,
      'executionState': executionState,
      if (activeExecutionId != null) 'activeExecutionId': activeExecutionId,
      if (activeCompactionCheckpointId != null)
        'activeCompactionCheckpointId': activeCompactionCheckpointId,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (forkSourceConversationId != null)
        'forkSourceConversationId': forkSourceConversationId,
      if (forkSourceTitle != null) 'forkSourceTitle': forkSourceTitle,
      if (forkThroughMessageId != null)
        'forkThroughMessageId': forkThroughMessageId,
      if (forkMaterializedAt != null)
        'forkMaterializedAt': forkMaterializedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Conversation',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'stableId': stableId,
      if (title != null) 'title': title,
      'isPinned': isPinned,
      'toolAccessMode': toolAccessMode,
      if (modelId != null) 'modelId': modelId,
      if (agentId != null) 'agentId': agentId,
      if (reasoningConfigJson != null)
        'reasoningConfigJson': reasoningConfigJson,
      if (taskBrief != null) 'taskBrief': taskBrief,
      if (parentConversationStableId != null)
        'parentConversationStableId': parentConversationStableId,
      'revision': revision,
      'projectionRevision': projectionRevision,
      'eventSequence': eventSequence,
      'executionState': executionState,
      if (activeExecutionId != null) 'activeExecutionId': activeExecutionId,
      if (activeCompactionCheckpointId != null)
        'activeCompactionCheckpointId': activeCompactionCheckpointId,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (forkSourceConversationId != null)
        'forkSourceConversationId': forkSourceConversationId,
      if (forkSourceTitle != null) 'forkSourceTitle': forkSourceTitle,
      if (forkThroughMessageId != null)
        'forkThroughMessageId': forkThroughMessageId,
      if (forkMaterializedAt != null)
        'forkMaterializedAt': forkMaterializedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationImpl extends Conversation {
  _ConversationImpl({
    int? id,
    required int workspaceId,
    required String stableId,
    String? title,
    required bool isPinned,
    String? toolAccessMode,
    String? modelId,
    String? agentId,
    String? reasoningConfigJson,
    String? taskBrief,
    String? parentConversationStableId,
    required int revision,
    int? projectionRevision,
    int? eventSequence,
    String? executionState,
    int? activeExecutionId,
    String? activeCompactionCheckpointId,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? deletedAt,
    String? forkSourceConversationId,
    String? forkSourceTitle,
    String? forkThroughMessageId,
    DateTime? forkMaterializedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         stableId: stableId,
         title: title,
         isPinned: isPinned,
         toolAccessMode: toolAccessMode,
         modelId: modelId,
         agentId: agentId,
         reasoningConfigJson: reasoningConfigJson,
         taskBrief: taskBrief,
         parentConversationStableId: parentConversationStableId,
         revision: revision,
         projectionRevision: projectionRevision,
         eventSequence: eventSequence,
         executionState: executionState,
         activeExecutionId: activeExecutionId,
         activeCompactionCheckpointId: activeCompactionCheckpointId,
         createdAt: createdAt,
         updatedAt: updatedAt,
         deletedAt: deletedAt,
         forkSourceConversationId: forkSourceConversationId,
         forkSourceTitle: forkSourceTitle,
         forkThroughMessageId: forkThroughMessageId,
         forkMaterializedAt: forkMaterializedAt,
       );

  /// Returns a shallow copy of this [Conversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Conversation copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? stableId,
    Object? title = _Undefined,
    bool? isPinned,
    String? toolAccessMode,
    Object? modelId = _Undefined,
    Object? agentId = _Undefined,
    Object? reasoningConfigJson = _Undefined,
    Object? taskBrief = _Undefined,
    Object? parentConversationStableId = _Undefined,
    int? revision,
    int? projectionRevision,
    int? eventSequence,
    String? executionState,
    Object? activeExecutionId = _Undefined,
    Object? activeCompactionCheckpointId = _Undefined,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt = const _isc.$UndefinedDateTime(),
    Object? forkSourceConversationId = _Undefined,
    Object? forkSourceTitle = _Undefined,
    Object? forkThroughMessageId = _Undefined,
    DateTime? forkMaterializedAt = const _isc.$UndefinedDateTime(),
  }) {
    return Conversation(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      stableId: stableId ?? this.stableId,
      title: title is String? ? title : this.title,
      isPinned: isPinned ?? this.isPinned,
      toolAccessMode: toolAccessMode ?? this.toolAccessMode,
      modelId: modelId is String? ? modelId : this.modelId,
      agentId: agentId is String? ? agentId : this.agentId,
      reasoningConfigJson: reasoningConfigJson is String?
          ? reasoningConfigJson
          : this.reasoningConfigJson,
      taskBrief: taskBrief is String? ? taskBrief : this.taskBrief,
      parentConversationStableId: parentConversationStableId is String?
          ? parentConversationStableId
          : this.parentConversationStableId,
      revision: revision ?? this.revision,
      projectionRevision: projectionRevision ?? this.projectionRevision,
      eventSequence: eventSequence ?? this.eventSequence,
      executionState: executionState ?? this.executionState,
      activeExecutionId: activeExecutionId is int?
          ? activeExecutionId
          : this.activeExecutionId,
      activeCompactionCheckpointId: activeCompactionCheckpointId is String?
          ? activeCompactionCheckpointId
          : this.activeCompactionCheckpointId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt is _isc.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
      forkSourceConversationId: forkSourceConversationId is String?
          ? forkSourceConversationId
          : this.forkSourceConversationId,
      forkSourceTitle: forkSourceTitle is String?
          ? forkSourceTitle
          : this.forkSourceTitle,
      forkThroughMessageId: forkThroughMessageId is String?
          ? forkThroughMessageId
          : this.forkThroughMessageId,
      forkMaterializedAt: forkMaterializedAt is _isc.UndefinedSentinel
          ? this.forkMaterializedAt
          : forkMaterializedAt,
    );
  }
}
