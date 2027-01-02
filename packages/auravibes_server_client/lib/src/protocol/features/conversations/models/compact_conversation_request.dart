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

abstract class CompactConversationRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CompactConversationRequest._({
    required this.workspaceId,
    this.providerGrantId,
    required this.requestId,
    required this.conversationId,
    required this.expectedConversationRevision,
  });

  factory CompactConversationRequest({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
  }) = _CompactConversationRequestImpl;

  factory CompactConversationRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return CompactConversationRequest(
      workspaceId: jsonSerialization['workspaceId'] as int,
      providerGrantId: jsonSerialization['providerGrantId'] as int?,
      requestId: jsonSerialization['requestId'] as String,
      conversationId: jsonSerialization['conversationId'] as String,
      expectedConversationRevision:
          jsonSerialization['expectedConversationRevision'] as int,
    );
  }

  int workspaceId;

  int? providerGrantId;

  String requestId;

  String conversationId;

  int expectedConversationRevision;

  /// Returns a shallow copy of this [CompactConversationRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CompactConversationRequest copyWith({
    int? workspaceId,
    int? providerGrantId,
    String? requestId,
    String? conversationId,
    int? expectedConversationRevision,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CompactConversationRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedConversationRevision': expectedConversationRevision,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CompactConversationRequest',
      'workspaceId': workspaceId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'requestId': requestId,
      'conversationId': conversationId,
      'expectedConversationRevision': expectedConversationRevision,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CompactConversationRequestImpl extends CompactConversationRequest {
  _CompactConversationRequestImpl({
    required int workspaceId,
    int? providerGrantId,
    required String requestId,
    required String conversationId,
    required int expectedConversationRevision,
  }) : super._(
         workspaceId: workspaceId,
         providerGrantId: providerGrantId,
         requestId: requestId,
         conversationId: conversationId,
         expectedConversationRevision: expectedConversationRevision,
       );

  /// Returns a shallow copy of this [CompactConversationRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CompactConversationRequest copyWith({
    int? workspaceId,
    Object? providerGrantId = _Undefined,
    String? requestId,
    String? conversationId,
    int? expectedConversationRevision,
  }) {
    return CompactConversationRequest(
      workspaceId: workspaceId ?? this.workspaceId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      requestId: requestId ?? this.requestId,
      conversationId: conversationId ?? this.conversationId,
      expectedConversationRevision:
          expectedConversationRevision ?? this.expectedConversationRevision,
    );
  }
}
