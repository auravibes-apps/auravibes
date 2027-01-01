// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing helpers remain top-level for local feature use.

import 'dart:async';

import 'package:auravibes_app/data/repositories/model_connection_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/model_connection_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/service_connection_auth_status.dart';
import 'package:auravibes_app/features/models/models/add_model_provider_model.dart';
import 'package:auravibes_app/features/models/models/model_provider_verification.dart';
import 'package:auravibes_app/features/models/models/model_stores.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/models/providers/model_store_providers.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/services/model_provider_oauth_profiles.dart';
import 'package:auravibes_app/services/openai_siwc_service.dart';
import 'package:auravibes_app/services/openrouter_authorization.dart';
import 'package:collection/collection.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:logging/logging.dart';
import 'package:riverpod/experimental/mutation.dart';
import 'package:riverpod/riverpod.dart' show Provider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'add_model_provider_state.g.dart';

typedef _OAuthModelProviderRequest = ({
  ModelConnectionStore repo,
  String name,
  String modelId,
  ModelProviderAuthMode authMode,
  bool Function()? isOAuthCancelled,
});

typedef _ModelConnectionRequest = ({
  ModelConnectionStore repo,
  WorkspaceSession session,
  String name,
  String modelId,
  ModelProviderAuthMode authMode,
  ModelProviderVerification? verification,
  bool Function()? isOAuthCancelled,
});

typedef _LoadAndAddRequest = ({
  ({String name, String modelId}) input,
  ModelProviderVerification? verification,
  bool Function()? isOAuthCancelled,
});

typedef _CapabilityRequest = ({
  WorkspaceSession session,
  String modelId,
  ModelProviderAuthMode authMode,
});

final _log = Logger('add_model_providers');
final openAISiwcServiceProvider = Provider<OpenAISiwcService>(
  (_) => OpenAISiwcService(),
);

@riverpod
class AddModelProviderState extends _$AddModelProviderState {
  String _workspaceId = '';
  ModelProviderVerification? _verification;
  Timer? _verificationExpiryTimer;
  var _connectionVersion = 0;

  AddModelProviderModel get _value => state;
  Ref get _providerRef => ref;
  String get _workspace => _workspaceId;
  set _value(AddModelProviderModel value) => state = value;

  @override
  AddModelProviderModel build(String workspaceId) {
    _workspaceId = workspaceId;
    _verification = null;
    _verificationExpiryTimer?.cancel();
    final _ = ref.onDispose(() => _verificationExpiryTimer?.cancel());
    _connectionVersion = 0;

    return const AddModelProviderModel();
  }
}

extension AddModelProviderStateFields on AddModelProviderState {
  void reset() {
    _value = const AddModelProviderModel();
  }

  void setName(String newName) {
    _value = _value.copyWith(name: newName);
  }

  void setKey(String newKey) {
    if (_value.useOpenRouterOAuth) return;
    if (_value.key == newKey) return;
    _value = _value.copyWith(key: newKey);
    _invalidateConnectionVerification();
  }

  void setOpenRouterOAuth(bool enabled) {
    if (!OpenRouterAuthorization.supportsOAuth(_value.modelId)) return;
    if (_value.useOpenRouterOAuth == enabled) return;
    _value = _value.copyWith(useOpenRouterOAuth: enabled, key: null, url: null);
    _invalidateConnectionVerification();
  }

  Future<bool> authorizeOpenRouter(
    OpenRouterAuthorization attempt,
    String code,
  ) async {
    if (!_hasOpenRouterOAuth(this)) return false;
    final version = _connectionVersion;
    final key = await attempt.exchange(code);
    if (key == null ||
        !_isCurrentModelProviderVerification(version) ||
        !_hasOpenRouterOAuth(this)) {
      return false;
    }
    _value = _value.copyWith(key: key, url: null);
    _invalidateConnectionVerification();

    return true;
  }

  void setModel(String? newValue) {
    if (_value.modelId == newValue) return;
    _value = _stateForModel(newValue);
    _invalidateConnectionVerification();
  }

  AddModelProviderModel _stateForModel(String? modelId) {
    final authMode = ModelProviderAuthMode.forProviderId(modelId);
    final isolate = _isIsolatedModel(this, modelId);

    return _value.copyWith(
      modelId: modelId,
      name: _modelNameFor(this, modelId),
      authMode: authMode,
      useOpenRouterOAuth: false,
      key: isolate || _value.authMode != authMode ? null : _value.key,
      url: isolate ? null : _value.url,
    );
  }

  void setUrl(String? newUrl) {
    if (_value.useOpenRouterOAuth) return;
    if (_value.url == newUrl) return;
    _value = _value.copyWith(url: newUrl);
    _invalidateConnectionVerification();
  }

  void _invalidateConnectionVerification() {
    _connectionVersion++;
    verifyModelProviderMutationProvider.reset(_providerRef);
    _verificationExpiryTimer?.cancel();
    _verificationExpiryTimer = null;
    _verification = null;
    _value = _value.copyWith(
      isTestingConnection: false,
      isConnectionVerified: false,
      verifiedModelCount: 0,
    );
  }
}

bool _hasOpenRouterOAuth(AddModelProviderState state) =>
    state._value.useOpenRouterOAuth &&
    OpenRouterAuthorization.supportsOAuth(state._value.modelId);

bool _isIsolatedModel(AddModelProviderState state, String? modelId) =>
    OpenRouterAuthorization.isOpenRouter(modelId) ||
    OpenRouterAuthorization.isOpenRouter(state._value.modelId);

String? _modelNameFor(AddModelProviderState state, String? modelId) =>
    _modelForId(state, modelId)?.name ?? _providerNameFor(modelId);

String? _providerNameFor(String? modelId) =>
    ModelProviderOAuthProfiles.isCodexProvider(modelId)
    ? ModelProviderOAuthProfiles.displayName
    : null;

ApiModelProviderEntity? _modelForId(
  AddModelProviderState state,
  String? modelId,
) => state._providerRef
    .watch(apiModelProvidersProvider(workspaceId: state._workspace))
    .value
    ?.firstWhereOrNull((model) => model.id == modelId);

extension AddModelProviderVerificationActions on AddModelProviderState {
  Future<ModelProviderVerification?> verifyModelProvider() async {
    final modelId = _verificationModelId;
    if (modelId == null) return null;

    final version = _beginModelProviderVerification();
    try {
      final verification = await _requestModelProviderVerification(modelId);
      if (!_isCurrentModelProviderVerification(version)) return null;
      _acceptModelProviderVerification(verification);

      return verification;
    } finally {
      _finishModelProviderVerification(version);
    }
  }

  String? get _verificationModelId =>
      _value.authMode == ModelProviderAuthMode.oauth2 || !_value.isValid()
      ? null
      : _value.modelId;

  int _beginModelProviderVerification() {
    final version = ++_connectionVersion;
    _verificationExpiryTimer?.cancel();
    _verificationExpiryTimer = null;
    _verification = null;
    _value = _value.copyWith(
      isTestingConnection: true,
      isConnectionVerified: false,
      verifiedModelCount: 0,
    );

    return version;
  }

  Future<ModelProviderVerification> _requestModelProviderVerification(
    String modelId,
  ) async {
    final store = await _modelConnectionStore();
    if (modelId != _value.modelId) {
      throw const ProviderVerificationMismatchException();
    }

    return await store.verifyModelConnection(
      .new(
        workspaceId: _workspace,
        providerId: modelId,
        connectionId: null,
        expectedRevision: null,
        url: _value.url,
        key: _value.key,
      ),
    );
  }

  bool _isCurrentModelProviderVerification(int version) =>
      _providerRef.mounted && version == _connectionVersion;

  void _acceptModelProviderVerification(
    ModelProviderVerification verification,
  ) {
    _verification = verification;
    _value = _value.copyWith(
      isConnectionVerified: true,
      verifiedModelCount: verification.modelCount,
    );
    _scheduleVerificationExpiry(verification);
  }

  void _finishModelProviderVerification(int version) {
    if (!_isCurrentModelProviderVerification(version)) return;

    _value = _value.copyWith(isTestingConnection: false);
  }

  void _scheduleVerificationExpiry(ModelProviderVerification verification) {
    final remaining = verification.expiresAt.difference(DateTime.now().toUtc());
    _verificationExpiryTimer = .new(
      remaining.isNegative ? Duration.zero : remaining,
      () => _expireVerification(verification),
    );
  }

  void _expireVerification(ModelProviderVerification verification) {
    if (!identical(_verification, verification)) return;

    _verification = null;
    _verificationExpiryTimer = null;
    if (!_providerRef.mounted) return;
    _value = _value.copyWith(
      isConnectionVerified: false,
      verifiedModelCount: 0,
    );
  }
}

extension AddModelProviderStateActions on AddModelProviderState {
  Future<ModelConnectionEntity?> addModelProvider({
    bool Function()? isOAuthCancelled,
    bool Function()? isCodexOAuthCancelled,
  }) async {
    final input = _validatedInput();
    if (input == null) return null;
    final verification = _value.authMode == ModelProviderAuthMode.apiKey
        ? _requiredVerification()
        : null;

    return await _addValidatedModelProvider(input, verification, (
      isOAuthCancelled: isOAuthCancelled ?? isCodexOAuthCancelled,
    ));
  }

  Future<ModelConnectionEntity?> _addValidatedModelProvider(
    ({String name, String modelId}) input,
    ModelProviderVerification? verification,
    ({bool Function()? isOAuthCancelled}) oauth,
  ) async {
    try {
      return await _loadAndAddModelConnection(
        _loadRequest(input, verification, oauth),
      );
    } on OpenAISiwcCanceledException {
      return null;
    } on Exception catch (e, s) {
      _log.severe('addModelProvider error', e, s);
      rethrow;
    }
  }

  Future<ModelConnectionEntity?> _loadAndAddModelConnection(
    _LoadAndAddRequest request,
  ) async {
    final input = request.input;
    final session = await _workspaceSession();
    _requireCapabilities((
      session: session,
      modelId: input.modelId,
      authMode: _value.authMode,
    ));

    final connection = await _connectionRequest(request, session);

    return await _addModelConnection(connection);
  }

  ({String name, String modelId})? _validatedInput() {
    if (!_value.isValid()) return null;

    final name = _value.name;
    final modelId = _value.modelId;
    if (name == null || modelId == null) return null;

    return (name: name, modelId: modelId);
  }

  ModelProviderVerification _requiredVerification() {
    final verification = _verification;
    final modelId = _value.modelId;
    if (verification == null || modelId == null) {
      throw const ProviderVerificationRequiredException();
    }

    verification.requireMatch(
      .new(
        workspaceId: _workspace,
        providerId: modelId,
        connectionId: null,
        expectedRevision: null,
        url: _value.url,
        key: _value.key,
      ),
    );

    return verification;
  }
}

_LoadAndAddRequest _loadRequest(
  ({String name, String modelId}) input,
  ModelProviderVerification? verification,
  ({bool Function()? isOAuthCancelled}) oauth,
) => (
  input: input,
  verification: verification,
  isOAuthCancelled: oauth.isOAuthCancelled,
);

extension _AddModelProviderStateDependencies on AddModelProviderState {
  Future<_ModelConnectionRequest> _connectionRequest(
    _LoadAndAddRequest request,
    WorkspaceSession session,
  ) async {
    final input = request.input;

    return (
      repo: await _modelConnectionStore(),
      session: session,
      name: input.name,
      modelId: input.modelId,
      authMode: _value.authMode,
      verification: request.verification,
      isOAuthCancelled: request.isOAuthCancelled,
    );
  }

  Future<WorkspaceSession> _workspaceSession() =>
      _providerRef.read(workspaceSessionForRouteProvider(_workspace).future);

  Future<ModelConnectionStore> _modelConnectionStore() =>
      _providerRef.read(modelConnectionStoreProvider(_workspace).future);

  void _requireCapabilities(_CapabilityRequest request) {
    final capabilities = request.session.capabilities;
    capabilities.require(
      supported: capabilities.modelProviderIds.contains(request.modelId),
    );
  }
}

extension on AddModelProviderState {
  Future<ModelConnectionEntity?> _addModelConnection(
    _ModelConnectionRequest request,
  ) {
    if (request.authMode == ModelProviderAuthMode.oauth2) {
      return _addOAuthModelProvider(_oauthRequest(request));
    }

    return _addApiKeyModelProvider(
      request.repo,
      request.name,
      request.modelId,
      request.verification,
    );
  }

  _OAuthModelProviderRequest _oauthRequest(_ModelConnectionRequest request) => (
    repo: request.repo,
    name: request.name,
    modelId: request.modelId,
    authMode: request.authMode,
    isOAuthCancelled: request.isOAuthCancelled,
  );
}

extension on AddModelProviderState {
  Future<ModelConnectionEntity?> _addApiKeyModelProvider(
    ModelConnectionStore repo,
    String name,
    String modelId,
    ModelProviderVerification? verification,
  ) async {
    final key = _value.key;
    if (key == null || key.trim().isEmpty) return null;
    if (modelId != _value.modelId) {
      throw const ProviderVerificationMismatchException();
    }

    return await repo.createModelConnection(
      .new(
        name: name,
        workspaceId: _workspace,
        modelId: modelId,
        key: key,
        url: _value.url,
      ),
      verification: verification,
    );
  }

  Future<ModelConnectionEntity> _addOAuthModelProvider(
    _OAuthModelProviderRequest request,
  ) async {
    _validateOAuthProfile(request.modelId);
    final modelIds = await _codexRuntimeModelIds();
    final authorization = await _providerRef
        .read(openAISiwcServiceProvider)
        .authorize(isCancelled: request.isOAuthCancelled);

    return await _createOAuthConnection(request, modelIds, authorization);
  }
}

extension on AddModelProviderState {
  void _validateOAuthProfile(String modelId) {
    if (ModelProviderOAuthProfiles.isCodexProvider(modelId)) return;

    throw ModelConnectionException(
      LocaleKeys.models_screens_add_provider_errors_oauth_profile_not_found.tr(
        args: [modelId],
      ),
    );
  }

  Future<ModelConnectionEntity> _createOAuthConnection(
    _OAuthModelProviderRequest request,
    List<String> modelIds,
    OpenAISiwcAuthorization authorization,
  ) => request.repo.createModelConnection(
    .new(
      name: request.name,
      workspaceId: _workspace,
      modelId: request.modelId,
      authMode: request.authMode,
      url: _value.url,
      oauthToken: authorization.token,
      oauthMetadata: _oauthMetadata(authorization),
      modelIds: modelIds,
    ),
  );

  ServiceConnectionMetadata _oauthMetadata(
    OpenAISiwcAuthorization authorization,
  ) => ServiceConnectionMetadata(
    clientId: authorization.clientId,
    issuer: ModelProviderOAuthProfiles.issuer,
    resource: ModelProviderOAuthProfiles.resource,
    authorizationEndpoint: ModelProviderOAuthProfiles.authorizationEndpoint,
    tokenEndpoint: ModelProviderOAuthProfiles.tokenEndpoint,
    scopes: authorization.token.scopes ?? const [],
    accountId: authorization.accountId,
    provider: ModelProviderOAuthProfiles.providerId,
  );
}

extension on AddModelProviderState {
  Future<List<String>> _codexRuntimeModelIds() async {
    final catalog = await _providerRef.read(
      modelCatalogStoreProvider(_workspace).future,
    );
    final openAIModels = await catalog.getModelsByProvider('openai');

    return _requireRuntimeModelIds(
      openAIModels
          .where((model) => model.isCodexRuntimeModel)
          .map((model) => model.id)
          .toList(),
    );
  }

  List<String> _requireRuntimeModelIds(List<String> modelIds) {
    if (modelIds.isEmpty) {
      throw ModelConnectionException(
        LocaleKeys.models_screens_add_provider_errors_openai_catalog_unavailable
            .tr(),
      );
    }

    return modelIds;
  }
}

final addCredentialsModelMutationProvider = Mutation<void>();
final verifyModelProviderMutationProvider = Mutation<void>();
