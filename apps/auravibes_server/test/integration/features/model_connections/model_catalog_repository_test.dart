import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:auravibes_server/src/features/model_connections/repositories/model_catalog_repository.dart';
import 'package:auravibes_server/src/features/model_connections/services/models_dev_catalog_sync_service.dart';
import 'package:auravibes_server/src/features/workers/worker_coordinator_repository.dart';
import 'package:test/test.dart';

import '../../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('ModelCatalogRepository', (sessionBuilder, _) {
    final repository = ModelCatalogRepository();
    test('updates across batches without replacing identities', () async {
      final session = sessionBuilder.build();
      final lease = (await const WorkerCoordinatorRepository()
          .acquireCoordinator(
            session,
            ownerId: 'catalog-worker',
          ))!;
      final initial = _catalog(251, providers: 2);
      expect(
        await repository.replace(session, catalog: initial, coordinator: lease),
        isTrue,
      );
      final before = await repository.listModels(session);
      expect(before, hasLength(502));
      final provider = (await repository.listProviders(session)).first;
      final replacement = _catalog(252, name: 'New');
      expect(
        await repository.replace(
          session,
          catalog: replacement,
          coordinator: lease.copyWith(ownerId: 'stale'),
        ),
        isFalse,
      );
      expect(await repository.listModels(session), hasLength(502));
      expect(
        (await repository.listProviders(session)).first.name,
        provider.name,
      );
      expect(
        await repository.replace(
          session,
          catalog: replacement,
          coordinator: lease,
        ),
        isTrue,
      );
      final after = await repository.listModels(session);
      expect(after, hasLength(252));
      expect(after.every((model) => model.providerId == 'p0'), isTrue);
      final original = before.firstWhere(
        (model) => model.modelId == 'test-0' && model.providerId == 'p0',
      );
      final current = after.firstWhere((model) => model.modelId == 'test-0');
      expect(current.id, original.id);
      expect(current.createdAt, original.createdAt);
      expect(current.name, 'New');
      final updated = (await repository.listProviders(session)).single;
      expect(updated.id, provider.id);
      expect(updated.createdAt, provider.createdAt);
      expect(updated.name, 'New 0');
    });

    test('last existing duplicate wins and duplicate inserts fail', () async {
      final session = sessionBuilder.build();
      final lease = (await const WorkerCoordinatorRepository()
          .acquireCoordinator(
            session,
            ownerId: 'catalog-worker',
          ))!;
      expect(
        await repository.replace(
          session,
          catalog: _catalog(1),
          coordinator: lease,
        ),
        isTrue,
      );
      final duplicates = _catalog(1, duplicates: true);
      expect(
        await repository.replace(
          session,
          catalog: duplicates,
          coordinator: lease,
        ),
        isTrue,
      );
      expect((await repository.listModels(session)).single.name, 'Last');
      // Put repeated IDs on opposite sides of the write batch boundary.
      expect(
        await repository.replace(
          session,
          catalog: _catalog(251),
          coordinator: lease,
        ),
        isTrue,
      );
      expect(
        await repository.replace(
          session,
          catalog: _catalog(251, duplicates: true),
          coordinator: lease,
        ),
        isTrue,
      );
      expect(
        (await repository.listModels(session))
            .every((row) => row.name == 'Last'),
        isTrue,
      );
      final invalid = _catalog(252, duplicates: true);
      await expectLater(
        repository.replace(session, catalog: invalid, coordinator: lease),
        throwsA(isA<Exception>()),
      );
      expect(await repository.listModels(session), hasLength(251));
    });
  });
}

ModelsDevCatalog _catalog(
  int count, {
  int providers = 1,
  String name = 'Initial',
  bool duplicates = false,
}) {
  ModelsDevCatalogValue values(String label) => ModelsDevCatalogValue.parse({
    for (var j = 0; j < providers; j++)
      'p$j': {
        'id': 'p$j',
        'name': '$label $j',
        'models': {
          for (var i = 0; i < count; i++)
            'test-$i': {'id': 'test-$i', 'name': label},
        },
      },
  });
  final source = values(name);
  return ModelsDevCatalog.fromEngine(
    ModelsDevCatalogValue(
      providers: source.providers,
      models: [...source.models, if (duplicates) ...values('Last').models],
    ),
  );
}
