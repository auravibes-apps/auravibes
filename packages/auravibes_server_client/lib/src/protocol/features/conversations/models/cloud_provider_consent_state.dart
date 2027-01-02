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

abstract class CloudProviderConsentState
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CloudProviderConsentState._({
    this.id,
    required this.workspaceId,
    required this.userId,
    required this.version,
  });

  factory CloudProviderConsentState({
    int? id,
    required int workspaceId,
    required String userId,
    required int version,
  }) = _CloudProviderConsentStateImpl;

  factory CloudProviderConsentState.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return CloudProviderConsentState(
      id: jsonSerialization['id'] as int?,
      workspaceId: jsonSerialization['workspaceId'] as int,
      userId: jsonSerialization['userId'] as String,
      version: jsonSerialization['version'] as int,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int workspaceId;

  String userId;

  int version;

  /// Returns a shallow copy of this [CloudProviderConsentState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CloudProviderConsentState copyWith({
    int? id,
    int? workspaceId,
    String? userId,
    int? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudProviderConsentState',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudProviderConsentState',
      if (id != null) 'id': id,
      'workspaceId': workspaceId,
      'userId': userId,
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudProviderConsentStateImpl extends CloudProviderConsentState {
  _CloudProviderConsentStateImpl({
    int? id,
    required int workspaceId,
    required String userId,
    required int version,
  }) : super._(
         id: id,
         workspaceId: workspaceId,
         userId: userId,
         version: version,
       );

  /// Returns a shallow copy of this [CloudProviderConsentState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CloudProviderConsentState copyWith({
    Object? id = _Undefined,
    int? workspaceId,
    String? userId,
    int? version,
  }) {
    return CloudProviderConsentState(
      id: id is int? ? id : this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      version: version ?? this.version,
    );
  }
}
