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

abstract class QueueConversationMessageRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  QueueConversationMessageRequest._({
    required this.workspaceId,
    this.providerGrantId,
    required this.requestId,
    required this.conversationId,
    required this.expectedProjectionRevision,
    required this.clientMessageId,
    required this.content,
    required this.attachmentIds,
    this.metadataJson,
    this.languageCode,
    this.a2uiSupportedComponents,
  });

  factory QueueConversationMessageRequest({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    required String clientMessageId,
    required String content,
    required List<String> attachmentIds,
    String? metadataJson,
    String? languageCode,
    List<String>? a2uiSupportedComponents,
  }) = _QueueConversationMessageRequestImpl;

  factory QueueConversationMessageRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return QueueConversationMessageRequest(
      workspaceId: jsonSerialization['workspaceId'] as int,
      providerGrantId: jsonSerialization['providerGrantId'] as int?,
      requestId: jsonSerialization['requestId'] as String,
      conversationId: jsonSerialization['conversationId'] as String,
      expectedProjectionRevision:
          jsonSerialization['expectedProjectionRevision'] as int,
      clientMessageId: jsonSerialization['clientMessageId'] as String,
      content: jsonSerialization['content'] as String,
      attachmentIds: _isctvzjc.Protocol().deserialize<List<String>>(
        jsonSerialization['attachmentIds'],
      ),
      metadataJson: jsonSerialization['metadataJson'] as String?,
      languageCode: jsonSerialization['languageCode'] as String?,
      a2uiSupportedComponents:
          jsonSerialization['a2uiSupportedComponents'] == null
          ? null
          : _isctvzjc.Protocol().deserialize<List<String>>(
              jsonSerialization['a2uiSupportedComponents'],
            ),
    );
  }

  int workspaceId;

  int? providerGrantId;

  String requestId;

  String conversationId;

  int expectedProjectionRevision;

  String clientMessageId;

  String content;

  List<String> attachmentIds;

  String? metadataJson;

  String? languageCode;

  List<String>? a2uiSupportedComponents;

  /// Returns a shallow copy of this [QueueConversationMessageRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QueueConversationMessageRequest copyWith({
    int? workspaceId,
    int? providerGrantId,
    String? requestId,
    String? conversationId,
    int? expectedProjectionRevision,
    String? clientMessageId,
    String? content,
    List<String>? attachmentIds,
    String? metadataJson,
    String? languageCode,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QueueConversationMessageRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedProjectionRevision': expectedProjectionRevision,
      'clientMessageId': clientMessageId,
      'content': content,
      'attachmentIds': attachmentIds.toJson(),
      if (metadataJson != null) 'metadataJson': metadataJson,
      if (languageCode != null) 'languageCode': languageCode,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QueueConversationMessageRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedProjectionRevision': expectedProjectionRevision,
      'clientMessageId': clientMessageId,
      'content': content,
      'attachmentIds': attachmentIds.toJson(),
      if (metadataJson != null) 'metadataJson': metadataJson,
      if (languageCode != null) 'languageCode': languageCode,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _QueueConversationMessageRequestImpl
    extends QueueConversationMessageRequest {
  _QueueConversationMessageRequestImpl({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    required String clientMessageId,
    required String content,
    required List<String> attachmentIds,
    String? metadataJson,
    String? languageCode,
    List<String>? a2uiSupportedComponents,
  }) : super._(
         workspaceId: workspaceId,
         providerGrantId: providerGrantId,
         requestId: requestId,
         conversationId: conversationId,
         expectedProjectionRevision: expectedProjectionRevision,
         clientMessageId: clientMessageId,
         content: content,
         attachmentIds: attachmentIds,
         metadataJson: metadataJson,
         languageCode: languageCode,
         a2uiSupportedComponents: a2uiSupportedComponents,
       );

  /// Returns a shallow copy of this [QueueConversationMessageRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QueueConversationMessageRequest copyWith({
    int? workspaceId,
    Object? providerGrantId = _Undefined,
    String? requestId,
    String? conversationId,
    int? expectedProjectionRevision,
    String? clientMessageId,
    String? content,
    List<String>? attachmentIds,
    Object? metadataJson = _Undefined,
    Object? languageCode = _Undefined,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
  }) {
    return QueueConversationMessageRequest(
      workspaceId: workspaceId ?? this.workspaceId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      requestId: requestId ?? this.requestId,
      conversationId: conversationId ?? this.conversationId,
      expectedProjectionRevision:
          expectedProjectionRevision ?? this.expectedProjectionRevision,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      content: content ?? this.content,
      attachmentIds:
          attachmentIds ?? this.attachmentIds.map((e0) => e0).toList(),
      metadataJson: metadataJson is String? ? metadataJson : this.metadataJson,
      languageCode: languageCode is String? ? languageCode : this.languageCode,
      a2uiSupportedComponents: a2uiSupportedComponents is _isc.UndefinedSentinel
          ? this.a2uiSupportedComponents?.map((e0) => e0).toList()
          : a2uiSupportedComponents,
    );
  }
}
