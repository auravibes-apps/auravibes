import 'package:serverpod/serverpod.dart';

import '../../../generated/protocol.dart';
import '../services/models_dev_catalog_sync_service.dart';

class ModelCatalogRepository {
  Future<bool> replace(
    Session session, {
    required ModelsDevCatalog catalog,
    required WorkerCoordinatorLease coordinator,
  }) async {
    try {
      await session.db.transaction((transaction) async {
        final now = DateTime.now().toUtc();
        final providers = await ApiModelProvider.db.find(
          session,
          transaction: transaction,
        );
        final models = await ApiModel.db.find(
          session,
          transaction: transaction,
        );
        final providersById = {
          for (final provider in providers) provider.providerId: provider,
        };
        final modelsByIdentity = {
          for (final model in models) (model.providerId, model.modelId): model,
        };

        for (final batch in _batches(catalog.providers)) {
          final providerWrites = _CatalogWrites<ApiModelProvider>();
          for (final provider in batch) {
            final existing = providersById[provider.id];
            final row = ApiModelProvider(
              id: existing?.id,
              providerId: provider.id,
              name: provider.name,
              type: provider.type,
              url: provider.url,
              documentationUrl: provider.documentationUrl,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            );
            providerWrites.add(row);
          }
          await providerWrites.write(session, transaction);
        }

        for (final batch in _batches(catalog.models)) {
          final modelWrites = _CatalogWrites<ApiModel>();
          for (final model in batch) {
            final existing = modelsByIdentity[(model.providerId, model.id)];
            final row = ApiModel(
              id: existing?.id,
              providerId: model.providerId,
              modelId: model.id,
              name: model.name,
              limitContext: model.limitContext,
              limitOutput: model.limitOutput,
              modalitiesInput: model.modalitiesInput,
              modalitiesOutput: model.modalitiesOutput,
              family: model.family,
              costInput: model.costInput,
              costCacheRead: model.costCacheRead,
              costOutput: model.costOutput,
              openWeights: model.openWeights,
              supportsReasoning: model.supportsReasoning,
              reasoningOptionsJson: model.reasoningOptionsJson,
              isCanonical: true,
              supportsPriorityMode: model.supportsPriorityMode,
              supportsToolCalls: model.supportsToolCalls,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            );
            modelWrites.add(row);
          }
          await modelWrites.write(session, transaction);
        }

        final catalogModelIdentities = {
          for (final model in catalog.models) (model.providerId, model.id),
        };
        final removed = models.where(
          (model) => !catalogModelIdentities.contains((
            model.providerId,
            model.modelId,
          )),
        );
        for (final batch in _batches(removed.toList())) {
          await ApiModel.db.delete(session, batch, transaction: transaction);
        }

        final catalogProviderIds = {
          for (final provider in catalog.providers) provider.id,
        };
        final staleProviders = providers.where(
          (provider) => !catalogProviderIds.contains(provider.providerId),
        );
        for (final batch in _batches(staleProviders.toList())) {
          await ApiModelProvider.db.delete(
            session,
            batch,
            transaction: transaction,
          );
        }

        final lease = await WorkerCoordinatorLease.db.findFirstRow(
          session,
          where: (table) => table.key.equals('global'),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );
        final databaseNow = await session.db.unsafeQuery(
          'SELECT clock_timestamp() AS "now"',
          transaction: transaction,
        );
        if (lease == null ||
            lease.ownerId != coordinator.ownerId ||
            lease.fencingToken != coordinator.fencingToken ||
            !lease.expiresAt.isAfter(
              databaseNow.first.toColumnMap()['now']! as DateTime,
            )) {
          throw const _StaleCoordinator();
        }
      });
      return true;
    } on _StaleCoordinator {
      return false;
    }
  }

  Future<List<ApiModelProvider>> listProviders(Session session) =>
      ApiModelProvider.db.find(
        session,
        orderBy: (table) => table.name,
      );

  Future<List<ApiModel>> listModels(
    Session session, {
    String? providerId,
  }) => ApiModel.db.find(
    session,
    where: providerId == null
        ? null
        : (table) => table.providerId.equals(providerId),
    orderByList: (table) => [table.providerId, table.name, table.modelId],
  );
}

class _CatalogWrites<T extends TableRow> {
  final _inserts = <T>[];
  final _updates = <Object, T>{};

  void add(T row) {
    final id = row.id;
    if (id == null) {
      _inserts.add(row);
      return;
    }
    // PostgreSQL must see only one update per ID. The last input wins.
    _updates[id] = row;
  }

  Future<void> write(Session session, Transaction transaction) async {
    if (_inserts.isNotEmpty) {
      await session.db.insert<T>(
        _inserts,
        transaction: transaction,
        noReturn: true,
      );
    }
    if (_updates.isNotEmpty) {
      await session.db.update<T>(
        _updates.values.toList(),
        transaction: transaction,
        noReturn: true,
      );
    }
  }
}

Iterable<List<T>> _batches<T>(List<T> models) sync* {
  const size = 250;
  for (var start = 0; start < models.length; start += size) {
    yield models.sublist(start, (start + size).clamp(0, models.length));
  }
}

class const _StaleCoordinator() implements Exception;
