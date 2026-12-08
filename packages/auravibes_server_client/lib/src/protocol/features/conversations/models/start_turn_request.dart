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
import 'package:auravibes_server_client/src/protocol/protocol.dart'
    as _isctvzjc;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class StartTurnRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  StartTurnRequest._({
    required this.workspaceId,
    required this.requestId,
    required this.conversationId,
    required this.expectedConversationRevision,
    required this.clientMessageId,
    required this.content,
    required this.attachmentIds,
    this.modelSelectionId,
    this.agentId,
    this.a2uiSupportedComponents,
    this.languageCode,
  });

  factory StartTurnRequest({
    required int workspaceId,
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
    required String clientMessageId,
    required String content,
    required List<String> attachmentIds,
    String? modelSelectionId,
    String? agentId,
    List<String>? a2uiSupportedComponents,
    String? languageCode,
  }) = _StartTurnRequestImpl;

  factory StartTurnRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return StartTurnRequest(
      workspaceId: jsonSerialization['workspaceId'] as int,
      requestId: jsonSerialization['requestId'] as String,
      conversationId: jsonSerialization['conversationId'] as String,
      expectedConversationRevision:
          jsonSerialization['expectedConversationRevision'] as int,
      clientMessageId: jsonSerialization['clientMessageId'] as String,
      content: jsonSerialization['content'] as String,
      attachmentIds: _isctvzjc.Protocol().deserialize<List<String>>(
        jsonSerialization['attachmentIds'],
      ),
      modelSelectionId: jsonSerialization['modelSelectionId'] as String?,
      agentId: jsonSerialization['agentId'] as String?,
      a2uiSupportedComponents:
          jsonSerialization['a2uiSupportedComponents'] == null
          ? null
          : _isctvzjc.Protocol().deserialize<List<String>>(
              jsonSerialization['a2uiSupportedComponents'],
            ),
      languageCode: jsonSerialization['languageCode'] as String?,
    );
  }

  int workspaceId;

  String requestId;

  String conversationId;

  int expectedConversationRevision;

  String clientMessageId;

  String content;

  List<String> attachmentIds;

  String? modelSelectionId;

  String? agentId;

  List<String>? a2uiSupportedComponents;

  String? languageCode;

  /// Returns a shallow copy of this [StartTurnRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  StartTurnRequest copyWith({
    int? workspaceId,
    String? requestId,
    String? conversationId,
    int? expectedConversationRevision,
    String? clientMessageId,
    String? content,
    List<String>? attachmentIds,
    String? modelSelectionId,
    String? agentId,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
    String? languageCode,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StartTurnRequest',
      'workspaceId': workspaceId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedConversationRevision': expectedConversationRevision,
      'clientMessageId': clientMessageId,
      'content': content,
      'attachmentIds': attachmentIds.toJson(),
      if (modelSelectionId != null) 'modelSelectionId': modelSelectionId,
      if (agentId != null) 'agentId': agentId,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
      if (languageCode != null) 'languageCode': languageCode,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StartTurnRequest',
      'workspaceId': workspaceId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedConversationRevision': expectedConversationRevision,
      'clientMessageId': clientMessageId,
      'content': content,
      'attachmentIds': attachmentIds.toJson(),
      if (modelSelectionId != null) 'modelSelectionId': modelSelectionId,
      if (agentId != null) 'agentId': agentId,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
      if (languageCode != null) 'languageCode': languageCode,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _StartTurnRequestImpl extends StartTurnRequest {
  _StartTurnRequestImpl({
    required int workspaceId,
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
    required String clientMessageId,
    required String content,
    required List<String> attachmentIds,
    String? modelSelectionId,
    String? agentId,
    List<String>? a2uiSupportedComponents,
    String? languageCode,
  }) : super._(
         workspaceId: workspaceId,
         requestId: requestId,
         conversationId: conversationId,
         expectedConversationRevision: expectedConversationRevision,
         clientMessageId: clientMessageId,
         content: content,
         attachmentIds: attachmentIds,
         modelSelectionId: modelSelectionId,
         agentId: agentId,
         a2uiSupportedComponents: a2uiSupportedComponents,
         languageCode: languageCode,
       );

  /// Returns a shallow copy of this [StartTurnRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  StartTurnRequest copyWith({
    int? workspaceId,
    String? requestId,
    String? conversationId,
    int? expectedConversationRevision,
    String? clientMessageId,
    String? content,
    List<String>? attachmentIds,
    Object? modelSelectionId = _Undefined,
    Object? agentId = _Undefined,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
    Object? languageCode = _Undefined,
  }) {
    return StartTurnRequest(
      workspaceId: workspaceId ?? this.workspaceId,
      requestId: requestId ?? this.requestId,
      conversationId: conversationId ?? this.conversationId,
      expectedConversationRevision:
          expectedConversationRevision ?? this.expectedConversationRevision,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      content: content ?? this.content,
      attachmentIds:
          attachmentIds ?? this.attachmentIds.map((e0) => e0).toList(),
      modelSelectionId: modelSelectionId is String?
          ? modelSelectionId
          : this.modelSelectionId,
      agentId: agentId is String? ? agentId : this.agentId,
      a2uiSupportedComponents: a2uiSupportedComponents is _isc.UndefinedSentinel
          ? this.a2uiSupportedComponents?.map((e0) => e0).toList()
          : a2uiSupportedComponents,
      languageCode: languageCode is String? ? languageCode : this.languageCode,
    );
  }
}
