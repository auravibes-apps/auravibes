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

abstract class CloudProviderGrant
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CloudProviderGrant._({
    this.id,
    required this.workspaceId,
    required this.userId,
    required this.routeRevision,
    required this.scopeRevision,
    required this.recipient,
    required this.createdAt,
    this.revokedAt,
  });

  factory CloudProviderGrant({
    int? id,
    required int workspaceId,
    required String userId,
    required String routeRevision,
    required String scopeRevision,
    required String recipient,
    required DateTime createdAt,
    DateTime? revokedAt,
  }) = _CloudProviderGrantImpl;

  factory CloudProviderGrant.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudProviderGrant(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      userId: jsonSerialization['userId'] as String,
      routeRevision: jsonSerialization['routeRevision'] as String,
      scopeRevision: jsonSerialization['scopeRevision'] as String,
      recipient: jsonSerialization['recipient'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int workspaceId;

  String userId;

  String routeRevision;

  String scopeRevision;

  String recipient;

  DateTime createdAt;

  DateTime? revokedAt;

  /// Returns a shallow copy of this [CloudProviderGrant]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CloudProviderGrant copyWith({
    int? id,
    int? workspaceId,
    String? userId,
    String? routeRevision,
    String? scopeRevision,
    String? recipient,
    DateTime? createdAt,
    DateTime? revokedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudProviderGrant',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'recipient': recipient,
      'createdAt': createdAt.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudProviderGrant',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'recipient': recipient,
      'createdAt': createdAt.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudProviderGrantImpl extends CloudProviderGrant {
  _CloudProviderGrantImpl({
    int? id,
    required int workspaceId,
    required String userId,
    required String routeRevision,
    required String scopeRevision,
    required String recipient,
    required DateTime createdAt,
    DateTime? revokedAt,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         userId: userId,
         routeRevision: routeRevision,
         scopeRevision: scopeRevision,
         recipient: recipient,
         createdAt: createdAt,
         revokedAt: revokedAt,
       );

  /// Returns a shallow copy of this [CloudProviderGrant]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CloudProviderGrant copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? userId,
    String? routeRevision,
    String? scopeRevision,
    String? recipient,
    DateTime? createdAt,
    DateTime? revokedAt = const _isc.$UndefinedDateTime(),
  }) {
    return CloudProviderGrant(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      routeRevision: routeRevision ?? this.routeRevision,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      recipient: recipient ?? this.recipient,
      createdAt: createdAt ?? this.createdAt,
      revokedAt: revokedAt is _isc.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
    );
  }
}
