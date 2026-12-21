// Required: Existing thresholds and limits use numeric values.
// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/features/intro/notifiers/intro_session_notifier.dart';
import 'package:auravibes_app/features/workspaces/usecases/resolve_workspace_selection_usecase.dart';
import 'package:auravibes_app/providers/workspace_route_resolver.dart';
import 'package:auravibes_app/router/workspace_navigation.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/utils/change_notifier_with_code_gen_extension.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'workspace_route_resolver.dart';

part 'router_providers.g.dart';

/// Global route observer for listening to navigation events across the app.
///
/// This observer allows widgets to react to route changes, such as when
/// navigating between conversations within the same branch.
final routeObserverProvider = Provider<RouteObserver<ModalRoute<void>>>(
  (ref) => RouteObserver<ModalRoute<void>>(),
);

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final routeObserver = ref.read(routeObserverProvider);
  GoRouter.optionURLReflectsImperativeAPIs = true;

  return GoRouter(
    routes: $appRoutes,
    redirect: (context, state) => _resolveRedirect(ref, state.uri),
    initialLocation: '/',
    observers: [routeObserver],
    navigatorKey: rootNavigatorKey,
  );
}

Future<String?> _resolveRedirect(Ref ref, Uri uri) async {
  final selection = await ref
      .read(resolveWorkspaceSelectionUsecaseProvider)
      .call();
  if (selection == null) return null;

  final localRedirect = _localCloudRedirect(uri, selection);
  if (localRedirect != null) return localRedirect;

  return WorkspaceRouteResolver.resolveWorkspaceRedirect(
    uri,
    selection.workspaces,
    savedWorkspaceId: selection.savedWorkspaceId,
    activeIntro: ref.read(introSessionProvider),
  );
}

String? _localCloudRedirect(Uri uri, WorkspaceSelection selection) {
  if (AppEnvConfig.cloudEnabled || selection.workspaces.isEmpty) return null;
  final path = WorkspaceNavigation.path(uri);
  final fallback = _fallbackWorkspace(uri, selection);
  if (path
      case ['cloud-accounts', ...] || ['manage-workspaces', 'cloud', ...]) {
    return NewChatRoute(workspaceId: fallback).location;
  }
  if (path case ['manage-workspaces']
      when uri.queryParameters['view'] == 'connect') {
    return WorkspaceManagementRoute(workspaceId: fallback).location;
  }

  return null;
}

String _fallbackWorkspace(Uri uri, WorkspaceSelection selection) {
  final workspaceId = WorkspaceRouteResolver.matchWorkspaceId(uri);

  return selection.workspaces
          .where((item) => item.id == workspaceId)
          .firstOrNull
          ?.id ??
      selection.workspaces.first.id;
}

final routerInformationProvider = Provider<GoRouteInformationProvider>((ref) {
  final router = ref.watch(routerProvider);

  return ref.listenAndDisposeChangeNotifier(router.routeInformationProvider);
});

final currentRouteWorkspaceIdProvider = Provider<String?>((ref) {
  final _ = ref.watch(routerProvider);
  final routeInformationProvider = ref.watch(routerInformationProvider);

  return WorkspaceRouteResolver.matchWorkspaceId(
    routeInformationProvider.value.uri,
  );
});

// Top-level API/provider declarations are required by their consumers.
