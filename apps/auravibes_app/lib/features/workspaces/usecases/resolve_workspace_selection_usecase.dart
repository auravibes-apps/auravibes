import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/domain/enums/workspace_type.dart';
import 'package:auravibes_app/domain/repositories/workspace_selection_repository.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_selection.dart';
import 'package:auravibes_app/features/workspaces/providers/last_workspace_selection_repository_provider.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_repository_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export '../models/workspace_selection.dart';

part 'resolve_workspace_selection_usecase.g.dart';

class ResolveWorkspaceSelectionUsecase({
  required final Future<List<WorkspaceEntity>> Function() _loadWorkspaces,
  required final WorkspaceSelectionRepository _selectionRepository,
}) {
  final _logger = Logger('ResolveWorkspaceSelectionUsecase');

  Future<WorkspaceSelection?> call() async {
    final workspaces = await _loadWorkspaceList();
    if (workspaces == null) return null;

    final savedWorkspaceId = await _readValidSavedWorkspaceId(workspaces);
    final availableWorkspaces = AppEnvConfig.cloudEnabled
        ? workspaces
        : workspaces
              .where((workspace) => workspace.type != WorkspaceType.remote)
              .toList();

    return WorkspaceSelection(
      workspaces: availableWorkspaces,
      savedWorkspaceId:
          availableWorkspaces.any(
            (workspace) => workspace.id == savedWorkspaceId,
          )
          ? savedWorkspaceId
          : null,
    );
  }

  Future<String?> _readValidSavedWorkspaceId(
    List<WorkspaceEntity> workspaces,
  ) async {
    final savedWorkspaceId = await _readSavedWorkspaceId();
    if (savedWorkspaceId == null ||
        workspaces.any((workspace) => workspace.id == savedWorkspaceId)) {
      return savedWorkspaceId;
    }

    await _clearStaleSelection(savedWorkspaceId);

    return null;
  }

  Future<List<WorkspaceEntity>?> _loadWorkspaceList() async {
    try {
      return await _loadWorkspaces();
    } on Object catch (error, stackTrace) {
      _logger.severe(
        'Failed to load workspaces for route resolution',
        error,
        stackTrace,
      );

      return null;
    }
  }

  Future<String?> _readSavedWorkspaceId() async {
    try {
      return await _selectionRepository.read();
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Failed to read the saved workspace selection',
        error,
        stackTrace,
      );

      return null;
    }
  }

  Future<void> _clearStaleSelection(String workspaceId) async {
    try {
      await _selectionRepository.clearIfMatches(workspaceId);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Failed to clear the saved workspace selection',
        error,
        stackTrace,
      );
    }
  }
}

@Riverpod(keepAlive: true)
ResolveWorkspaceSelectionUsecase resolveWorkspaceSelectionUsecase(Ref ref) {
  return ResolveWorkspaceSelectionUsecase(
    loadWorkspaces: ref.watch(workspaceRepositoryProvider).getAllWorkspaces,
    selectionRepository: ref.watch(lastWorkspaceSelectionRepositoryProvider),
  );
}
