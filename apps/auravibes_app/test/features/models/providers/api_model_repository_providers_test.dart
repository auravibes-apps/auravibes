import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/api_model_repository.dart';
import 'package:auravibes_app/domain/entities/api_model_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/models/providers/model_store_providers.dart';
import 'package:auravibes_app/features/models/services/model_sync_service.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:auravibes_app/services/model_api_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

class _FakeApiModelRepository({
  final List<ApiModelProviderEntity> providers = const [],
  final List<ApiModelEntity> models = const [],
}) implements ApiModelRepository {
  @override
  Future<List<ApiModelProviderEntity>> getAllProviders() async => providers;

  @override
  Stream<List<ApiModelProviderEntity>> watchAllProviders() {
    return Stream.value(providers);
  }

  @override
  Future<List<ApiModelEntity>> getAllModels() async => models;

  @override
  Future<ApiModelEntity?> getModelByProviderAndModelId(
    String providerId,
    String modelId,
  ) async {
    return models
        .where((m) => m.modelProvider == providerId && m.id == modelId)
        .firstOrNull;
  }

  @override
  Future<List<ApiModelEntity>> getModelsByProvider(String providerId) async {
    return models.where((m) => m.modelProvider == providerId).toList();
  }

  @override
  Stream<List<ApiModelEntity>> watchModelsByProvider(String providerId) {
    return Stream.value(
      models.where((m) => m.modelProvider == providerId).toList(),
    );
  }

  @override
  Future<List<ApiModelProviderEntity>> getProvidersByType(String type) {
    throw UnimplementedError();
  }

  Future<List<ApiModelProviderEntity>> batchUpsertProviders(
    List<ApiModelProviderEntity> _,
  ) {
    throw UnimplementedError();
  }

  Future<List<ApiModelEntity>> batchUpsertModels(List<ApiModelEntity> _) {
    throw UnimplementedError();
  }

  @override
  Future<void> replaceAllData({
    required List<ApiModelProviderEntity> providers,
    required List<ApiModelEntity> models,
  }) {
    throw UnimplementedError();
  }
}

class _CountingModelApiService extends ModelApiService {
  int fetchCount = 0;

  @override
  Future<ModelApiResponse> fetchAllModels() async {
    fetchCount++;

    return ModelApiResponse(providers: []);
  }
}

void main() {
  group('apiModelRepositoryProvider', () {
    test('returns ApiModelRepository from container', () {
      final repo = _FakeApiModelRepository();
      final container = ProviderContainer(
        overrides: [apiModelRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final result = container.read(apiModelRepositoryProvider);
      expect(result, same(repo));
    });

    test('builds repository from app database provider', () {
      final database = AppDatabase(
        connection: DatabaseConnection(NativeDatabase.memory()),
      );
      addTearDown(database.close);

      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
      );
      addTearDown(container.dispose);

      final result = container.read(apiModelRepositoryProvider);
      expect(result, isA<ApiModelRepository>());
    });
  });

  group('modelApiServiceProvider', () {
    test('returns ModelApiService instance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = container.read(modelApiServiceProvider);
      expect(result, isA<ModelApiService>());
    });
  });

  group('apiModelProvidersProvider', () {
    test('iOS offers local ChatGPT without exposing key providers', () async {
      debugDefaultTargetPlatformOverride = .iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final container = ProviderContainer(
        overrides: [
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(
              providers: const [
                ApiModelProviderEntity(id: 'openai', name: 'AI', type: .openai),
                ApiModelProviderEntity(
                  id: 'anthropic',
                  name: 'A',
                  type: .anthropic,
                ),
                ApiModelProviderEntity(id: 'proxy', name: 'P', type: .openai),
                ApiModelProviderEntity(
                  id: 'openrouter',
                  name: 'R',
                  type: .openrouter,
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final result = await container.read(
        apiModelProvidersProvider(workspaceId: 'workspace').future,
      );
      expect(result.map((item) => item.id), ['openai-codex', 'openrouter']);
    });

    test('returns providers from repository', () async {
      final providers = [
        const ApiModelProviderEntity(
          id: 'openai',
          name: 'OpenAI',
          type: .openai,
        ),
      ];
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(providers: providers),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(providers: providers),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        apiModelProvidersProvider(workspaceId: 'workspace').future,
      );
      expect(result.map((provider) => provider.id), [
        if (!kIsWeb) 'openai-codex',
        'openai',
      ]);
    });
  });

  group('getAllModelsProvider', () {
    test('returns all models from repository', () async {
      final models = [
        const ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-4',
          name: 'GPT-4',
          limitContext: 128000,
          limitOutput: 4096,
          modalitiesInput: [],
          modalitiesOutput: [],
        ),
      ];
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(models: models),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(models: models),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        getAllModelsProvider(workspaceId: 'workspace').future,
      );
      expect(result, hasLength(1));
      expect(result.firstOrNull?.id, 'gpt-4');
    });
  });

  group('getModelByProviderAndModelIdProvider', () {
    test('returns matching model', () async {
      final models = [
        const ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-4',
          name: 'GPT-4',
          limitContext: 128000,
          limitOutput: 4096,
          modalitiesInput: [],
          modalitiesOutput: [],
        ),
      ];
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(models: models),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(models: models),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        getModelByProviderAndModelIdProvider(
          workspaceId: 'workspace',
          providerId: 'openai',
          modelId: 'gpt-4',
        ).future,
      );
      expect(result, isNotNull);
      expect((result ?? fail('Expected result to be non-null')).id, 'gpt-4');
    });

    test('returns null when no match', () async {
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        getModelByProviderAndModelIdProvider(
          workspaceId: 'workspace',
          providerId: 'openai',
          modelId: 'nonexistent',
        ).future,
      );
      expect(result, isNull);
    });
  });

  group('modelSyncServiceProvider', () {
    test('creates ModelSyncService', () {
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(),
          ),
          modelApiServiceProvider.overrideWithValue(.new()),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(modelSyncServiceProvider);
      expect(service, isA<ModelSyncService>());

      container.dispose();
    });

    test('does not sync when provider is created', () async {
      final apiService = _CountingModelApiService();
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(),
          ),
          modelApiServiceProvider.overrideWithValue(apiService),
        ],
      );
      addTearDown(container.dispose);

      final _ = container.read(modelSyncServiceProvider);
      await Future<void>.delayed(.zero);

      expect(apiService.fetchCount, 0);
    });
  });

  group('getModelsByProviderProvider', () {
    test('returns models for given provider', () async {
      final models = [
        const ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-4',
          name: 'GPT-4',
          limitContext: 128000,
          limitOutput: 4096,
          modalitiesInput: [],
          modalitiesOutput: [],
        ),
        const ApiModelEntity(
          modelProvider: 'anthropic',
          id: 'claude-3',
          name: 'Claude 3',
          limitContext: 200000,
          limitOutput: 4096,
          modalitiesInput: [],
          modalitiesOutput: [],
        ),
      ];
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(models: models),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(models: models),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        getModelsByProviderProvider(
          workspaceId: 'workspace',
          providerId: 'openai',
        ).future,
      );
      expect(result, hasLength(1));
      expect(result.firstOrNull?.id, 'gpt-4');
    });

    test('keeps all OpenAI models in the general catalog', () async {
      const models = [
        ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-5.5',
          name: 'GPT-5.5',
          limitContext: 400000,
          limitOutput: 128000,
          modalitiesInput: ['text'],
          modalitiesOutput: ['text'],
          supportsPriorityMode: true,
        ),
        ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-3.5-turbo',
          name: 'GPT-3.5 Turbo',
          limitContext: 16000,
          limitOutput: 4096,
          modalitiesInput: ['text'],
          modalitiesOutput: ['text'],
        ),
        ApiModelEntity(
          modelProvider: 'openai',
          id: 'gpt-5.5-spark',
          name: 'GPT-5.5 Spark',
          limitContext: 400000,
          limitOutput: 128000,
          modalitiesInput: ['text'],
          modalitiesOutput: ['text'],
          supportsPriorityMode: true,
        ),
      ];
      final container = ProviderContainer(
        overrides: [
          apiModelRepositoryProvider.overrideWithValue(
            _FakeApiModelRepository(models: models),
          ),
          modelCatalogStoreProvider.overrideWith(
            (_, _) async => _FakeApiModelRepository(models: models),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        getModelsByProviderProvider(
          workspaceId: 'workspace',
          providerId: 'openai',
        ).future,
      );

      expect(result.map((model) => model.id).toList(), [
        'gpt-5.5',
        'gpt-3.5-turbo',
        'gpt-5.5-spark',
      ]);
    });
  });
}
