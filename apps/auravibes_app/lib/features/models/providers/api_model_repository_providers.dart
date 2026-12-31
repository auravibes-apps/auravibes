// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_app/data/repositories/api_model_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/features/models/data/cloud_model_store.dart';
import 'package:auravibes_app/features/models/models/model_stores.dart';
import 'package:auravibes_app/features/models/providers/model_store_providers.dart';
import 'package:auravibes_app/features/models/services/model_sync_service.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:auravibes_app/services/model_api_service.dart';
import 'package:auravibes_app/services/model_provider_oauth_profiles.dart';
import 'package:auravibes_app/services/provider_eligibility.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'api_model_repository_providers.g.dart';

/// Provider for the API model repository.
@Riverpod(keepAlive: true)
ApiModelRepository apiModelRepository(Ref ref) {
  final appDatabase = ref.watch(appDatabaseProvider);

  return ApiModelRepository(appDatabase);
}

/// Provider for the model API service.
@Riverpod(keepAlive: true)
ModelApiService modelApiService(Ref _) {
  return ModelApiService();
}

/// Provider for the model sync service.
@Riverpod(keepAlive: true)
ModelSyncService modelSyncService(Ref ref) {
  return _createModelSyncService(
    ref.watch(apiModelRepositoryProvider),
    ref.watch(modelApiServiceProvider),
  );
}

ModelSyncService _createModelSyncService(
  ApiModelRepository repository,
  ModelApiService apiService,
) => ModelSyncService(
  syncApiModelsUseCase: .new(repository: repository, apiService: apiService),
);

@riverpod
Future<List<ApiModelProviderEntity>> apiModelProviders(
  Ref ref, {
  required String workspaceId,
}) async {
  final catalog = await ref.watch(
    modelCatalogStoreProvider(workspaceId).future,
  );
  final realProviders = _realProviders(await catalog.getAllProviders());
  final openAIProvider = _openAIProvider(realProviders);
  if (ProviderEligibility.restricted) {
    return _restrictedProviders(catalog, realProviders, openAIProvider);
  }
  if (kIsWeb || openAIProvider == null) {
    return realProviders;
  }

  return [_codexProvider(openAIProvider), ...realProviders];
}

List<ApiModelProviderEntity> _restrictedProviders(
  ModelCatalogStore catalog,
  List<ApiModelProviderEntity> realProviders,
  ApiModelProviderEntity? openAIProvider,
) => [
  if (catalog is! CloudModelCatalogStore && openAIProvider != null)
    _codexProvider(openAIProvider),
  for (final provider in realProviders)
    if (provider.type == .openrouter &&
        ProviderEligibility.allowsKey(provider.id, null))
      provider,
];

ApiModelProviderEntity? _openAIProvider(
  List<ApiModelProviderEntity> providers,
) => providers.firstWhereOrNull((provider) => provider.id == 'openai');

List<ApiModelProviderEntity> _realProviders(
  List<ApiModelProviderEntity> providers,
) => providers
    .where(
      (provider) =>
          !ModelProviderOAuthProfiles.isCodexProvider(provider.id) &&
          provider.type != null,
    )
    .toList();

ApiModelProviderEntity _codexProvider(ApiModelProviderEntity openAIProvider) =>
    ApiModelProviderEntity(
      id: ModelProviderOAuthProfiles.providerId,
      name: ModelProviderOAuthProfiles.displayName,
      type: .openai,
      url: openAIProvider.url,
      doc: openAIProvider.doc,
    );

@riverpod
// ignore: prefer-static-class (required framework top-level declaration)
Future<List<ApiModelEntity>> getAllModels(
  Ref ref, {
  required String workspaceId,
}) async {
  final catalog = await ref.watch(
    modelCatalogStoreProvider(workspaceId).future,
  );

  return await catalog.getAllModels();
}

@riverpod
// ignore: prefer-static-class (required framework top-level declaration)
Future<ApiModelEntity?> getModelByProviderAndModelId(
  Ref ref, {
  required String workspaceId,
  required String providerId,
  required String modelId,
}) => _getModelByProviderAndModelId(
  ref,
  workspaceId: workspaceId,
  providerId: providerId,
  modelId: modelId,
);

Future<ApiModelEntity?> _getModelByProviderAndModelId(
  Ref ref, {
  required String workspaceId,
  required String providerId,
  required String modelId,
}) async {
  final catalog = await ref.watch(
    modelCatalogStoreProvider(workspaceId).future,
  );

  return await catalog.getModelByProviderAndModelId(providerId, modelId);
}

@riverpod
Future<List<ApiModelEntity>> getModelsByProvider(
  Ref ref, {
  required String workspaceId,
  required String providerId,
}) async {
  final catalog = await ref.watch(
    modelCatalogStoreProvider(workspaceId).future,
  );

  return await catalog.getModelsByProvider(providerId);
}
// Top-level API/provider declarations are required by their consumers.
