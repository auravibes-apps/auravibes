import 'dart:async';

import 'package:auravibes_app/domain/entities/agent_list_query.dart';
import 'package:auravibes_app/domain/entities/skill_entity.dart';
import 'package:auravibes_app/features/agents/providers/agent_list_notifier.dart';
import 'package:auravibes_app/features/agents/screens/agents_screen.dart';
import 'package:auravibes_app/features/service_connections/models/connection_filter.dart';
import 'package:auravibes_app/features/service_connections/notifiers/connections_list_view_notifier.dart';
import 'package:auravibes_app/features/service_connections/screens/service_connections_screen.dart';
import 'package:auravibes_app/features/skills/notifiers/skills_list_view_notifier.dart';
import 'package:auravibes_app/features/skills/screens/skills_screen.dart';
import 'package:auravibes_app/features/tools/notifiers/tools_list_view_notifier.dart';
import 'package:auravibes_app/features/tools/screens/tools_screen.dart';
import 'package:auravibes_app/router/workspace_navigation.dart';
import 'package:auravibes_app/widgets/feature_destination_shell_scope.dart';
import 'package:auravibes_app/widgets/feature_destinations.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef _Choices = Map<String, String?>;
typedef _Binding = ({
  _Choices choices,
  void Function(Map<String, String>) restore,
});

/// Share menu choices without putting workspace search text in browser history.
class const ListRouteFilters({
  required final String workspaceId,
  required final Widget child,
  super.key,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _useFilters(context, GoRouterState.of(context).uri, _binding(ref));

    return child;
  }

  void _useFilters(BuildContext context, Uri uri, _Binding? binding) {
    final previous = useRef<Uri?>(null);
    useEffect(
      () => _schedule(context, (uri: uri, binding: binding), previous),
      [uri, ...?binding?.choices.values],
    );
  }

  _Binding? _binding(WidgetRef ref) => switch (child) {
    SkillsScreen() => _skills(ref),
    ToolsScreen() => _tools(ref),
    AgentsScreen() => _agents(ref),
    ServiceConnectionsScreen(:final view) when view != .connectors =>
      _connections(ref, view),
    _ => null,
  };

  _Binding _tools(WidgetRef ref) {
    final provider = toolsListViewProvider(workspaceId);
    final notifier = ref.read(provider.notifier);
    final sort = ref.watch(provider).sort;

    return (
      choices: {'sort': _sortName(sort)},
      restore: (query) => _restoreTools(notifier, query),
    );
  }

  _Binding _skills(WidgetRef ref) {
    final provider = skillsListViewProvider(workspaceId);
    final notifier = ref.read(provider.notifier);

    return (
      choices: _skillChoices(ref.watch(provider)),
      restore: (query) => _restoreSkills(notifier, query),
    );
  }

  _Binding? _agents(WidgetRef ref) {
    final provider = agentListProvider(workspaceId);
    final state = ref.watch(provider).value;
    if (state == null) return null;

    return _agentBinding(state, ref.read(provider.notifier));
  }

  _Binding _connections(WidgetRef ref, ConnectionDestination view) {
    final provider = connectionsListViewProvider(workspaceId, view);
    final notifier = ref.read(provider.notifier);

    return (
      choices: _connectionChoices(ref.watch(provider)),
      restore: (query) => _restoreConnections(notifier, view, query),
    );
  }
}

String? _sortName(Enum sort) => sort.name == 'name' ? null : sort.name;

void _restoreTools(ToolsListViewNotifier notifier, Map<String, String> query) {
  notifier.setSort(query['sort'] == 'enabled' ? .enabled : .name);
}

_Choices _skillChoices(SkillsListViewState state) => {
  'sort': _sortName(state.sort),
  'source': state.sourceFilter?.name,
  'enabled': state.enabledFilter?.toString(),
};

void _restoreSkills(
  SkillsListViewNotifier notifier,
  Map<String, String> query,
) {
  notifier
    ..setSourceFilter(SkillSource.values.asNameMap()[query['source']])
    ..setEnabledFilter(value: .tryParse(query['enabled'] ?? ''))
    ..setSort(query['sort'] == 'enabled' ? .enabled : .name);
}

_Binding _agentBinding(AgentListState state, AgentListNotifier notifier) => (
  choices: {'agentType': state.type?.name, 'status': state.status?.name},
  restore: (query) => notifier.setFilters(
    AgentListType.values.asNameMap()[query['agentType']],
    AgentListStatus.values.asNameMap()[query['status']],
  ),
);

_Choices _connectionChoices(ConnectionsListViewState state) => {
  'health': state.filter == .all ? null : state.filter.name,
  'kind': state.kind == .all ? null : state.kind.name,
  'oauth': state.oauthOnly ? 'true' : null,
};

void _restoreConnections(
  ConnectionsListViewNotifier notifier,
  ConnectionDestination view,
  Map<String, String> query,
) {
  final filters = ConnectionFilter.values.asNameMap();
  notifier
    ..setFilter(_health(filters[query['health']]))
    ..setKind(view == .overview ? _kind(filters[query['kind']]) : .all)
    ..setOauthOnly(value: query['oauth'] == 'true');
}

ConnectionFilter _health(ConnectionFilter? value) => switch (value) {
  .failed => .failed,
  .expiringSoon => .expiringSoon,
  .needsAuth => .needsAuth,
  _ => .all,
};

ConnectionFilter _kind(ConnectionFilter? value) => switch (value) {
  .modelProviders => .modelProviders,
  .connectors => .connectors,
  .mcpServers => .mcpServers,
  _ => .all,
};

typedef _Location = ({Uri uri, _Binding? binding});

VoidCallback? _schedule(
  BuildContext context,
  _Location location,
  ObjectRef<Uri?> previous,
) {
  final (:uri, :binding) = location;
  if (binding == null || FeatureDestinations.isMasterLocation(uri)) return null;

  final incoming = previous.value != uri;
  previous.value = uri;

  return _afterFrame(
    context,
    () => _sync(context, (uri: uri, binding: binding), incoming: incoming),
  );
}

VoidCallback _afterFrame(BuildContext context, VoidCallback sync) {
  var active = true;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (active && context.mounted) sync();
  });

  return () => active = false;
}

void _sync(
  BuildContext context,
  ({Uri uri, _Binding binding}) location, {
  required bool incoming,
}) {
  final (:uri, :binding) = location;
  final router = GoRouter.of(context);
  if (router.state.uri != uri) return;
  final query = uri.queryParameters;
  if (incoming && binding.choices.keys.any(query.containsKey)) {
    binding.restore(query);

    return;
  }
  _replace(router, uri, binding.choices);
}

void _replace(GoRouter router, Uri uri, _Choices choices) {
  final next = _withChoices(uri, choices);
  if (next == uri) return;

  unawaited(
    router.replace<void>(
      next.toString(),
      extra: const FeatureDestinationStackPush(),
    ),
  );
}

Uri _withChoices(Uri uri, _Choices choices) {
  return _replaceQuery(uri, {
    for (final entry in uri.queryParameters.entries)
      if (!choices.containsKey(entry.key)) entry.key: entry.value,
    for (final entry in choices.entries) entry.key: ?entry.value,
  });
}

Uri _replaceQuery(Uri uri, Map<String, String> query) {
  if (query.isNotEmpty) return uri.replace(queryParameters: query);

  return Uri(path: uri.path, fragment: uri.hasFragment ? uri.fragment : null);
}
