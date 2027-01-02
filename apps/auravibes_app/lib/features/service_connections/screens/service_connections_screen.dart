// Required: Feature widgets keep closely related private widgets together.

import 'dart:async';

import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/domain/entities/mcp_connection_test_summary.dart';
import 'package:auravibes_app/features/models/notifiers/model_catalog_sync_notifier.dart';
import 'package:auravibes_app/features/models/providers/api_model_repository_providers.dart';
import 'package:auravibes_app/features/service_connections/models/connection_filter.dart';
import 'package:auravibes_app/features/service_connections/models/mcp_connection_diagnostic_report.dart';
import 'package:auravibes_app/features/service_connections/models/mcp_connection_test_result.dart';
import 'package:auravibes_app/features/service_connections/models/service_connection_list_item.dart';
import 'package:auravibes_app/features/service_connections/notifiers/connections_list_view_notifier.dart';
import 'package:auravibes_app/features/service_connections/providers/service_connections_provider.dart';
import 'package:auravibes_app/features/service_connections/screens/connector_catalog_screen.dart';
import 'package:auravibes_app/features/service_connections/usecases/service_connections_action_usecase.dart';
import 'package:auravibes_app/features/service_connections/usecases/test_mcp_connection_usecase.dart';
import 'package:auravibes_app/features/service_connections/widgets/mcp_catalog_browser.dart';
import 'package:auravibes_app/features/tools/widgets/add_mcp_modal.dart';
import 'package:auravibes_app/features/tools/widgets/mcp_error_details.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_access_provider.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/workspace_navigation.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/widgets/adaptive_master_detail_layout.dart';
import 'package:auravibes_app/widgets/app_filter_sheet_button.dart';
import 'package:auravibes_app/widgets/app_screen.dart';
import 'package:auravibes_app/widgets/bottom_padding.dart';
import 'package:auravibes_app/widgets/feature_destination_app_bar.dart';
import 'package:auravibes_app/widgets/feature_destinations.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

final _logger = Logger('service_connections_screen');
const _mcpCredentialsDeleteError =
    'MCP credentials cannot be deleted from this screen.';
const _overviewFilterOptionCount = 4;
const _connectionMetadataMaxLines = 2;
const _connectionFiltersInlineBreakpoint = 720.0;
const _deleteConfirmationActions = AuraConfirmDialogActions(
  confirmLabel: TextLocale(LocaleKeys.common_delete),
  cancelLabel: TextLocale(LocaleKeys.common_cancel),
);

typedef _ConnectionFilterOptionData = ({
  ConnectionFilter value,
  String titleKey,
});

typedef _DeleteErrorRequest = ({
  BuildContext context,
  ServiceConnectionListItem connection,
  Object error,
  StackTrace stackTrace,
});

class _McpActionRequest {
  const new({
    required this.context,
    required this.ref,
    required this.connection,
    required this.serverId,
    required this.actionName,
    required this.successKey,
    required this.errorKey,
    required this.action,
  });

  new _reconnect({
    required BuildContext context,
    required WidgetRef ref,
    required ServiceConnectionListItem connection,
    required String serverId,
  }) : this(
         context: context,
         ref: ref,
         connection: connection,
         serverId: serverId,
         actionName: 'reconnect',
         successKey: LocaleKeys.service_connections_action_reconnect_success,
         errorKey: LocaleKeys.service_connections_action_reconnect_error,
         action: (usecase) => usecase.reconnectMcpServer(serverId),
       );

  new _refresh({
    required BuildContext context,
    required WidgetRef ref,
    required ServiceConnectionListItem connection,
    required String serverId,
  }) : this(
         context: context,
         ref: ref,
         connection: connection,
         serverId: serverId,
         actionName: 'token refresh',
         successKey: LocaleKeys.service_connections_action_refresh_success,
         errorKey: LocaleKeys.service_connections_action_refresh_error,
         action: (usecase) =>
             _refreshMcpCredential(usecase, connection, serverId),
       );

  final BuildContext context;
  final WidgetRef ref;
  final ServiceConnectionListItem connection;
  final String serverId;
  final String actionName;
  final String successKey;
  final String errorKey;
  final Future<void> Function(ServiceConnectionsActionUsecase usecase) action;
}

const _connectionFilterData = <_ConnectionFilterOptionData>[
  (value: .all, titleKey: LocaleKeys.service_connections_filter_all),
  (
    value: .modelProviders,
    titleKey: LocaleKeys.service_connections_filter_model_providers,
  ),
  (
    value: .connectors,
    titleKey: LocaleKeys.service_connections_filter_connectors,
  ),
  (
    value: .mcpServers,
    titleKey: LocaleKeys.service_connections_filter_mcp_servers,
  ),
  (value: .oauth, titleKey: LocaleKeys.service_connections_filter_oauth),
  (value: .failed, titleKey: LocaleKeys.service_connections_filter_failed),
  (
    value: .expiringSoon,
    titleKey: LocaleKeys.service_connections_filter_expiring,
  ),
  (
    value: .needsAuth,
    titleKey: LocaleKeys.service_connections_filter_needs_auth,
  ),
];

class const ServiceConnectionsScreen({
  required final String workspaceId,
  super.key,
  final ConnectionDestination view = .overview,
}) extends ConsumerWidget {
  static const _tagSpacing = 6.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionsAsync = ref.watch(serviceConnectionsProvider(workspaceId));
    ref.listen(
      serviceConnectionsProvider(workspaceId),
      (_, next) => _logServiceConnectionsLoadError(workspaceId, next),
    );

    return _ServiceConnectionsView(
      view: view,
      connectionsAsync: connectionsAsync,
      onAddConnection: _addConnectionAction(context, ref),
      workspaceId: workspaceId,
    );
  }

  VoidCallback? _addConnectionAction(BuildContext context, WidgetRef ref) =>
      ref.watch(canManageWorkspaceProvider(workspaceId))
      ? () => _openCreateConnection(context, workspaceId, view)
      : null;
}

bool _canSyncModelCatalog(AsyncValue<WorkspaceSession> session) =>
    switch (session) {
      AsyncData(:final value) => value.cloud == null,
      AsyncLoading() || AsyncError() => false,
    };

Future<void> _syncModelCatalog(
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
) async {
  final wasSuccessful = await _performModelCatalogSync(
    context,
    ref,
    workspaceId,
  );
  if (!context.mounted || wasSuccessful != true) return;

  _showModelCatalogSyncResult(context);
}

Future<bool?> _performModelCatalogSync(
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
) async {
  if (ref.read(modelCatalogSyncNotifierProvider).isSyncing) return null;

  try {
    await ref.read(modelCatalogSyncNotifierProvider.notifier).retryManually();
    if (context.mounted) {
      ref.invalidate(apiModelProvidersProvider(workspaceId: workspaceId));
    }

    return true;
  } on Object catch (error, stackTrace) {
    _logger.warning('Model catalog sync failed', error, stackTrace);

    return false;
  }
}

void _showModelCatalogSyncResult(BuildContext context) {
  final _ = AuraSnackBars.show(
    context: context,
    content: const TextLocale(LocaleKeys.models_screens_catalog_sync_success),
    variant: .success,
  );
}

void _logServiceConnectionsLoadError(
  String workspaceId,
  AsyncValue<List<ServiceConnectionListItem>> value,
) {
  if (value case AsyncError(:final error, :final stackTrace)) {
    _logServiceConnectionsError(workspaceId, error, stackTrace);
  }
}

void _logServiceConnectionsError(
  String workspaceId,
  Object error,
  StackTrace stackTrace,
) => _logger.severe(
  'Service connections load failed for workspace $workspaceId',
  error,
  stackTrace,
);

void _openCreateConnection(
  BuildContext context,
  String workspaceId,
  ConnectionDestination view,
) {
  if (view == .services) {
    unawaited(
      AppEnvConfig.cloudEnabled
          ? _openMcpCatalog(context, workspaceId)
          : AddMcpModal.show(context, workspaceId: workspaceId),
    );

    return;
  }
  unawaited(
    FeatureDestinations.push<bool>(
      context,
      ServiceConnectionCreateRoute(
        workspaceId: workspaceId,
        type: switch (view) {
          .providers => 'modelProvider',
          .credentials => 'connector',
          _ => null,
        },
      ).location,
    ),
  );
}

Future<void> _openMcpCatalog(BuildContext context, String workspaceId) async {
  final installed = await McpCatalogBrowser.show(context, workspaceId);
  if (installed != true || !context.mounted) return;
  final _ = AuraSnackBars.show(
    context: context,
    content: const TextLocale(LocaleKeys.mcp_catalog_install_success),
    variant: .success,
  );
}

class const _ServiceConnectionsView({
  required final ConnectionDestination view,
  required final AsyncValue<List<ServiceConnectionListItem>> connectionsAsync,
  required final VoidCallback? onAddConnection,
  required final String workspaceId,
}) extends StatelessWidget {
  List<FeatureNavigationDestination> get _destinations =>
      FeatureDestinations.connections(workspaceId);

  String get _selectedLocation =>
      FeatureDestinations.connectionLocation(workspaceId, view);

  bool get _hasVisibleConnections =>
      _connectionsValue(connectionsAsync)
          ?.any((connection) => _matchesView(connection, view)) ??
      false;

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      child: AdaptiveMasterDetailLayout(
        destinations: _destinations,
        selectedLocation: _selectedLocation,
        child: _ServiceConnectionsBody(
          workspaceId: workspaceId,
          view: view,
          connectionsAsync: connectionsAsync,
          onAddConnection: onAddConnection,
        ),
      ),
      appBar: _ServiceConnectionsAppBar(
        onAddConnection: _hasVisibleConnections ? onAddConnection : null,
        workspaceId: workspaceId,
        view: view,
        destinations: _destinations,
        selectedLocation: _selectedLocation,
      ),
      constrainContentWidth: false,
    );
  }
}

class const _ServiceConnectionsBody({
  required final String workspaceId,
  required final ConnectionDestination view,
  required final AsyncValue<List<ServiceConnectionListItem>> connectionsAsync,
  required final VoidCallback? onAddConnection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: _ServiceConnectionsContent(
            workspaceId: workspaceId,
            view: view,
            connectionsAsync: connectionsAsync,
            onAddConnection: onAddConnection,
          ),
        ),
      ],
    );
  }
}

class const _ServiceConnectionsContent({
  required final String workspaceId,
  required final ConnectionDestination view,
  required final AsyncValue<List<ServiceConnectionListItem>> connectionsAsync,
  required final VoidCallback? onAddConnection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (view == .connectors) {
      return ConnectorCatalogScreen(workspaceId: workspaceId);
    }

    final connections = _connectionsValue(connectionsAsync);
    if (connections == null) {
      return _ConnectionsLoadState(
        isLoading: connectionsAsync.isLoading,
        workspaceId: workspaceId,
      );
    }

    return _ConnectionsList(
      workspaceId: workspaceId,
      view: view,
      connections: connections
          .where((connection) => _matchesView(connection, view))
          .toList(),
      onAddConnection: onAddConnection,
    );
  }
}

class const _ConnectionsLoadState({
  required final bool isLoading,
  required final String workspaceId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: _ConnectionsLoadStateContent(
      isLoading: isLoading,
      workspaceId: workspaceId,
    ),
  );
}

class const _ConnectionsLoadStateContent({
  required final bool isLoading,
  required final String workspaceId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => isLoading
      ? const AuraSpinner()
      : _ConnectionsLoadFailure(workspaceId: workspaceId);
}

class const _ConnectionsLoadFailure({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AuraColumn(
    children: [
      const _ConnectionsLoadError(),
      AuraButton(
        onPressed: () =>
            ref.invalidate(serviceConnectionsProvider(workspaceId)),
        child: const TextLocale(LocaleKeys.route_state_retry),
      ),
      AuraButton(
        onPressed: () => NewChatRoute(workspaceId: workspaceId).go(context),
        child: const TextLocale(LocaleKeys.connection_setup_return_workspace),
      ),
    ],
  );
}

const _syncStatusPadding = AuraEdgeInsetsGeometry.symmetric(
  horizontal: .md,
  vertical: .sm,
);

class const _ModelCatalogSyncStatus() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(modelCatalogSyncNotifierProvider);
    final lastAttemptAt = state.lastAttemptAt;
    if (lastAttemptAt == null) return const SizedBox.shrink();

    return AuraPadding(
      child: _ModelCatalogSyncStatusRows(
        isSyncing: state.isSyncing,
        hasFailure: state.failure != null,
        lastAttemptAt: lastAttemptAt,
        lastSuccessfulSyncAt: state.lastSuccessfulSyncAt,
      ),
      padding: _syncStatusPadding,
    );
  }
}

class const _ModelCatalogSyncStatusRows({
  required final bool isSyncing,
  required final bool hasFailure,
  required final DateTime lastAttemptAt,
  required final DateTime? lastSuccessfulSyncAt,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Column(
    crossAxisAlignment: .start,
    children: [
      if (isSyncing)
        _ModelCatalogSyncStatusRow(
          labelKey: LocaleKeys.models_screens_catalog_sync_tooltip,
          timestamp: lastAttemptAt,
        ),
      if (hasFailure)
        _ModelCatalogSyncStatusRow(
          labelKey: LocaleKeys.models_screens_catalog_sync_error,
          timestamp: lastAttemptAt,
        ),
      if (lastSuccessfulSyncAt case final timestamp?)
        _ModelCatalogSyncStatusRow(
          labelKey: LocaleKeys.service_connections_metadata_last_refreshed_at,
          timestamp: timestamp,
        ),
    ],
  );
}

class const _ModelCatalogSyncStatusRow({
  required final String labelKey,
  required final DateTime timestamp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final formattedTimestamp =
        '${localizations.formatMediumDate(timestamp)} '
        '${localizations.formatTimeOfDay(.fromDateTime(timestamp))}';

    return Row(
      children: [
        Expanded(child: TextLocale(labelKey)),
        const AuraSizedBox(width: .sm),
        Text(formattedTimestamp),
      ],
    );
  }
}

List<ServiceConnectionListItem>? _connectionsValue(
  AsyncValue<List<ServiceConnectionListItem>> value,
) => switch (value) {
  AsyncData(:final value) => value,
  AsyncLoading(value: final value?, hasValue: true) => value,
  AsyncLoading() => null,
  AsyncError() => null,
};

class const _ConnectionsLoadError() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const AuraText(
    child: TextLocale(LocaleKeys.service_connections_load_error),
    tint: .error,
  );
}

class const _ServiceConnectionsAppBar({
  required final VoidCallback? onAddConnection,
  required final String workspaceId,
  required final ConnectionDestination view,
  required final List<FeatureNavigationDestination> destinations,
  required final String selectedLocation,
}) extends StatelessWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ServiceConnectionsAppBarContent(
      onAddConnection: onAddConnection,
      workspaceId: workspaceId,
      view: view,
      destinations: destinations,
      selectedLocation: selectedLocation,
      isCompact: constraints.maxWidth < 600,
    ),
  );
}

class const _ServiceConnectionsAppBarContent({
  required final VoidCallback? onAddConnection,
  required final String workspaceId,
  required final ConnectionDestination view,
  required final List<FeatureNavigationDestination> destinations,
  required final String selectedLocation,
  required final bool isCompact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FeatureDestinationAppBar(
    destinations: destinations,
    selectedLocation: selectedLocation,
    masterTitleKey: LocaleKeys.navigation_connections,
    actions: [
      if (view != .connectors)
        _ConnectionsAppBarActions(
          workspaceId: workspaceId,
          view: view,
          onAddConnection: onAddConnection,
          isCompact: isCompact,
        ),
    ],
  );
}

class const _ConnectionsAppBarActions({
  required final String workspaceId,
  required final ConnectionDestination view,
  required final VoidCallback? onAddConnection,
  required final bool isCompact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraRow(
    children: [
      _SyncModelCatalogButton(workspaceId: workspaceId),
      if (AppEnvConfig.cloudEnabled && view != .services)
        _BrowseMcpCatalogButton(workspaceId: workspaceId),
      if (onAddConnection case final add?)
        _ConnectionsAddButton(onPressed: add, isCompact: isCompact),
    ],
    spacing: .none,
    mainAxisSize: .min,
  );
}

class const _BrowseMcpCatalogButton({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canManageWorkspaceProvider(workspaceId))) {
      return const SizedBox.shrink();
    }

    return AuraIconButton(
      icon: Icons.hub_outlined,
      onPressed: () => unawaited(_openMcpCatalog(context, workspaceId)),
      tooltip: LocaleKeys.mcp_catalog_browse.tr(context: context),
    );
  }
}

class const _SyncModelCatalogButton({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionForRouteProvider(workspaceId));
    if (!_canSyncModelCatalog(session)) return const SizedBox.shrink();

    return _SyncModelCatalogControl(workspaceId: workspaceId);
  }
}

class const _SyncModelCatalogControl({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSyncing = ref.watch(modelCatalogSyncNotifierProvider).isSyncing;

    return _ModelCatalogSyncIconButton(
      onPressed: () => unawaited(_syncModelCatalog(context, ref, workspaceId)),
      isSyncing: isSyncing,
    );
  }
}

class const _ModelCatalogSyncIconButton({
  required final VoidCallback onPressed,
  required final bool isSyncing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraIconButton.custom(
    child: isSyncing
        ? const AuraSpinner(size: .small)
        : const AuraIcon(Icons.sync),
    onPressed: isSyncing ? null : onPressed,
    disabled: isSyncing,
    identifier: 'service_connections_sync',
    tooltip: LocaleKeys.models_screens_catalog_sync_tooltip.tr(
      context: context,
    ),
  );
}

class const _ConnectionsAddButton({
  required final VoidCallback onPressed,
  required final bool isCompact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = LocaleKeys.service_connections_add.tr(context: context);
    if (isCompact) {
      return AuraIconButton(
        icon: Icons.add,
        onPressed: onPressed,
        identifier: 'service_connections_add',
        tooltip: label,
      );
    }

    return AuraButton(
      onPressed: onPressed,
      child: const TextLocale(LocaleKeys.service_connections_add),
      identifier: 'service_connections_add',
      semanticLabel: label,
    );
  }
}

class const _ConnectionsList({
  required final String workspaceId,
  required final ConnectionDestination view,
  required final List<ServiceConnectionListItem> connections,
  required final VoidCallback? onAddConnection,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = connectionsListViewProvider(workspaceId, view);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    return _ConnectionsListLayout(
      workspaceId: workspaceId,
      view: view,
      connections: connections,
      onAddConnection: onAddConnection,
      state: state,
      notifier: notifier,
    );
  }
}

class const _ConnectionsListLayout({
  required final String workspaceId,
  required final ConnectionDestination view,
  required final List<ServiceConnectionListItem> connections,
  required final VoidCallback? onAddConnection,
  required final ConnectionsListViewState state,
  required final ConnectionsListViewNotifier notifier,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: _ConnectionsListResult(
          layout: this,
          key: ValueKey((workspaceId: workspaceId, view: view)),
        ),
      ),
    ],
  );
}

List<ServiceConnectionListItem> _connectionsForList(
  List<ServiceConnectionListItem> connections,
  ConnectionFilter kind,
  bool oauthOnly,
) => connections
    .where(
      (item) =>
          _matchesConnectionFilter(item, kind) &&
          (!oauthOnly || _isOauthConnection(item)),
    )
    .toList();

class const _ConnectionListFilters({
  required final ConnectionDestination view,
  required final ConnectionFilter kind,
  required final bool oauthOnly,
  required final ValueChanged<ConnectionFilter> onKindChanged,
  required final ValueChanged<bool> onOauthOnlyChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraPadding(
    child: AuraColumn(
      children: [
        if (view == .overview)
          _ConnectionKindFilter(value: kind, onChanged: onKindChanged),
        _OAuthOnlyFilter(value: oauthOnly, onChanged: onOauthOnlyChanged),
      ],
    ),
    padding: const .symmetric(horizontal: .md),
  );

  static List<AuraDropdownOption<ConnectionFilter>>
  _overviewConnectionFilterOptions() => [
    for (final option in _connectionFilterData.take(_overviewFilterOptionCount))
      AuraDropdownOption(
        value: option.value,
        child: TextLocale(option.titleKey),
      ),
  ];
}

class const _ConnectionKindFilter({
  required final ConnectionFilter value,
  required final ValueChanged<ConnectionFilter> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraDropdownSelector<ConnectionFilter>(
    options: _ConnectionListFilters._overviewConnectionFilterOptions(),
    value: value,
    onChanged: (value) => _selectConnectionKind(value, onChanged),
    label: const TextLocale('connection_setup.kind'),
  );
}

class const _OAuthOnlyFilter({
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraCheckboxListTile(
    value: value,
    onChanged: onChanged,
    title: const TextLocale(LocaleKeys.service_connections_filter_oauth),
  );
}

void _selectConnectionKind(
  ConnectionFilter? value,
  ValueChanged<ConnectionFilter> onChanged,
) {
  if (value != null) onChanged(value);
}

class const _ConnectionsListResult({
  required final _ConnectionsListLayout layout,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      _ConnectionsListResultView(layout: layout, key: key);
}

class const _ConnectionsListResultView({
  required final _ConnectionsListLayout layout,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => layout.connections.isEmpty
      ? Column(
          children: [
            const _ModelCatalogSyncStatus(),
            Expanded(
              child: _EmptyConnections(onAddConnection: layout.onAddConnection),
            ),
          ],
        )
      : _ConnectionsListContent.fromLayout(layout, key: key);
}

bool _matchesView(
  ServiceConnectionListItem connection,
  ConnectionDestination view,
) => switch (view) {
  .overview => true,
  .connectors => false,
  .providers => connection.kind == .modelProvider,
  .services => connection.kind == .mcpServer,
  .credentials => connection.kind == .connector,
  .tools => false,
};

class const _EmptyConnections({required final VoidCallback? onAddConnection})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Center(child: _EmptyConnectionsContent(onAddConnection: onAddConnection));
}

class const _EmptyConnectionsContent({
  required final VoidCallback? onAddConnection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      const _EmptyConnectionsIntro(),
      _ConnectionsAddAction(onPressed: onAddConnection),
    ],
    mainAxisAlignment: .center,
  );
}

class const _EmptyConnectionsIntro() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const AuraColumn(
    children: [
      AuraIcon(Icons.hub_outlined, size: .extraLarge),
      _EmptyConnectionsCopy(),
    ],
    mainAxisSize: .min,
  );
}

class const _EmptyConnectionsCopy() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const AuraColumn(
    children: [
      AuraText(
        child: TextLocale(LocaleKeys.service_connections_empty_title),
        style: .heading3,
      ),
      AuraText(
        child: TextLocale(LocaleKeys.service_connections_empty_subtitle),
        textAlign: .center,
      ),
    ],
    mainAxisSize: .min,
  );
}

class const _ConnectionsAddAction({required final VoidCallback? onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final callback = onPressed;
    if (callback == null) return const SizedBox.shrink();

    return AuraButton(
      onPressed: callback,
      child: const TextLocale(LocaleKeys.service_connections_add),
      identifier: 'service_connections_empty_add',
    );
  }
}

class const _ConnectionsListContent({
  required final _ConnectionsListLayout layout,
  super.key,
}) extends StatelessWidget {
  factory fromLayout(_ConnectionsListLayout layout, {Key? key}) =>
      _ConnectionsListContent(layout: layout, key: key);

  @override
  Widget build(BuildContext context) =>
      _ConnectionsListContentLayout(layout: layout);
}

class const _ConnectionsListContentLayout({
  required final _ConnectionsListLayout layout,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      _ConnectionSearchInput(
        searchQuery: layout.state.searchQuery,
        onChanged: layout.notifier.setSearchQuery,
      ),
      _ConnectionResponsiveFilterControl(layout: layout),
      const _ModelCatalogSyncStatus(),
      Expanded(child: _ConnectionsListTab(layout: layout)),
    ],
  );
}

class const _ConnectionResponsiveFilterControl({
  required final _ConnectionsListLayout layout,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ConnectionResponsiveFilterContent(
      layout: layout,
      isCompact: constraints.maxWidth < _connectionFiltersInlineBreakpoint,
    ),
  );
}

class const _ConnectionResponsiveFilterContent({
  required final _ConnectionsListLayout layout,
  required final bool isCompact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => isCompact
      ? AppFilterSheetButton(
          activeFilterCount: _connectionActiveFilterCount(layout),
          filtersBuilder: (_) => _ConnectionFilterFields(
            workspaceId: layout.workspaceId,
            view: layout.view,
          ),
          onClearFilters: layout.notifier.clearFilters,
        )
      : _ConnectionFilterFields(
          workspaceId: layout.workspaceId,
          view: layout.view,
        );
}

class const _ConnectionsListTab({required final _ConnectionsListLayout layout})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _ConnectionsTab(
    connections: _connectionsForList(
      layout.connections,
      layout.state.kind,
      layout.state.oauthOnly,
    ),
    onAddConnection: layout.onAddConnection,
    filter: layout.state.filter,
    searchQuery: layout.state.searchQuery,
    onClearSearch: () => layout.notifier.setSearchQuery(''),
  );
}

int _connectionActiveFilterCount(_ConnectionsListLayout layout) =>
    (layout.state.filter == .all ? 0 : 1) +
    (layout.view == .overview && layout.state.kind != .all ? 1 : 0) +
    (layout.state.oauthOnly ? 1 : 0);

class const _ConnectionFilterFields({
  required final String workspaceId,
  required final ConnectionDestination view,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = connectionsListViewProvider(workspaceId, view);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    return _ConnectionFilterFieldsContent(
      view: view,
      state: state,
      notifier: notifier,
    );
  }
}

class const _ConnectionFilterFieldsContent({
  required final ConnectionDestination view,
  required final ConnectionsListViewState state,
  required final ConnectionsListViewNotifier notifier,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      _ConnectionFilterSelector(
        value: state.filter,
        onChanged: notifier.setFilter,
      ),
      _ConnectionListFilters(
        view: view,
        kind: state.kind,
        oauthOnly: state.oauthOnly,
        onKindChanged: notifier.setKind,
        onOauthOnlyChanged: (value) => notifier.setOauthOnly(value: value),
      ),
    ],
  );
}

class const _ConnectionSearchInput({
  required final String searchQuery,
  required final ValueChanged<String> onChanged,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.auraTheme.fromSpacing(.md)),
    child: _ConnectionSearchField(
      searchQuery: searchQuery,
      onChanged: onChanged,
    ),
  );
}

class const _ConnectionSearchField({
  required final String searchQuery,
  required final ValueChanged<String> onChanged,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: searchQuery);
    useEffect(() => _syncSearchText(controller, searchQuery), [searchQuery]);

    return _ConnectionSearchTextField(
      controller: controller,
      onChanged: onChanged,
    );
  }

  static Dispose? _syncSearchText(
    TextEditingController controller,
    String searchQuery,
  ) {
    if (controller.text != searchQuery) controller.text = searchQuery;

    return null;
  }
}

class const _ConnectionSearchTextField({
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraInput(
    key: const ValueKey<String>('service_connections_search'),
    controller: controller,
    placeholder: const TextLocale(
      LocaleKeys.service_connections_search_placeholder,
    ),
    prefixIcon: const AuraIcon(Icons.search),
    size: .small,
    textInputAction: .search,
    onChanged: onChanged,
  );
}

class const _ConnectionFilterSelector({
  required final ConnectionFilter value,
  required final ValueChanged<ConnectionFilter> onChanged,
}) extends StatelessWidget {
  static final List<AuraDropdownOption<ConnectionFilter>> _healthFilterOptions =
      [
        for (final option in _connectionFilterData)
          if (_healthConnectionFilters.contains(option.value))
            AuraDropdownOption(
              value: option.value,
              child: TextLocale(option.titleKey),
            ),
      ];

  @override
  Widget build(BuildContext context) {
    return AuraPadding(
      child: AuraDropdownSelector<ConnectionFilter>(
        options: _healthFilterOptions,
        value: value,
        onChanged: (value) => _selectConnectionKind(value, onChanged),
        label: const TextLocale('connection_setup.health'),
      ),
      padding: const .symmetric(horizontal: .md),
    );
  }
}

const Set<ConnectionFilter> _healthConnectionFilters = {
  ConnectionFilter.all,
  ConnectionFilter.failed,
  ConnectionFilter.expiringSoon,
  ConnectionFilter.needsAuth,
};

bool _matchesConnectionFilter(
  ServiceConnectionListItem connection,
  ConnectionFilter filter,
) => switch (filter) {
  .all => true,
  .modelProviders ||
  .connectors ||
  .mcpServers => _matchesConnectionKind(connection, filter),
  .oauth => _isOauthConnection(connection),
  .failed ||
  .expiringSoon ||
  .needsAuth => _matchesConnectionStatus(connection, filter),
};

bool _matchesConnectionKind(
  ServiceConnectionListItem connection,
  ConnectionFilter filter,
) => switch (filter) {
  .modelProviders => connection.kind == .modelProvider,
  .connectors => connection.kind == .connector,
  .mcpServers => connection.kind == .mcpServer,
  _ => false,
};

bool _isOauthConnection(ServiceConnectionListItem connection) =>
    connection.authenticationType?.toLowerCase().contains('oauth') ?? false;

bool _matchesConnectionStatus(
  ServiceConnectionListItem connection,
  ConnectionFilter filter,
) => switch (filter) {
  .failed => connection.displayStatus == .failed,
  .expiringSoon => connection.displayStatus == .expiringSoon,
  .needsAuth => connection.displayStatus == .needsReauth,
  _ => false,
};

Iterable<String?> _connectionSearchValues(
  ServiceConnectionListItem connection,
) => [
  connection.name,
  connection.serviceName,
  connection.authenticationType,
  ...connection.metadataValues.map((value) => value.value),
];

List<ServiceConnectionListItem> _filterConnections(
  List<ServiceConnectionListItem> connections,
  ConnectionFilter filter,
  String searchQuery,
) {
  final normalizedQuery = _normalizeSearchQuery(searchQuery);

  return connections
      .where(
        (connection) =>
            _matchesConnectionFilter(connection, filter) &&
            _matchesConnectionSearch(connection, normalizedQuery),
      )
      .toList();
}

String _normalizeSearchQuery(String searchQuery) =>
    searchQuery.trim().toLowerCase();

bool _matchesConnectionSearch(
  ServiceConnectionListItem connection,
  String normalizedQuery,
) {
  if (normalizedQuery.isEmpty) return true;

  return _connectionSearchValues(connection)
      .any((value) => value?.toLowerCase().contains(normalizedQuery) ?? false);
}

class const _ConnectionsTab({
  required final List<ServiceConnectionListItem> connections,
  required final VoidCallback? onAddConnection,
  required final ConnectionFilter filter,
  required final String searchQuery,
  required final VoidCallback onClearSearch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final visibleConnections = _filterConnections(
      connections,
      filter,
      searchQuery,
    );

    if (visibleConnections.isEmpty) {
      return _EmptyFilteredConnections(
        filter: filter,
        onAddConnection: onAddConnection,
        searchQuery: searchQuery,
        onClearSearch: onClearSearch,
      );
    }

    return _ConnectionsListView(connections: visibleConnections);
  }
}

class const _EmptyFilteredConnections({
  required final ConnectionFilter filter,
  required final VoidCallback? onAddConnection,
  required final String searchQuery,
  required final VoidCallback onClearSearch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: _EmptyFilteredConnectionsContent(
      filter: filter,
      onAddConnection: onAddConnection,
      searchQuery: searchQuery,
      onClearSearch: onClearSearch,
    ),
  );
}

class const _EmptyFilteredConnectionsContent({
  required final ConnectionFilter filter,
  required final VoidCallback? onAddConnection,
  required final String searchQuery,
  required final VoidCallback onClearSearch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      AuraIcon(
        searchQuery.trim().isEmpty ? Icons.hub_outlined : Icons.search_off,
        size: .extraLarge,
      ),
      AuraText(
        child: Text(_filteredConnectionsMessage(context, filter, searchQuery)),
        style: .heading3,
      ),
      _EmptyFilteredConnectionAction(
        searchQuery: searchQuery,
        onClearSearch: onClearSearch,
        onAddConnection: onAddConnection,
      ),
    ],
    mainAxisAlignment: .center,
  );
}

class const _EmptyFilteredConnectionAction({
  required final String searchQuery,
  required final VoidCallback onClearSearch,
  required final VoidCallback? onAddConnection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (searchQuery.trim().isNotEmpty) {
      return AuraButton(
        onPressed: onClearSearch,
        child: const TextLocale(LocaleKeys.common_clear_search),
        variant: .outlined,
        identifier: 'service_connections_empty_clear_search',
      );
    }

    return _ConnectionsAddAction(onPressed: onAddConnection);
  }
}

String _filteredConnectionsMessage(
  BuildContext context,
  ConnectionFilter filter,
  String searchQuery,
) {
  if (searchQuery.trim().isNotEmpty) {
    return LocaleKeys.service_connections_empty_search.tr(context: context);
  }

  return LocaleKeys.service_connections_empty_filter.tr(
    namedArgs: {'type': _connectionFilterLabel(context, filter)},
    context: context,
  );
}

class const _ConnectionsListView({
  required final List<ServiceConnectionListItem> connections,
}) extends StatelessWidget {
  static const _contentPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: _contentPaddingFor(context),
      itemBuilder: _itemBuilder,
      separatorBuilder: (_, _) => const AuraSizedBox(height: .sm),
      itemCount: connections.length,
      keyboardDismissBehavior: .onDrag,
    );
  }

  EdgeInsets _contentPaddingFor(BuildContext context) => const EdgeInsets.all(
    _contentPadding,
  ).copyWith(bottom: BottomPadding.of(context, minimum: _contentPadding));

  Widget _itemBuilder(BuildContext _, int index) =>
      _ConnectionTile(connection: connections[index]);
}

String _connectionFilterLabel(BuildContext context, ConnectionFilter filter) {
  final localeKey = switch (filter) {
    .all => LocaleKeys.service_connections_filter_all,
    .modelProviders => LocaleKeys.service_connections_filter_model_providers,
    .connectors => LocaleKeys.service_connections_filter_connectors,
    .mcpServers => LocaleKeys.service_connections_filter_mcp_servers,
    .oauth => LocaleKeys.service_connections_filter_oauth,
    .failed => LocaleKeys.service_connections_filter_failed,
    .expiringSoon => LocaleKeys.service_connections_filter_expiring,
    .needsAuth => LocaleKeys.service_connections_filter_needs_auth,
  };

  return localeKey.tr(context: context);
}

class const _ConnectionTile({
  required final ServiceConnectionListItem connection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AuraCard(
      child: AuraTile(
        child: _ConnectionTileContent(
          connection: connection,
          subtitle: _connectionSubtitle(context, connection),
        ),
        variant: .ghost,
        leading: AuraIcon(_connectionIcon(connection)),
        trailing: _ConnectionTileMenu(connection: connection),
      ),
      // The tile already pads its content.
      padding: .none,
      style: .border,
    );
  }
}

class const _ConnectionTileContent({
  required final ServiceConnectionListItem connection,
  required final String subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _ConnectionTitle(name: connection.name),
      _ConnectionSubtitle(value: subtitle),
      _ConnectionTileDetails(connection: connection),
      _ConnectionWarning(connection: connection),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
  );
}

class const _ConnectionTitle({required final String name})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      AuraText(child: Text(name), style: .heading6);
}

class const _ConnectionSubtitle({required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraText(child: Text(value));
}

class const _ConnectionTileDetails({
  required final ServiceConnectionListItem connection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      if (connection.kind == ServiceConnectionListItemKind.mcpServer)
        _ConnectionStatusBadge(status: connection.displayStatus),
      if (connection.kind == ServiceConnectionListItemKind.mcpServer)
        _McpConnectionTestControl(connection: connection),
      if (connection.metadataValues.isNotEmpty)
        _ConnectionMetadata(values: connection.metadataValues),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
    mainAxisSize: .min,
  );
}

class _McpConnectionTestControl extends ConsumerStatefulWidget {
  const new({required this.connection});

  final ServiceConnectionListItem connection;

  @override
  ConsumerState<_McpConnectionTestControl> createState() =>
      _McpConnectionTestControlState();
}

typedef _McpTestControlStateData = ({
  ServiceConnectionListItem connection,
  McpConnectionTestResult? result,
  bool isTesting,
  VoidCallback onTest,
  void Function(McpConnectionTestResult) onViewDetails,
});

class _McpConnectionTestControlState
    extends ConsumerState<_McpConnectionTestControl> {
  McpConnectionTestResult? _result;
  bool _testing = false;

  _McpTestControlStateData get _controlState => (
    connection: widget.connection,
    result: _result ?? _storedResult(widget.connection.lastTestSummary),
    isTesting: _testing,
    onTest: () => unawaited(_test()),
    onViewDetails: (result) => unawaited(_showDetails(result)),
  );

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canManageWorkspaceProvider(widget.connection.workspaceId))) {
      return const SizedBox.shrink();
    }

    return _McpTestControlContents(state: _controlState);
  }

  Future<void> _test() async {
    final serverId = widget.connection.mcpServerId;
    if (_testing || serverId == null) return;
    setState(() => _testing = true);
    try {
      _setResult(await _runTest(serverId));
    } on Object catch (error) {
      _setUnexpectedResult(error);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<McpConnectionTestResult> _runTest(String serverId) async {
    final usecase = await ref.read(
      testMcpConnectionUsecaseProvider(widget.connection.workspaceId).future,
    );

    return await usecase(serverId);
  }

  void _setResult(McpConnectionTestResult result) {
    if (mounted) setState(() => _result = result);
  }

  void _setUnexpectedResult(Object error) {
    _setResult((
      status: .unknown,
      testedAt: .now(),
      transport: widget.connection.transport,
      toolCount: 0,
      durationMilliseconds: 0,
      errorDetails: error.runtimeType.toString(),
    ));
  }

  Future<void> _showDetails(McpConnectionTestResult result) =>
      McpErrorDetails.show(
        context,
        groupName: widget.connection.name,
        errorMessage: result.errorDetails,
        copyText: () => _mcpDiagnosticReportText(context, .fromTest(result)),
      );
}

McpConnectionTestResult? _storedResult(McpConnectionTestSummary? summary) {
  if (summary == null) return null;

  return (
    status: McpConnectionTestStatus.values.byName(summary.status),
    testedAt: summary.testedAt,
    transport: summary.transport,
    toolCount: summary.toolCount,
    durationMilliseconds: summary.durationMilliseconds,
    errorDetails: null,
  );
}

class const _McpTestControlContents({
  required final _McpTestControlStateData state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AuraColumn(
      children: [
        _McpTestActionButton(
          connectionId: state.connection.id,
          isTesting: state.isTesting,
          onPressed: state.onTest,
        ),
        _McpTestResultView(state: state),
      ],
      spacing: .xs,
      crossAxisAlignment: .start,
      mainAxisSize: .min,
    );
  }
}

class const _McpTestResultView({required final _McpTestControlStateData state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return switch (state.result) {
      final result? => _McpTestResultContent(state: state, result: result),
      null => const SizedBox.shrink(),
    };
  }
}

class const _McpTestResultContent({
  required final _McpTestControlStateData state,
  required final McpConnectionTestResult result,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _McpTestResultSummary(result: result),
      _McpTestFailureActions(
        connection: state.connection,
        result: result,
        onRetry: state.onTest,
        onViewDetails: () => state.onViewDetails(result),
      ),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
    mainAxisSize: .min,
  );
}

class const _McpTestActionButton({
  required final String connectionId,
  required final bool isTesting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: const TextLocale(
      LocaleKeys.service_connections_action_test_connection,
    ),
    variant: .outlined,
    size: .small,
    isLoading: isTesting,
    disabled: isTesting,
    identifier: 'service_connection_test_$connectionId',
  );
}

class const _McpTestResultSummary({
  required final McpConnectionTestResult result,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      TextLocale(_mcpTestSummaryKey(result.status)),
      _McpTestAttemptedAt(result: result),
      _McpTestMetrics(result: result),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
    mainAxisSize: .min,
  );
}

class const _McpTestFailureActions({
  required final ServiceConnectionListItem connection,
  required final McpConnectionTestResult result,
  required final VoidCallback onRetry,
  required final VoidCallback onViewDetails,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      result.status == McpConnectionTestStatus.success
      ? const SizedBox.shrink()
      : _McpTestFailureActionContent(
          connection: connection,
          result: result,
          onRetry: onRetry,
          onViewDetails: onViewDetails,
        );
}

class const _McpTestFailureActionContent({
  required final ServiceConnectionListItem connection,
  required final McpConnectionTestResult result,
  required final VoidCallback onRetry,
  required final VoidCallback onViewDetails,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _McpTestRecovery(
        connection: connection,
        status: result.status,
        onRetry: onRetry,
      ),
      AuraButton(
        onPressed: onViewDetails,
        child: const TextLocale(LocaleKeys.tools_screen_mcp_view_error),
        variant: .ghost,
        size: .small,
      ),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
    mainAxisSize: .min,
  );
}

class const _McpTestRecovery({
  required final ServiceConnectionListItem connection,
  required final McpConnectionTestStatus status,
  required final VoidCallback onRetry,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guidanceKey = _guidanceKey();
    if (guidanceKey == null) return const SizedBox.shrink();

    return AuraColumn(
      children: [
        TextLocale(guidanceKey),
        AuraButton(
          onPressed: _recoveryAction(context, ref),
          child: TextLocale(_recoveryLabelKey()),
          variant: .ghost,
          size: .small,
        ),
      ],
      spacing: .xs,
      crossAxisAlignment: .start,
      mainAxisSize: .min,
    );
  }

  String? _guidanceKey() => switch (status) {
    .authentication => LocaleKeys.service_connections_test_recovery_auth,
    .network => LocaleKeys.service_connections_test_recovery_network,
    .protocol => LocaleKeys.service_connections_test_recovery_protocol,
    .success || .unknown => null,
  };

  String _recoveryLabelKey() => switch (status) {
    .authentication => LocaleKeys.service_connections_action_reconnect,
    .network => LocaleKeys.service_connections_test_retry,
    .protocol => LocaleKeys.service_connections_test_open_settings,
    .success || .unknown => LocaleKeys.common_close,
  };

  VoidCallback _recoveryAction(BuildContext context, WidgetRef ref) =>
      switch (status) {
        .authentication => _mcpReconnectAction(context, ref, connection),
        .network || .success || .unknown => onRetry,
        .protocol => _mcpSettingsAction(context, connection),
      };
}

class const _McpTestAttemptedAt({required final McpConnectionTestResult result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    LocaleKeys.service_connections_test_attempted_at.tr(
      namedArgs: {'time': _localTestTime(context, result.testedAt)},
      context: context,
    ),
  );
}

class const _McpTestMetrics({required final McpConnectionTestResult result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    LocaleKeys.service_connections_test_result_details.tr(
      namedArgs: {
        'count': '${result.toolCount}',
        'duration': '${result.durationMilliseconds}',
      },
      context: context,
    ),
  );
}

VoidCallback _mcpReconnectAction(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) =>
    () => unawaited(_reconnectMcpServer(context, ref, connection));

VoidCallback _mcpSettingsAction(
  BuildContext context,
  ServiceConnectionListItem connection,
) =>
    () => context.push<void>(
      '/workspaces/${connection.workspaceId}/service-connections/'
      '${connection.mcpServerId ?? connection.id}',
    );

String _localTestTime(BuildContext context, DateTime attemptedAt) {
  final date = attemptedAt.toLocal();
  final localizations = MaterialLocalizations.of(context);

  return '${localizations.formatMediumDate(date)} '
      '${localizations.formatTimeOfDay(.fromDateTime(date))}';
}

String _mcpTestSummaryKey(McpConnectionTestStatus status) => switch (status) {
  .success => LocaleKeys.service_connections_test_success,
  .authentication => LocaleKeys.service_connections_test_authentication,
  .network => LocaleKeys.service_connections_test_network,
  .protocol => LocaleKeys.service_connections_test_protocol,
  .unknown => LocaleKeys.service_connections_test_unknown,
};

Future<String> _mcpDiagnosticReportText(
  BuildContext context,
  McpConnectionDiagnosticReport report,
) async {
  final labels = _mcpDiagnosticLabels(context);
  final summary = _mcpTestSummaryKey(report.status).tr(context: context);
  final version = await _appVersion(labels.unavailable);

  return report.format(
    appVersion: version,
    localizedSummary: summary,
    labels: labels,
  );
}

McpDiagnosticLabels _mcpDiagnosticLabels(BuildContext context) => (
  transport: LocaleKeys.service_connections_diagnostics_transport.tr(
    context: context,
  ),
  category: LocaleKeys.service_connections_diagnostics_category.tr(
    context: context,
  ),
  attemptedAt: LocaleKeys.service_connections_diagnostics_attempted_at.tr(
    context: context,
  ),
  appVersion: LocaleKeys.service_connections_diagnostics_app_version.tr(
    context: context,
  ),
  summary: LocaleKeys.service_connections_diagnostics_summary.tr(
    context: context,
  ),
  unavailable: LocaleKeys.service_connections_diagnostics_unavailable.tr(
    context: context,
  ),
);

Future<String> _appVersion(String unavailable) async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } on Object {
    return unavailable;
  }
}

typedef _ConnectionWarningData = ({String titleKey, AuraTint tint});

typedef _ConnectionWarningAction = ({String labelKey, bool refresh});

class const _ConnectionWarning({
  required final ServiceConnectionListItem connection,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warning = _connectionWarning(connection);
    if (warning == null) return const SizedBox.shrink();

    return _ConnectionWarningBody(connection: connection, warning: warning);
  }
}

class const _ConnectionWarningBody({
  required final ServiceConnectionListItem connection,
  required final _ConnectionWarningData warning,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final action = _connectionWarningAction(connection);

    return AuraColumn(
      children: [
        _ConnectionWarningCallout(warning: warning),
        if (action case final action?)
          _ConnectionWarningActionButton(
            connection: connection,
            action: action,
          ),
      ],
      spacing: .xs,
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
    );
  }
}

class const _ConnectionWarningCallout({
  required final _ConnectionWarningData warning,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraCallout(
    title: warning.titleKey.tr(context: context),
    icon: Icons.warning_amber_outlined,
    tint: warning.tint,
  );
}

class const _ConnectionWarningActionButton({
  required final ServiceConnectionListItem connection,
  required final _ConnectionWarningAction action,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canManageWorkspaceProvider(connection.workspaceId))) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: .centerRight,
      child: AuraButton(
        onPressed: () => _runAction(context, ref),
        child: TextLocale(action.labelKey),
        variant: .outlined,
        size: .small,
        identifier: 'service_connection_warning_${connection.id}',
      ),
    );
  }

  void _runAction(BuildContext context, WidgetRef ref) => unawaited(
    _runConnectionWarningAction(context, ref, connection, action.refresh),
  );
}

_ConnectionWarningData? _connectionWarning(
  ServiceConnectionListItem connection,
) => switch (connection.displayStatus) {
  .expiringSoon => (
    titleKey: LocaleKeys.service_connections_warning_expiring_soon,
    tint: .warning,
  ),
  .expired => (
    titleKey: LocaleKeys.service_connections_warning_expired,
    tint: .error,
  ),
  .needsReauth => (
    titleKey: LocaleKeys.service_connections_warning_needs_reauth,
    tint: .error,
  ),
  .failed => (
    titleKey: LocaleKeys.service_connections_warning_failed,
    tint: .error,
  ),
  .connected || .unknown => null,
};

_ConnectionWarningAction? _connectionWarningAction(
  ServiceConnectionListItem connection,
) {
  final status = connection.displayStatus;
  if (status == .expiringSoon || status == .expired) {
    if (connection.canRefresh) {
      return (
        labelKey: LocaleKeys.service_connections_action_refresh_token,
        refresh: true,
      );
    }
  }

  if (connection.canReconnect) {
    return (
      labelKey: LocaleKeys.service_connections_action_reconnect,
      refresh: false,
    );
  }
  if (connection.canRefresh) {
    return (
      labelKey: LocaleKeys.service_connections_action_refresh_token,
      refresh: true,
    );
  }

  return null;
}

Future<void> _runConnectionWarningAction(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
  bool refresh,
) => refresh
    ? _refreshToken(context, ref, connection)
    : _reconnectMcpServer(context, ref, connection);

class const _ConnectionTileMenu({
  required final ServiceConnectionListItem connection,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canManageWorkspaceProvider(connection.workspaceId))) {
      return const SizedBox.shrink();
    }
    final menuController = AuraPopupMenuController();

    return AuraPopupMenu(
      child: _ConnectionMenuButton(
        connection: connection,
        controller: menuController,
      ),
      items: [..._connectionMenuItems(context, ref, connection)],
      controller: menuController,
    );
  }
}

class const _ConnectionMenuButton({
  required final ServiceConnectionListItem connection,
  required final AuraPopupMenuController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraIconButton(
    icon: Icons.more_vert,
    onPressed: controller.toggle,
    identifier: 'service_connection_menu_${connection.id}',
    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
  );
}

IconData _connectionIcon(ServiceConnectionListItem connection) {
  return switch (connection.kind) {
    .modelProvider => Icons.memory_outlined,
    .connector => Icons.extension_outlined,
    .mcpServer => Icons.hub_outlined,
  };
}

String _connectionSubtitle(
  BuildContext context,
  ServiceConnectionListItem connection,
) {
  if (connection.kind == ServiceConnectionListItemKind.mcpServer) {
    return _connectionServiceName(context, connection);
  }

  return _serviceConnectionSubtitle(
    context,
    connection,
    _connectionTypeLabel(context, connection.kind),
  );
}

String _connectionTypeLabel(
  BuildContext context,
  ServiceConnectionListItemKind kind,
) {
  return switch (kind) {
    .modelProvider => LocaleKeys.service_connections_type_model_provider.tr(
      context: context,
    ),
    .connector => LocaleKeys.service_connections_type_connector.tr(
      context: context,
    ),
    .mcpServer => LocaleKeys.service_connections_type_mcp_server.tr(
      context: context,
    ),
  };
}

String _serviceConnectionSubtitle(
  BuildContext context,
  ServiceConnectionListItem connection,
  String kind,
) {
  final suffix = connection.keySuffix;
  if (suffix == null || suffix.isEmpty) {
    return '$kind - ${_connectionServiceName(context, connection)}';
  }

  return '$kind - ${_connectionServiceName(context, connection)} - ****$suffix';
}

String _connectionServiceName(
  BuildContext _,
  ServiceConnectionListItem connection,
) {
  final serviceName = connection.serviceName;
  if (serviceName != null && serviceName.isNotEmpty) return serviceName;

  return connection.serviceName ?? connection.id;
}

List<AuraPopupMenuItem> _connectionMenuItems(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) {
  return [
    if (_hasConnectionErrorDetails(connection))
      _viewErrorMenuItem(context, connection),
    if (connection.canReconnect) _reconnectMenuItem(context, ref, connection),
    if (connection.canRefresh) _refreshMenuItem(context, ref, connection),
    if (_canEditConnection(connection)) _editMenuItem(context, connection),
    if (_canDeleteConnection(connection))
      _deleteMenuItem(context, ref, connection),
  ];
}

bool _hasConnectionErrorDetails(ServiceConnectionListItem connection) =>
    connection.kind == .mcpServer &&
    (connection.displayStatus == .failed ||
        connection.displayStatus == .needsReauth);

AuraPopupMenuItem _viewErrorMenuItem(
  BuildContext context,
  ServiceConnectionListItem connection,
) {
  return AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.tools_screen_mcp_view_error),
    onTap: () => unawaited(_showStoredMcpErrorDetails(context, connection)),
    leading: const AuraIcon(Icons.visibility_outlined),
  );
}

Future<void> _showStoredMcpErrorDetails(
  BuildContext context,
  ServiceConnectionListItem connection,
) => McpErrorDetails.show(
  context,
  groupName: connection.name,
  errorMessage: connection.lastAuthError,
  copyText: () => _mcpDiagnosticReportText(context, .fromStored(connection)),
);

bool _canEditConnection(ServiceConnectionListItem connection) {
  return connection.kind == ServiceConnectionListItemKind.modelProvider ||
      connection.kind == ServiceConnectionListItemKind.connector ||
      connection.kind == ServiceConnectionListItemKind.mcpServer;
}

bool _canDeleteConnection(ServiceConnectionListItem connection) {
  return connection.kind != ServiceConnectionListItemKind.mcpServer;
}

AuraPopupMenuItem _reconnectMenuItem(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) {
  return AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.service_connections_action_reconnect),
    onTap: () => _reconnectMcpServer(context, ref, connection),
    leading: const AuraIcon(Icons.refresh_outlined),
  );
}

AuraPopupMenuItem _refreshMenuItem(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) {
  return AuraPopupMenuItem(
    title: const TextLocale(
      LocaleKeys.service_connections_action_refresh_token,
    ),
    onTap: () => _refreshToken(context, ref, connection),
    leading: const AuraIcon(Icons.sync_outlined),
  );
}

AuraPopupMenuItem _editMenuItem(
  BuildContext context,
  ServiceConnectionListItem connection,
) {
  final connectionId = connection.mcpServerId ?? connection.id;

  return AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.common_edit),
    onTap: () => context.push<bool>(
      '/workspaces/${connection.workspaceId}/'
      'service-connections/$connectionId',
    ),
    leading: const AuraIcon(Icons.edit_outlined),
  );
}

AuraPopupMenuItem _deleteMenuItem(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) {
  return AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.common_delete),
    onTap: () => _confirmDelete(context, ref, connection),
    leading: const AuraIcon(Icons.delete_outline),
    variant: .error,
  );
}

({String titleKey, String confirmKey}) _deleteDialogKeys(
  ServiceConnectionListItemKind kind,
) {
  return switch (kind) {
    .modelProvider => (
      titleKey: LocaleKeys.service_connections_delete_model_provider_title,
      confirmKey: LocaleKeys.service_connections_delete_model_provider_confirm,
    ),
    .connector => (
      titleKey: LocaleKeys.service_connections_delete_connector_title,
      confirmKey: LocaleKeys.service_connections_delete_connector_confirm,
    ),
    .mcpServer => throw StateError(_mcpCredentialsDeleteError),
  };
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) async {
  final confirmed = await _confirmDeleteDialog(context, connection);

  if (confirmed != true || !context.mounted) return;

  await _deleteConfirmedConnection(
    context: context,
    ref: ref,
    connection: connection,
  );
}

Future<void> _deleteConfirmedConnection({
  required BuildContext context,
  required WidgetRef ref,
  required ServiceConnectionListItem connection,
}) async {
  try {
    await _deleteConnection(ref, connection);
    _logDeleteCompleted(connection);
  } on Object catch (error, stackTrace) {
    if (!context.mounted) return;
    _handleDeleteError((
      context: context,
      connection: connection,
      error: error,
      stackTrace: stackTrace,
    ));
  }
}

Future<bool?> _confirmDeleteDialog(
  BuildContext context,
  ServiceConnectionListItem connection,
) async {
  final keys = _deleteDialogKeys(connection.kind);
  _logDeleteConfirmationOpened(connection);
  final confirmed = await _showDeleteConfirmation(context, connection, keys);
  _logDeleteConfirmationClosed(connection, confirmed, context.mounted);

  return confirmed;
}

class const _DeleteConfirmationMessage({
  required final String messageKey,
  required final String connectionName,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    messageKey.tr(namedArgs: {'name': connectionName}, context: context),
  );
}

Future<bool?> _showDeleteConfirmation(
  BuildContext context,
  ServiceConnectionListItem connection,
  ({String titleKey, String confirmKey}) keys,
) {
  return AuraDialogs.confirm(
    context: context,
    title: TextLocale(keys.titleKey),
    message: _DeleteConfirmationMessage(
      messageKey: keys.confirmKey,
      connectionName: connection.name,
    ),
    actions: _deleteConfirmationActions,
    isDestructive: true,
  );
}

void _logDeleteConfirmationOpened(ServiceConnectionListItem connection) {
  _logger.info(
    'debug:service connection delete confirmation opened '
    'workspace=${connection.workspaceId} connectionId=${connection.id} '
    'kind=${connection.kind.name} connectionNameLength='
    '${connection.name.length}',
  );
}

void _logDeleteConfirmationClosed(
  ServiceConnectionListItem connection,
  bool? confirmed,
  bool contextMounted,
) {
  _logger.info(
    'debug:service connection delete confirmation closed '
    'workspace=${connection.workspaceId} connectionId=${connection.id} '
    'kind=${connection.kind.name} confirmed=$confirmed '
    'contextMounted=$contextMounted',
  );
}

Future<void> _deleteConnection(
  WidgetRef ref,
  ServiceConnectionListItem connection,
) async {
  _logger.info(
    'debug:service connection delete start '
    'workspace=${connection.workspaceId} connectionId=${connection.id} '
    'kind=${connection.kind.name}',
  );
  final usecase = await ref.read(
    serviceConnectionsActionUsecaseProvider(connection.workspaceId).future,
  );
  await usecase.deleteConnection(
    connectionId: connection.id,
    kind: connection.kind,
  );
}

void _logDeleteCompleted(ServiceConnectionListItem connection) {
  _logger.info(
    'debug:service connection delete completed '
    'workspace=${connection.workspaceId} connectionId=${connection.id} '
    'kind=${connection.kind.name}',
  );
}

void _handleDeleteError(_DeleteErrorRequest request) {
  _logDeleteError(request);
  _showServiceConnectionSnack(
    request.context,
    _deleteErrorKey(request.connection.kind),
    variant: .error,
  );
}

void _logDeleteError(_DeleteErrorRequest request) {
  _logger.severe(
    'debug:service connection delete failed '
    'workspace=${request.connection.workspaceId} '
    'connectionId=${request.connection.id} '
    'kind=${request.connection.kind.name}',
    request.error,
    request.stackTrace,
  );
}

String _deleteErrorKey(ServiceConnectionListItemKind kind) {
  return switch (kind) {
    .modelProvider =>
      LocaleKeys.service_connections_delete_model_provider_error,
    .connector => LocaleKeys.service_connections_delete_connector_error,
    .mcpServer => LocaleKeys.service_connections_action_reconnect_error,
  };
}

Future<void> _reconnectMcpServer(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) async {
  final serverId = connection.mcpServerId;
  if (serverId == null) return;

  await _runMcpAction(
    ._reconnect(
      context: context,
      ref: ref,
      connection: connection,
      serverId: serverId,
    ),
  );
}

Future<void> _refreshToken(
  BuildContext context,
  WidgetRef ref,
  ServiceConnectionListItem connection,
) async {
  final serverId = connection.mcpServerId;
  if (serverId == null) return;

  await _runMcpAction(
    ._refresh(
      context: context,
      ref: ref,
      connection: connection,
      serverId: serverId,
    ),
  );
}

Future<void> _refreshMcpCredential(
  ServiceConnectionsActionUsecase usecase,
  ServiceConnectionListItem connection,
  String serverId,
) {
  return usecase.refreshMcpCredential(
    connectionId: connection.id,
    mcpServerId: serverId,
  );
}

Future<void> _runMcpAction(_McpActionRequest request) async {
  try {
    await _performMcpAction(request);
    _showMcpActionSuccess(request);
  } on Object catch (error, stackTrace) {
    _handleMcpActionFailure(request, error, stackTrace);
  }
}

Future<void> _performMcpAction(_McpActionRequest request) async {
  final usecase = await request.ref.read(
    serviceConnectionsActionUsecaseProvider(request.connection.workspaceId)
        .future,
  );
  await request.action(usecase);
}

void _showMcpActionSuccess(_McpActionRequest request) {
  if (!request.context.mounted) return;
  _showServiceConnectionSnack(request.context, request.successKey);
}

void _handleMcpActionFailure(
  _McpActionRequest request,
  Object error,
  StackTrace stackTrace,
) {
  _logMcpActionFailure(request, error, stackTrace);
  if (!request.context.mounted) return;
  _showServiceConnectionSnack(
    request.context,
    request.errorKey,
    variant: .error,
  );
}

void _logMcpActionFailure(
  _McpActionRequest request,
  Object error,
  StackTrace stackTrace,
) {
  _logger.severe(
    'debug:mcp service connection ${request.actionName} failed '
    'workspace=${request.connection.workspaceId} '
    'connectionId=${request.connection.id} '
    'serverId=${request.serverId}',
    error,
    stackTrace,
  );
}

void _showServiceConnectionSnack(
  BuildContext context,
  String messageKey, {
  AuraSnackBarVariant variant = .default_,
}) {
  if (!context.mounted) return;

  final _ = AuraSnackBars.show(
    context: context,
    content: TextLocale(messageKey),
    variant: variant,
  );
}

class const _ConnectionStatusBadge({
  required final ServiceConnectionDisplayStatus status,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = _color(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: DesignOpacity.tint),
        borderRadius: const BorderRadius.all(.circular(6)),
      ),
      child: _ConnectionStatusBadgeText(status: status, color: color),
    );
  }

  Color _color(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return switch (status) {
      .connected => colors.primary,
      .expiringSoon => colors.tertiary,
      .expired => colors.error,
      .needsReauth => colors.error,
      .failed => colors.error,
      .unknown => colors.outline,
    };
  }
}

class const _ConnectionStatusBadgeText({
  required final ServiceConnectionDisplayStatus status,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      _statusLabel(context, status),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: color, fontWeight: .w600),
    );
  }
}

class const _ConnectionMetadata({
  required final List<ServiceConnectionMetadataValue> values,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: ServiceConnectionsScreen._tagSpacing,
      runSpacing: ServiceConnectionsScreen._tagSpacing,
      children: [
        for (final value in values) _ConnectionMetadataChip(value: value),
      ],
    );
  }
}

class const _ConnectionMetadataChip({
  required final ServiceConnectionMetadataValue value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.all(.circular(6)),
      ),
      constraints: const BoxConstraints(maxWidth: 520),
      child: _ConnectionMetadataChipText(value: value),
    );
  }
}

class const _ConnectionMetadataChipText({
  required final ServiceConnectionMetadataValue value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      '${_metadataLabel(context, value.key)}: ${value.value}',
      style: Theme.of(context).textTheme.labelSmall,
      overflow: .ellipsis,
      maxLines: _connectionMetadataMaxLines,
    );
  }
}

String _statusLabel(
  BuildContext context,
  ServiceConnectionDisplayStatus status,
) {
  final key = switch (status) {
    .connected => LocaleKeys.service_connections_status_connected,
    .expiringSoon => LocaleKeys.service_connections_status_expiring_soon,
    .expired => LocaleKeys.service_connections_status_expired,
    .needsReauth => LocaleKeys.service_connections_status_needs_reauth,
    .failed => LocaleKeys.service_connections_status_failed,
    .unknown => LocaleKeys.service_connections_status_unknown,
  };

  return key.tr(context: context);
}

String _metadataLabel(BuildContext context, ServiceConnectionMetadataKey key) {
  final localeKey = switch (key) {
    .issuer => LocaleKeys.service_connections_metadata_issuer,
    .clientId => LocaleKeys.service_connections_metadata_client_id,
    .scopes => LocaleKeys.service_connections_metadata_scopes,
    .expiresAt => LocaleKeys.service_connections_metadata_expires_at,
    .lastRefreshedAt =>
      LocaleKeys.service_connections_metadata_last_refreshed_at,
    .lastAuthError => LocaleKeys.service_connections_metadata_last_auth_error,
  };

  return localeKey.tr(context: context);
}
