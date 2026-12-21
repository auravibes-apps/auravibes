import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/domain/enums/workspace_type.dart';

abstract final class WorkspaceVisibility {
  static List<WorkspaceEntity> filter(List<WorkspaceEntity> workspaces) =>
      AppEnvConfig.cloudEnabled
      ? workspaces
      : workspaces.where((item) => item.type != WorkspaceType.remote).toList();
}
