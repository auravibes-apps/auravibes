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

abstract class ContinueConversationRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ContinueConversationRequest._({
    required this.workspaceId,
    this.providerGrantId,
    required this.requestId,
    required this.conversationId,
    required this.expectedProjectionRevision,
    this.a2uiSupportedComponents,
    this.languageCode,
  });

  factory ContinueConversationRequest({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    List<String>? a2uiSupportedComponents,
    String? languageCode,
  }) = _ContinueConversationRequestImpl;

  factory ContinueConversationRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ContinueConversationRequest(
      workspaceId: jsonSerialization['workspaceId'] as int,
      providerGrantId: jsonSerialization['providerGrantId'] as int?,
      requestId: jsonSerialization['requestId'] as String,
      conversationId: jsonSerialization['conversationId'] as String,
      expectedProjectionRevision:
          jsonSerialization['expectedProjectionRevision'] as int,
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

  int? providerGrantId;

  String requestId;

  String conversationId;

  int expectedProjectionRevision;

  List<String>? a2uiSupportedComponents;

  String? languageCode;

  /// Returns a shallow copy of this [ContinueConversationRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ContinueConversationRequest copyWith({
    int? workspaceId,
    int? providerGrantId,
    String? requestId,
    String? conversationId,
    int? expectedProjectionRevision,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
    String? languageCode,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ContinueConversationRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedProjectionRevision': expectedProjectionRevision,
      if (a2uiSupportedComponents != null)
        'a2uiSupportedComponents': a2uiSupportedComponents?.toJson(),
      if (languageCode != null) 'languageCode': languageCode,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ContinueConversationRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedProjectionRevision': expectedProjectionRevision,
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

class _ContinueConversationRequestImpl extends ContinueConversationRequest {
  _ContinueConversationRequestImpl({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedProjectionRevision,
    List<String>? a2uiSupportedComponents,
    String? languageCode,
  }) : super._(
         workspaceId: workspaceId,
         providerGrantId: providerGrantId,
         requestId: requestId,
         conversationId: conversationId,
         expectedProjectionRevision: expectedProjectionRevision,
         a2uiSupportedComponents: a2uiSupportedComponents,
         languageCode: languageCode,
       );

  /// Returns a shallow copy of this [ContinueConversationRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ContinueConversationRequest copyWith({
    int? workspaceId,
    Object? providerGrantId = _Undefined,
    String? requestId,
    String? conversationId,
    int? expectedProjectionRevision,
    List<String>? a2uiSupportedComponents = const _isc.$UndefinedList<String>(),
    Object? languageCode = _Undefined,
  }) {
    return ContinueConversationRequest(
      workspaceId: workspaceId ?? this.workspaceId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      requestId: requestId ?? this.requestId,
      conversationId: conversationId ?? this.conversationId,
      expectedProjectionRevision:
          expectedProjectionRevision ?? this.expectedProjectionRevision,
      a2uiSupportedComponents: a2uiSupportedComponents is _isc.UndefinedSentinel
          ? this.a2uiSupportedComponents?.map((e0) => e0).toList()
          : a2uiSupportedComponents,
      languageCode: languageCode is String? ? languageCode : this.languageCode,
    );
  }
}
