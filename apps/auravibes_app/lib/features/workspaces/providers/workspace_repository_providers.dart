// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/data/repositories/workspace_repository.dart';
import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/domain/enums/workspace_type.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:auravibes_app/services/encryption_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'workspace_repository_providers.g.dart';

@Riverpod(keepAlive: true)
WorkspaceRepository workspaceRepository(Ref ref) {
  final appDatabase = ref.watch(appDatabaseProvider);
  final attachmentFileStore = ref.watch(attachmentFileStoreProvider);

  return WorkspaceRepository(
    appDatabase,
    attachmentFileStore: attachmentFileStore,
    credentialErasure: .new(appDatabase, ref.watch(encryptionServiceProvider)),
  );
}

@Riverpod(keepAlive: true)
Stream<List<WorkspaceEntity>> allWorkspaces(Ref ref) {
  final repo = ref.watch(workspaceRepositoryProvider);

  return repo.watchAllWorkspaces().map(
    (workspaces) => AppEnvConfig.cloudEnabled
        ? workspaces
        : workspaces
              .where((workspace) => workspace.type != WorkspaceType.remote)
              .toList(),
  );
}

@riverpod
Future<WorkspaceEntity?> workspaceById(Ref ref, String workspaceId) =>
    ref.watch(workspaceRepositoryProvider).getWorkspaceById(workspaceId);
