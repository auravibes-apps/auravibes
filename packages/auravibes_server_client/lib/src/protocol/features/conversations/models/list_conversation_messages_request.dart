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

abstract class ListConversationMessagesRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ListConversationMessagesRequest._({
    required this.workspaceId,
    required this.conversationId,
    required this.limit,
    this.messageId,
    this.a2uiSupportedComponents,
  });

  factory ListConversationMessagesRequest({
    required int workspaceId,
    required String conversationId,
    required int limit,
    String? messageId,
    List<String>? a2uiSupportedComponents,
  }) = _ListConversationMessagesRequestImpl;

  factory ListConversationMessagesRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ListConversationMessagesRequest(
      workspaceId: jsonSerialization['workspaceId'] as int,
      conversationId: jsonSerialization['conversationId'] as String,
      limit: jsonSerialization['limit'] as int,
      messageId: jsonSerialization['messageId'] as String?,
      a2uiSupportedComponents:
          jsonSerialization['a2uiSupportedComponents'] == null
          ? null
          : _isctvzjc.Protocol().deserialize<List<String>>(
              jsonSerialization['a2uiSupportedComponents'],
            ),
    );
  }

  int workspaceId;

  String conversationId;

  int limit;

  String? messageId;

  List<String>? a2uiSupportedComponents;

  /// Returns a shallow copy of this [ListConversationMessagesRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ListConversationMessagesRequest copyWith({
    int? workspaceId,
    String? conversationId,
    int? limit,
    String? messageId,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListConversationMessagesRequest',
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      'limit': limit,
      if (messageId != null) 'messageId': messageId,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListConversationMessagesRequest',
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      'limit': limit,
      if (messageId != null) 'messageId': messageId,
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

class _ListConversationMessagesRequestImpl
    extends ListConversationMessagesRequest {
  _ListConversationMessagesRequestImpl({
    required int workspaceId,
    required String conversationId,
    required int limit,
    String? messageId,
    List<String>? a2uiSupportedComponents,
  }) : super._(
         workspaceId: workspaceId,
         conversationId: conversationId,
         limit: limit,
         messageId: messageId,
         a2uiSupportedComponents: a2uiSupportedComponents,
       );

  /// Returns a shallow copy of this [ListConversationMessagesRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ListConversationMessagesRequest copyWith({
    int? workspaceId,
    String? conversationId,
    int? limit,
    Object? messageId = _Undefined,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
  }) {
    return ListConversationMessagesRequest(
      workspaceId: workspaceId ?? this.workspaceId,
      conversationId: conversationId ?? this.conversationId,
      limit: limit ?? this.limit,
      messageId: messageId is String? ? messageId : this.messageId,
      a2uiSupportedComponents: a2uiSupportedComponents is _isc.UndefinedSentinel
          ? this.a2uiSupportedComponents?.map((e0) => e0).toList()
          : a2uiSupportedComponents,
    );
  }
}
