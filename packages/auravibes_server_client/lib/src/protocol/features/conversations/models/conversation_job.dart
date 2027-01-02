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

abstract class ConversationJob
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ConversationJob._({
    this.id,
    required this.workspaceId,
    required this.conversationId,
    this.providerGrantId,
    bool? sharingConsentRequired,
    this.turnId,
    required this.requestId,
    required this.kind,
    required this.status,
    this.payloadJson,
    required this.attempt,
    required this.maxAttempts,
    required this.availableAt,
    this.leaseOwner,
    this.leaseToken,
    this.leaseExpiresAt,
    this.checkpointJson,
    this.lastErrorCode,
    required this.createdAt,
    required this.updatedAt,
  }) : sharingConsentRequired = sharingConsentRequired ?? false;

  factory ConversationJob({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    int? turnId,
    required String requestId,
    required String kind,
    required String status,
    String? payloadJson,
    required int attempt,
    required int maxAttempts,
    required DateTime availableAt,
    String? leaseOwner,
    String? leaseToken,
    DateTime? leaseExpiresAt,
    String? checkpointJson,
    String? lastErrorCode,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ConversationJobImpl;

  factory ConversationJob.fromJson(Map<String, dynamic> jsonSerialization) {
    return ConversationJob(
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
      turnId: jsonSerialization['turnId'] as int?,
      requestId: jsonSerialization['requestId'] as String,
      kind: jsonSerialization['kind'] as String,
      status: jsonSerialization['status'] as String,
      payloadJson: jsonSerialization['payloadJson'] as String?,
      attempt: jsonSerialization['attempt'] as int,
      maxAttempts: jsonSerialization['maxAttempts'] as int,
      availableAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['availableAt'],
      ),
      leaseOwner: jsonSerialization['leaseOwner'] as String?,
      leaseToken: jsonSerialization['leaseToken'] as String?,
      leaseExpiresAt: jsonSerialization['leaseExpiresAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['leaseExpiresAt'],
            ),
      checkpointJson: jsonSerialization['checkpointJson'] as String?,
      lastErrorCode: jsonSerialization['lastErrorCode'] as String?,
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

  int? turnId;

  String requestId;

  String kind;

  String status;

  String? payloadJson;

  int attempt;

  int maxAttempts;

  DateTime availableAt;

  String? leaseOwner;

  String? leaseToken;

  DateTime? leaseExpiresAt;

  String? checkpointJson;

  String? lastErrorCode;

  DateTime createdAt;

  DateTime updatedAt;

  /// Returns a shallow copy of this [ConversationJob]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ConversationJob copyWith({
    int? id,
    int? workspaceId,
    int? conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    int? turnId,
    String? requestId,
    String? kind,
    String? status,
    String? payloadJson,
    int? attempt,
    int? maxAttempts,
    DateTime? availableAt,
    String? leaseOwner,
    String? leaseToken,
    DateTime? leaseExpiresAt = const _isc.$UndefinedDateTime(),
    String? checkpointJson,
    String? lastErrorCode,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationJob',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      if (turnId != null) 'turnId': turnId,
      'requestId': requestId,
      'kind': kind,
      'status': status,
      if (payloadJson != null) 'payloadJson': payloadJson,
      'attempt': attempt,
      'maxAttempts': maxAttempts,
      'availableAt': availableAt.toJson(),
      if (leaseOwner != null) 'leaseOwner': leaseOwner,
      if (leaseToken != null) 'leaseToken': leaseToken,
      if (leaseExpiresAt != null) 'leaseExpiresAt': leaseExpiresAt?.toJson(),
      if (checkpointJson != null) 'checkpointJson': checkpointJson,
      if (lastErrorCode != null) 'lastErrorCode': lastErrorCode,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationJob',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'conversationId': conversationId,
      if (providerGrantId != null) 'providerGrantId': providerGrantId,
      'sharingConsentRequired': sharingConsentRequired,
      if (turnId != null) 'turnId': turnId,
      'requestId': requestId,
      'kind': kind,
      'status': status,
      if (payloadJson != null) 'payloadJson': payloadJson,
      'attempt': attempt,
      'maxAttempts': maxAttempts,
      'availableAt': availableAt.toJson(),
      if (leaseOwner != null) 'leaseOwner': leaseOwner,
      if (leaseToken != null) 'leaseToken': leaseToken,
      if (leaseExpiresAt != null) 'leaseExpiresAt': leaseExpiresAt?.toJson(),
      if (checkpointJson != null) 'checkpointJson': checkpointJson,
      if (lastErrorCode != null) 'lastErrorCode': lastErrorCode,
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

class _ConversationJobImpl extends ConversationJob {
  _ConversationJobImpl({
    int? id,
    required int workspaceId,
    required int conversationId,
    int? providerGrantId,
    bool? sharingConsentRequired,
    int? turnId,
    required String requestId,
    required String kind,
    required String status,
    String? payloadJson,
    required int attempt,
    required int maxAttempts,
    required DateTime availableAt,
    String? leaseOwner,
    String? leaseToken,
    DateTime? leaseExpiresAt,
    String? checkpointJson,
    String? lastErrorCode,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         conversationId: conversationId,
         providerGrantId: providerGrantId,
         sharingConsentRequired: sharingConsentRequired,
         turnId: turnId,
         requestId: requestId,
         kind: kind,
         status: status,
         payloadJson: payloadJson,
         attempt: attempt,
         maxAttempts: maxAttempts,
         availableAt: availableAt,
         leaseOwner: leaseOwner,
         leaseToken: leaseToken,
         leaseExpiresAt: leaseExpiresAt,
         checkpointJson: checkpointJson,
         lastErrorCode: lastErrorCode,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [ConversationJob]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ConversationJob copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    int? conversationId,
    Object? providerGrantId = _Undefined,
    bool? sharingConsentRequired,
    Object? turnId = _Undefined,
    String? requestId,
    String? kind,
    String? status,
    Object? payloadJson = _Undefined,
    int? attempt,
    int? maxAttempts,
    DateTime? availableAt,
    Object? leaseOwner = _Undefined,
    Object? leaseToken = _Undefined,
    DateTime? leaseExpiresAt = const _isc.$UndefinedDateTime(),
    Object? checkpointJson = _Undefined,
    Object? lastErrorCode = _Undefined,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConversationJob(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      conversationId: conversationId ?? this.conversationId,
      providerGrantId: providerGrantId is int?
          ? providerGrantId
          : this.providerGrantId,
      sharingConsentRequired:
          sharingConsentRequired ?? this.sharingConsentRequired,
      turnId: turnId is int? ? turnId : this.turnId,
      requestId: requestId ?? this.requestId,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      payloadJson: payloadJson is String? ? payloadJson : this.payloadJson,
      attempt: attempt ?? this.attempt,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      availableAt: availableAt ?? this.availableAt,
      leaseOwner: leaseOwner is String? ? leaseOwner : this.leaseOwner,
      leaseToken: leaseToken is String? ? leaseToken : this.leaseToken,
      leaseExpiresAt: leaseExpiresAt is _isc.UndefinedSentinel
          ? this.leaseExpiresAt
          : leaseExpiresAt,
      checkpointJson: checkpointJson is String?
          ? checkpointJson
          : this.checkpointJson,
      lastErrorCode: lastErrorCode is String?
          ? lastErrorCode
          : this.lastErrorCode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
