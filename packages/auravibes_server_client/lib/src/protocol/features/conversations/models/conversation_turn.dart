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

abstract class ConversationTurn
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ConversationTurn._({
    this.id,
    required this.workspaceId,
    required this.conversationId,
    this.providerGrantId,
    bool? sharingConsentRequired,
    this.additionalProviderGrantIds,
    bool? additionalSharingConsentRequired,
    required this.requestId,
    required this.requestHash,
    required this.initiatorUserId,
    this.userMessageId,
    this.assistantMessageId,
    required this.status,
    required this.revision,
    required this.acceptedSequence,
    this.cancellationRequestedAt,
    this.terminalAt,
    required this.createdAt,
    required this.updatedAt,
  }) : sharingConsentRequired = sharingConsentRequired ?? false,
       additionalSharingConsentRequired =
           additionalSharingConsentRequired ?? false;

  factory ConversationTurn({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    List<int>? additionalProviderGrantIds,
    bool? additionalSharingConsentRequired,
    required String requestId,
    required String requestHash,
    required String initiatorUserId,
    int? userMessageId,
    int? assistantMessageId,
    required String status,
    required int revision,
    required int acceptedSequence,
    DateTime? cancellationRequestedAt,
    DateTime? terminalAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ConversationTurnImpl;

  factory ConversationTurn.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationTurn(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      conversationId: jsonSerialization['conversationId'] as int,
      providerGrantId: jsonSerialization['providerGrantId'] as int?,
      sharingConsentRequired:
          jsonSerialization['sharingConsentRequired'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['sharingConsentRequired'],
            ),
      additionalProviderGrantIds:
          jsonSerialization['additionalProviderGrantIds'] == null
          ? null
          : _isctvzjc.Protocol().deserialize<List<int>>(
              jsonSerialization['additionalProviderGrantIds'],
            ),
      additionalSharingConsentRequired:
          jsonSerialization['additionalSharingConsentRequired'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['additionalSharingConsentRequired'],
            ),
      requestId: jsonSerialization['requestId'] as String,
      requestHash: jsonSerialization['requestHash'] as String,
      initiatorUserId: jsonSerialization['initiatorUserId'] as String,
      userMessageId: jsonSerialization['userMessageId'] as int?,
      assistantMessageId: jsonSerialization['assistantMessageId'] as int?,
      status: jsonSerialization['status'] as String,
      revision: jsonSerialization['revision'] as int,
      acceptedSequence: jsonSerialization['acceptedSequence'] as int,
      cancellationRequestedAt:
          jsonSerialization['cancellationRequestedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['cancellationRequestedAt'],
            ),
      terminalAt: jsonSerialization['terminalAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['terminalAt'],
            ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int workspaceId;

  int conversationId;

  int? providerGrantId;

  bool sharingConsentRequired;

  List<int>? additionalProviderGrantIds;

  bool additionalSharingConsentRequired;

  String requestId;

  String requestHash;

  String initiatorUserId;

  int? userMessageId;

  int? assistantMessageId;

  String status;

  int revision;

  int acceptedSequence;

  DateTime? cancellationRequestedAt;

  DateTime? terminalAt;

  DateTime createdAt;

  DateTime updatedAt;

  /// Returns a shallow copy of this [ConversationTurn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ConversationTurn copyWith({
    int? id,
    int? workspaceId,
    int? conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    List<int>? additionalProviderGrantIds = const _isc.$UndefinedList<int>(),
    bool? additionalSharingConsentRequired,
    String? requestId,
    String? requestHash,
    String? initiatorUserId,
    int? userMessageId,
    int? assistantMessageId,
    String? status,
    int? revision,
    int? acceptedSequence,
    DateTime? cancellationRequestedAt = const _isc.$UndefinedDateTime(),
    DateTime? terminalAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationTurn',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      if (additionalProviderGrantIds != null)
        'additionalProviderGrantIds': additionalProviderGrantIds?.toJson(),
      'additionalSharingConsentRequired': additionalSharingConsentRequired,
      'requestId': requestId,
      'requestHash': requestHash,
      'initiatorUserId': initiatorUserId,
      if (userMessageId != null) 'userMessageId': userMessageId,
      if (assistantMessageId != null) 'assistantMessageId': assistantMessageId,
      'status': status,
      'revision': revision,
      'acceptedSequence': acceptedSequence,
      if (cancellationRequestedAt != null)
        'cancellationRequestedAt': cancellationRequestedAt?.toJson(),
      if (terminalAt != null) 'terminalAt': terminalAt?.toJson(),
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationTurn',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      if (additionalProviderGrantIds != null)
        'additionalProviderGrantIds': additionalProviderGrantIds?.toJson(),
      'additionalSharingConsentRequired': additionalSharingConsentRequired,
      'requestId': requestId,
      'requestHash': requestHash,
      'initiatorUserId': initiatorUserId,
      if (userMessageId != null) 'userMessageId': userMessageId,
      if (assistantMessageId != null) 'assistantMessageId': assistantMessageId,
      'status': status,
      'revision': revision,
      'acceptedSequence': acceptedSequence,
      if (cancellationRequestedAt != null)
        'cancellationRequestedAt': cancellationRequestedAt?.toJson(),
      if (terminalAt != null) 'terminalAt': terminalAt?.toJson(),
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationTurnImpl extends ConversationTurn {
  _ConversationTurnImpl({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    List<int>? additionalProviderGrantIds,
    bool? additionalSharingConsentRequired,
    required String requestId,
    required String requestHash,
    required String initiatorUserId,
    int? userMessageId,
    int? assistantMessageId,
    required String status,
    required int revision,
    required int acceptedSequence,
    DateTime? cancellationRequestedAt,
    DateTime? terminalAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         conversationId: conversationId,
         providerGrantId: providerGrantId,
         sharingConsentRequired: sharingConsentRequired,
         additionalProviderGrantIds: additionalProviderGrantIds,
         additionalSharingConsentRequired: additionalSharingConsentRequired,
         requestId: requestId,
         requestHash: requestHash,
         initiatorUserId: initiatorUserId,
         userMessageId: userMessageId,
         assistantMessageId: assistantMessageId,
         status: status,
         revision: revision,
         acceptedSequence: acceptedSequence,
         cancellationRequestedAt: cancellationRequestedAt,
         terminalAt: terminalAt,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [ConversationTurn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ConversationTurn copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    int? conversationId,
    Object? providerGrantId = _Undefined,
    bool? sharingConsentRequired,
    List<int>? additionalProviderGrantIds = const _isc.$UndefinedList<int>(),
    bool? additionalSharingConsentRequired,
    String? requestId,
    String? requestHash,
    String? initiatorUserId,
    Object? userMessageId = _Undefined,
    Object? assistantMessageId = _Undefined,
    String? status,
    int? revision,
    int? acceptedSequence,
    DateTime? cancellationRequestedAt = const _isc.$UndefinedDateTime(),
    DateTime? terminalAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConversationTurn(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      conversationId: conversationId ?? this.conversationId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      sharingConsentRequired:
          sharingConsentRequired ?? this.sharingConsentRequired,
      additionalProviderGrantIds:
          additionalProviderGrantIds is _isc.UndefinedSentinel
          ? this.additionalProviderGrantIds?.map((e0) => e0).toList()
          : additionalProviderGrantIds,
      additionalSharingConsentRequired:
          additionalSharingConsentRequired ??
          this.additionalSharingConsentRequired,
      requestId: requestId ?? this.requestId,
      requestHash: requestHash ?? this.requestHash,
      initiatorUserId: initiatorUserId ?? this.initiatorUserId,
      userMessageId: userMessageId is int? ? userMessageId : this.userMessageId,
      assistantMessageId: assistantMessageId is int?
          ? assistantMessageId
          : this.assistantMessageId,
      status: status ?? this.status,
      revision: revision ?? this.revision,
      acceptedSequence: acceptedSequence ?? this.acceptedSequence,
      cancellationRequestedAt: cancellationRequestedAt is _isc.UndefinedSentinel
          ? this.cancellationRequestedAt
          : cancellationRequestedAt,
      terminalAt: terminalAt is _isc.UndefinedSentinel
          ? this.terminalAt
          : terminalAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
