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

abstract class CloudProviderDisclosure
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CloudProviderDisclosure._({
    required this.recipient,
    required this.recipientRoute,
    required this.downstreamRecipientUnknown,
    required this.routeRevision,
    required this.scopeRevision,
    required this.dataCategories,
    required this.consentVersion,
    this.grantId,
  });

  factory CloudProviderDisclosure({
    required String recipient,
    required String recipientRoute,
    required bool downstreamRecipientUnknown,
    required String routeRevision,
    required String scopeRevision,
    required List<String> dataCategories,
    required int consentVersion,
    int? grantId,
  }) = _CloudProviderDisclosureImpl;

  factory CloudProviderDisclosure.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return CloudProviderDisclosure(
      recipient: jsonSerialization['recipient'] as String,
      recipientRoute: jsonSerialization['recipientRoute'] as String,
      downstreamRecipientUnknown: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['downstreamRecipientUnknown'],
      ),
      routeRevision: jsonSerialization['routeRevision'] as String,
      scopeRevision: jsonSerialization['scopeRevision'] as String,
      dataCategories: _isctvzjc.Protocol().deserialize<List<String>>(
        jsonSerialization['dataCategories'],
      ),
      consentVersion: jsonSerialization['consentVersion'] as int,
      grantId: jsonSerialization['grantId'] as int?,
    );
  }

  String recipient;

  String recipientRoute;

  bool downstreamRecipientUnknown;

  String routeRevision;

  String scopeRevision;

  List<String> dataCategories;

  int consentVersion;

  int? grantId;

  /// Returns a shallow copy of this [CloudProviderDisclosure]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CloudProviderDisclosure copyWith({
    String? recipient,
    String? recipientRoute,
    bool? downstreamRecipientUnknown,
    String? routeRevision,
    String? scopeRevision,
    List<String>? dataCategories,
    int? consentVersion,
    int? grantId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CloudProviderDisclosure',
      'recipient': recipient,
      'recipientRoute': recipientRoute,
      'downstreamRecipientUnknown': downstreamRecipientUnknown,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'dataCategories': dataCategories.toJson(),
      'consentVersion': consentVersion,
      if (grantId != null) 'grantId': grantId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CloudProviderDisclosure',
      'recipient': recipient,
      'recipientRoute': recipientRoute,
      'downstreamRecipientUnknown': downstreamRecipientUnknown,
      'routeRevision': routeRevision,
      'scopeRevision': scopeRevision,
      'dataCategories': dataCategories.toJson(),
      'consentVersion': consentVersion,
      if (grantId != null) 'grantId': grantId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CloudProviderDisclosureImpl extends CloudProviderDisclosure {
  _CloudProviderDisclosureImpl({
    required String recipient,
    required String recipientRoute,
    required bool downstreamRecipientUnknown,
    required String routeRevision,
    required String scopeRevision,
    required List<String> dataCategories,
    required int consentVersion,
    int? grantId,
  }) : super._(
         recipient: recipient,
         recipientRoute: recipientRoute,
         downstreamRecipientUnknown: downstreamRecipientUnknown,
         routeRevision: routeRevision,
         scopeRevision: scopeRevision,
         dataCategories: dataCategories,
         consentVersion: consentVersion,
         grantId: grantId,
       );

  /// Returns a shallow copy of this [CloudProviderDisclosure]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CloudProviderDisclosure copyWith({
    String? recipient,
    String? recipientRoute,
    bool? downstreamRecipientUnknown,
    String? routeRevision,
    String? scopeRevision,
    List<String>? dataCategories,
    int? consentVersion,
    Object? grantId = _Undefined,
  }) {
    return CloudProviderDisclosure(
      recipient: recipient ?? this.recipient,
      recipientRoute: recipientRoute ?? this.recipientRoute,
      downstreamRecipientUnknown:
          downstreamRecipientUnknown ?? this.downstreamRecipientUnknown,
      routeRevision: routeRevision ?? this.routeRevision,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      dataCategories:
          dataCategories ?? this.dataCategories.map((e0) => e0).toList(),
      consentVersion: consentVersion ?? this.consentVersion,
      grantId: grantId is int? ? grantId : this.grantId,
    );
  }
}
