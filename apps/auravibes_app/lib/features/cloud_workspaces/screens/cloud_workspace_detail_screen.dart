// ignore_for_file: type=lint

import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/features/cloud_accounts/models/cloud_account_key.dart';
import 'package:auravibes_app/features/cloud_accounts/providers/cloud_account_health_provider.dart';
import 'package:auravibes_app/features/cloud_accounts/providers/serverpod_client_provider.dart';
import 'package:auravibes_app/features/cloud_accounts/usecases/check_cloud_account_usecase.dart';
import 'package:auravibes_app/features/cloud_accounts/widgets/cloud_account_health_status.dart';
import 'package:auravibes_app/features/cloud_workspaces/providers/cloud_workspace_providers.dart';
import 'package:auravibes_app/features/cloud_workspaces/usecases/cloud_workspace_usecases.dart';
import 'package:auravibes_app/features/workspaces/notifiers/workspace_switcher.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_repository_providers.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/utils/string_extensions.dart';
import 'package:auravibes_app/widgets/app_screen.dart';
import 'package:auravibes_app/widgets/aura_app_bar_with_drawer.dart';
import 'package:auravibes_app/widgets/bottom_padding.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

final _logger = Logger('cloud_workspace_detail_screen');
const _ownerRoleDescriptionKey =
    'workspace_management.cloud_role_owner_description';
const _adminRoleDescriptionKey =
    'workspace_management.cloud_role_admin_description';
const _memberRoleDescriptionKey =
    'workspace_management.cloud_role_member_description';

class const CloudWorkspaceDetailScreen({
  required final String workspaceId,
  required final String cloudAccountId,
  required final int cloudWorkspaceId,
  final String? serverUrl,
  super.key,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(
      cloudWorkspaceRouteAccountProvider((
        accountId: cloudAccountId,
        workspaceId: cloudWorkspaceId,
        serverUrl: serverUrl,
      )),
    );
    return switch (account) {
      AsyncData(:final value) => _ResolvedDetail(
        workspaceId: workspaceId,
        account: value,
        cloudWorkspaceId: cloudWorkspaceId,
      ),
      AsyncLoading() => const AppScreen(child: Center(child: AuraSpinner())),
      AsyncError() => AppScreen(
        child: Column(
          children: [
            const TextLocale(LocaleKeys.cloud_accounts_origin_unresolved),
            AuraButton(
              onPressed: () => WorkspaceManagementRoute(
                workspaceId: workspaceId,
                view: 'connect',
              ).go(context),
              child: const TextLocale(
                LocaleKeys.workspace_management_connect_cloud,
              ),
            ),
          ],
        ),
      ),
    };
  }
}

class const _ResolvedDetail({
  required final String workspaceId,
  required final CloudAccountKey account,
  required final int cloudWorkspaceId,
}) extends ConsumerWidget {
  CloudWorkspaceDetailKey get _key => (
    serverUrl: account.serverUrl,
    accountId: account.accountId,
    workspaceId: cloudWorkspaceId,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cloudWorkspaceDetailProvider(_key));
    final accountEmail = ref
        .watch(cloudAccountsProvider)
        .value
        ?.where((item) => item.key == account)
        .firstOrNull
        ?.email;
    final mirrors =
        (ref.watch(allWorkspacesProvider).value ?? const <WorkspaceEntity>[])
            .where(
              (item) =>
                  item.cloudWorkspaceId == cloudWorkspaceId.toString() &&
                  item.cloudAccount?.serverUrl == account.serverUrl,
            );
    final mirror = mirrors
        .where((item) => item.cloudAccount == account)
        .firstOrNull;

    return AppScreen(
      appBar: AuraAppBarWithDrawer(
        title: state.value == null
            ? const TextLocale(LocaleKeys.cloud_workspaces_detail_title)
            : Text(state.value!.detail.workspace.name),
        leading: AuraIconButton(
          icon: Icons.arrow_back,
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
      ),
      child: switch (state) {
        AsyncData(:final value?) => _DetailBody(
          state: value,
          account: account,
          accountEmail: accountEmail,
          workspaceId: workspaceId,
          mirror: mirror,
          connectedElsewhere: mirror == null ? mirrors.firstOrNull : null,
          onChanged: () {
            ref.invalidate(cloudWorkspaceDetailProvider(_key));
            ref.invalidate(cloudWorkspaceStateProvider(account));
            ref.invalidate(allWorkspacesProvider);
          },
        ),
        AsyncLoading() => const Center(child: AuraSpinner()),
        AsyncError() || AsyncData() => Column(
          children: [
            CloudAccountHealthStatus(
              account: account,
              email: accountEmail,
              workspaceId: workspaceId,
              returnPath: CloudWorkspaceDetailRoute(
                workspaceId: workspaceId,
                cloudAccountId: account.accountId,
                cloudWorkspaceId: cloudWorkspaceId,
                serverUrl: account.serverUrl,
              ).location,
            ),
            TextLocale(switch (state) {
              AsyncError(:final error) => _cloudErrorKey(error),
              _ => LocaleKeys.cloud_errors_unavailable,
            }),
            AuraButton(
              onPressed: () =>
                  ref.invalidate(cloudWorkspaceDetailProvider(_key)),
              child: const TextLocale(
                LocaleKeys.workspace_management_cloud_retry,
              ),
            ),
          ],
        ),
      },
    );
  }
}

class const _DetailBody({
  required final String workspaceId,
  required final CloudWorkspaceDetailState state,
  required final CloudAccountKey account,
  required final String? accountEmail,
  required final WorkspaceEntity? mirror,
  required final WorkspaceEntity? connectedElsewhere,
  required final VoidCallback onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = state.detail;
    final workspace = detail.workspace;
    final capabilities = detail.capabilities;
    final switchState = ref.watch(workspaceSwitcherProvider);
    ref.listen(workspaceSwitcherProvider, (_, next) {
      final errorKey = next.errorLocalizationKey;
      if (next.status != .error || errorKey == null) return;
      final _ = AuraSnackBars.show(
        context: context,
        content: TextLocale(errorKey),
        variant: .error,
      );
    });
    return ListView(
      padding: const EdgeInsets.all(16)
          .copyWith(bottom: BottomPadding.of(context)),
      children: [
        Text(_roleLabel(workspace.role).tr()),
        _WorkspaceRoleDescription(role: workspace.role),
        const AuraSizedBox(height: .md),
        TextLocale(
          LocaleKeys.cloud_workspaces_account,
          namedArgs: {'email': accountEmail ?? account.accountId},
        ),
        if (detail.ownerEmail case final email?)
          TextLocale(
            LocaleKeys.cloud_workspaces_owner,
            namedArgs: {'email': email},
          ),
        CloudAccountHealthStatus(
          account: account,
          email: accountEmail,
          workspaceId: workspaceId,
          returnPath: CloudWorkspaceDetailRoute(
            workspaceId: workspaceId,
            cloudAccountId: account.accountId,
            cloudWorkspaceId: workspace.id,
            serverUrl: account.serverUrl,
          ).location,
        ),
        const AuraSizedBox(height: .lg),
        const AuraText(
          style: .heading6,
          child: TextLocale(LocaleKeys.cloud_workspaces_device_connection),
        ),
        const AuraSizedBox(height: .sm),
        TextLocale(
          mirror == null && connectedElsewhere == null
              ? LocaleKeys.cloud_workspaces_not_connected
              : LocaleKeys.cloud_workspaces_connected,
        ),
        if (connectedElsewhere case final existing?)
          Text(
            LocaleKeys.workspace_management_cloud_connected_elsewhere.tr(
              namedArgs: {
                'email':
                    ref
                        .watch(cloudAccountsProvider)
                        .value
                        ?.where((item) => item.key == existing.cloudAccount)
                        .firstOrNull
                        ?.email ??
                    existing.cloudAccountId ??
                    '',
              },
            ),
          ),
        const TextLocale(LocaleKeys.cloud_workspaces_cloud_context),
        const AuraSizedBox(height: .md),
        if (connectedElsewhere case final existing?)
          AuraButton(
            onPressed: () => ref
                .read(workspaceSwitcherProvider.notifier)
                .switchToWorkspace(existing.id),
            child: const TextLocale(
              LocaleKeys.workspace_management_open_workspaces,
            ),
            disabled: switchState.status == .loading,
          )
        else
          AuraButton(
            onPressed: () => _toggleConnection(context, ref, workspace),
            child: TextLocale(
              mirror == null
                  ? LocaleKeys.workspace_management_cloud_attach
                  : LocaleKeys.workspace_management_cloud_detach,
            ),
          ),
        if (capabilities.canRename) ...[
          const AuraSizedBox(height: .lg),
          AuraButton(
            onPressed: () => _rename(context, ref, workspace),
            child: const TextLocale(LocaleKeys.cloud_workspaces_rename),
            variant: AuraButtonVariant.outlined,
          ),
        ],
        if (capabilities.canViewMembers) ...[
          const AuraSizedBox(height: .lg),
          const AuraText(
            style: AuraTextStyle.heading6,
            child: TextLocale(LocaleKeys.workspace_management_cloud_members),
          ),
          for (final member in state.members)
            _MemberTile(
              account: account,
              workspace: workspace,
              member: member,
              capabilities: capabilities,
              onChanged: onChanged,
            ),
        ],
        if (capabilities.canInviteMembers) ...[
          const AuraSizedBox(height: .lg),
          AuraButton(
            onPressed: () => _invite(context, ref, workspace, capabilities),
            child: const TextLocale(
              LocaleKeys.workspace_management_cloud_invite,
            ),
          ),
          if (state.invites.isNotEmpty) ...[
            const AuraSizedBox(height: .md),
            const AuraText(
              style: .heading6,
              child: TextLocale(LocaleKeys.cloud_workspaces_pending_invites),
            ),
          ],
          for (final invite in state.invites)
            _OutgoingInviteTile(
              account: account,
              workspaceId: workspace.id,
              invite: invite,
              onChanged: onChanged,
            ),
        ],
        const AuraSizedBox(height: .xl),
        if (capabilities.canLeave || capabilities.canDelete)
          const AuraText(
            style: .heading6,
            child: TextLocale(LocaleKeys.cloud_workspaces_consequences),
          ),
        if (capabilities.canLeave)
          AuraButton(
            onPressed: () => _leave(context, ref, workspace),
            child: const TextLocale(LocaleKeys.cloud_workspaces_leave),
            variant: AuraButtonVariant.outlined,
          ),
        if (capabilities.canDelete)
          AuraButton(
            onPressed: () => _erase(context, ref, workspace),
            child: const TextLocale(LocaleKeys.cloud_workspaces_erase),
            variant: AuraButtonVariant.outlined,
          ),
      ],
    );
  }

  Future<CloudWorkspaceUseCases> _useCases(WidgetRef ref) async {
    final useCases = await ref.read(
      cloudWorkspaceUseCasesProvider(account).future,
    );
    if (useCases == null)
      throw const AppCloudWorkspaceException(
        LocaleKeys.cloud_errors_unavailable,
      );
    return useCases;
  }

  Future<void> _toggleConnection(
    BuildContext context,
    WidgetRef ref,
    CloudWorkspaceSummary workspace,
  ) async {
    if (mirror != null &&
        !await _confirm(
          context,
          message: TextLocale(
            LocaleKeys.cloud_workspaces_remove_confirm,
            namedArgs: {'name': workspace.name},
          ),
        )) {
      return;
    }
    await _runCloudAction(context, ref, account, () async {
      final useCases = await _useCases(ref);
      if (mirror == null) {
        await useCases.attach(workspace);
      } else {
        await useCases.detach(workspace);
      }
      onChanged();
    });
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    CloudWorkspaceSummary workspace,
  ) async {
    final name = await _prompt(
      context,
      title: LocaleKeys.cloud_workspaces_rename.tr(),
      initialValue: workspace.name,
    );
    if (name == null) return;
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).rename(
        workspaceId: workspace.id,
        name: name,
        expectedWorkspaceRevision: workspace.revision,
      );
      onChanged();
    });
  }

  Future<void> _invite(
    BuildContext context,
    WidgetRef ref,
    CloudWorkspaceSummary workspace,
    CloudWorkspaceCapabilities capabilities,
  ) async {
    final request = await _invitePrompt(
      context,
      title: LocaleKeys.workspace_management_cloud_invite.tr(),
      allowAdmin: capabilities.canInviteAdmins,
    );
    if (request == null || request.email.trim().isEmpty) return;
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).invite(
        workspaceId: workspace.id,
        email: request.email,
        role: request.role,
        expectedWorkspaceRevision: workspace.revision,
      );
      onChanged();
    });
  }

  Future<void> _leave(
    BuildContext context,
    WidgetRef ref,
    CloudWorkspaceSummary workspace,
  ) async {
    if (!await _confirm(
      context,
      message: const TextLocale(LocaleKeys.cloud_workspaces_leave_confirm),
    )) {
      return;
    }
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).leave(
        workspaceId: workspace.id,
        expectedWorkspaceRevision: workspace.revision,
      );
      if (context.mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _erase(
    BuildContext context,
    WidgetRef ref,
    CloudWorkspaceSummary workspace,
  ) async {
    final confirmation = await _prompt(
      context,
      title: LocaleKeys.cloud_workspaces_erase_title.tr(
        namedArgs: {'name': workspace.name},
      ),
      message: LocaleKeys.cloud_workspaces_erase_message.tr(),
    );
    if (confirmation != workspace.name) return;
    await _runCloudAction(context, ref, account, () async {
      final status = await (await _useCases(ref)).erase(workspace);
      ref.invalidate(cloudWorkspaceStateProvider(account));
      if (!context.mounted) return;
      Navigator.of(context).pop();
      final _ = AuraSnackBars.show(
        context: context,
        content: TextLocale(
          status.state == 'complete'
              ? LocaleKeys.cloud_workspaces_erasure_complete
              : LocaleKeys.cloud_workspaces_erasure_pending,
        ),
        variant: status.state == 'complete' ? .success : .info,
      );
    });
  }
}

Future<void> _runCloudAction(
  BuildContext context,
  WidgetRef ref,
  CloudAccountKey account,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on Object catch (error, stackTrace) {
    _logger.warning('Cloud workspace action failed', error, stackTrace);
    if (error is CloudWorkspaceException &&
        CheckCloudAccountUsecase.requiresSignIn(error)) {
      ref.invalidate(cloudAccountHealthProvider(account));
    }
    if (!context.mounted) return;
    final _ = AuraSnackBars.show(
      context: context,
      content: TextLocale(_cloudErrorKey(error)),
      variant: AuraSnackBarVariant.error,
    );
  }
}

class const _MemberTile({
  required final CloudAccountKey account,
  required final CloudWorkspaceSummary workspace,
  required final CloudWorkspaceMemberSummary member,
  required final CloudWorkspaceCapabilities capabilities,
  required final VoidCallback onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AuraTile(
    variant: .surface,
    child: AuraColumn(
      children: [
        Text(member.email.orPlaceholder(member.userId.orPlaceholder())),
        TextLocale(_roleLabel(member.role)),
        _WorkspaceRoleDescription(role: member.role),
      ],
      spacing: .xs,
      crossAxisAlignment: CrossAxisAlignment.start,
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (capabilities.canTransferOwnership && member.role != 'owner')
          AuraIconButton(
            icon: Icons.workspace_premium_outlined,
            tooltip: LocaleKeys.cloud_workspaces_transfer_ownership.tr(),
            onPressed: () => _transfer(context, ref),
          ),
        if (_canChangeRole)
          AuraIconButton(
            icon: member.role == 'admin'
                ? Icons.person_outline
                : Icons.admin_panel_settings_outlined,
            tooltip: LocaleKeys.cloud_workspaces_change_role.tr(),
            onPressed: () => _changeRole(context, ref),
          ),
        if (_canRemove)
          AuraIconButton(
            icon: Icons.person_remove_outlined,
            tooltip: LocaleKeys.common_remove.tr(),
            onPressed: () => _remove(context, ref),
          ),
      ],
    ),
  );

  bool get _canChangeRole =>
      capabilities.canManageAdmins &&
      (member.role == 'admin' || member.role == 'member');

  bool get _canRemove => member.role == 'admin'
      ? capabilities.canManageAdmins
      : member.role == 'member' && capabilities.canManageMembers;

  Future<CloudWorkspaceUseCases> _useCases(WidgetRef ref) async {
    final useCases = await ref.read(
      cloudWorkspaceUseCasesProvider(account).future,
    );
    if (useCases == null)
      throw const AppCloudWorkspaceException(
        LocaleKeys.cloud_errors_unavailable,
      );
    return useCases;
  }

  Future<void> _changeRole(BuildContext context, WidgetRef ref) async {
    final nextRole = member.role == 'admin' ? 'member' : 'admin';
    if (!await _confirm(
      context,
      message: const TextLocale(LocaleKeys.cloud_workspaces_change_role),
      title: _roleLabel(nextRole).tr(context: context),
      detail: AuraColumn(
        crossAxisAlignment: .start,
        spacing: .sm,
        children: [
          Text(member.email.orPlaceholder(member.userId.orPlaceholder())),
          _WorkspaceRoleDescription(role: nextRole, showRoleLabel: true),
        ],
      ),
    )) {
      return;
    }
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).updateMemberRole(
        workspaceId: workspace.id,
        userId: member.userId,
        role: nextRole,
        expectedMemberRevision: member.revision,
      );
      onChanged();
    });
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    if (!await _confirm(
      context,
      message: const TextLocale(LocaleKeys.cloud_workspaces_remove_member),
      detail: Text(member.email.orPlaceholder(member.userId.orPlaceholder())),
    )) {
      return;
    }
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).removeMember(
        workspaceId: workspace.id,
        userId: member.userId,
        expectedMemberRevision: member.revision,
      );
      onChanged();
    });
  }

  Future<void> _transfer(BuildContext context, WidgetRef ref) async {
    if (!await _confirm(
      context,
      message: const TextLocale(LocaleKeys.cloud_workspaces_transfer_confirm),
      detail: Text(member.email.orPlaceholder(member.userId.orPlaceholder())),
    )) {
      return;
    }
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).transferOwnership(
        workspaceId: workspace.id,
        newOwnerUserId: member.userId,
        expectedWorkspaceRevision: workspace.revision,
      );
      onChanged();
    });
  }
}

class const _OutgoingInviteTile({
  required final CloudAccountKey account,
  required final int workspaceId,
  required final CloudWorkspaceInviteSummary invite,
  required final VoidCallback onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AuraTile(
    variant: .surface,
    child: AuraColumn(
      crossAxisAlignment: .start,
      spacing: .xs,
      children: [Text(invite.email), TextLocale(_roleLabel(invite.role))],
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AuraIconButton(
          icon: Icons.refresh,
          tooltip: LocaleKeys.cloud_workspaces_renew_invite.tr(),
          onPressed: () => _renew(context, ref),
        ),
        AuraIconButton(
          icon: Icons.close,
          tooltip: LocaleKeys.cloud_workspaces_revoke_invite.tr(),
          onPressed: () => _revoke(context, ref),
        ),
      ],
    ),
  );

  Future<CloudWorkspaceUseCases> _useCases(WidgetRef ref) async {
    final useCases = await ref.read(
      cloudWorkspaceUseCasesProvider(account).future,
    );
    if (useCases == null)
      throw const AppCloudWorkspaceException(
        LocaleKeys.cloud_errors_unavailable,
      );
    return useCases;
  }

  Future<void> _renew(BuildContext context, WidgetRef ref) async {
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).renewInvite(
        workspaceId: workspaceId,
        inviteId: invite.id,
        expectedInviteRevision: invite.revision,
      );
      onChanged();
    });
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    await _runCloudAction(context, ref, account, () async {
      await (await _useCases(ref)).revokeInvite(
        workspaceId: workspaceId,
        inviteId: invite.id,
        expectedInviteRevision: invite.revision,
      );
      onChanged();
    });
  }
}

class const _WorkspaceRoleDescription({
  required final String role,
  final bool showRoleLabel = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (role) {
    'owner' => _roleDescriptionContent(
      label: const TextLocale(LocaleKeys.workspace_management_cloud_role_owner),
      description: const TextLocale(_ownerRoleDescriptionKey),
      showRoleLabel: showRoleLabel,
    ),
    'admin' => _roleDescriptionContent(
      label: const TextLocale(LocaleKeys.workspace_management_cloud_role_admin),
      description: const TextLocale(_adminRoleDescriptionKey),
      showRoleLabel: showRoleLabel,
    ),
    _ => _roleDescriptionContent(
      label: const TextLocale(
        LocaleKeys.workspace_management_cloud_role_member,
      ),
      description: const TextLocale(_memberRoleDescriptionKey),
      showRoleLabel: showRoleLabel,
    ),
  };
}

Widget _roleDescriptionContent({
  required Widget label,
  required Widget description,
  required bool showRoleLabel,
}) => showRoleLabel
    ? AuraColumn(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: .xs,
        children: [
          AuraText(child: label, style: .body),
          AuraText(child: description),
        ],
      )
    : description;

String _roleLabel(String role) => switch (role) {
  'owner' => LocaleKeys.workspace_management_cloud_role_owner,
  'admin' => LocaleKeys.workspace_management_cloud_role_admin,
  _ => LocaleKeys.workspace_management_cloud_role_member,
};

Future<String?> _prompt(
  BuildContext context, {
  required String title,
  String? initialValue,
  String? message,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showDialog<String>(
    context: context,
    builder: (context) => _WorkspaceNamePrompt(
      title: title,
      initialValue: initialValue,
      message: message,
    ),
  );
}

class const _WorkspaceNamePrompt({
  required final String title,
  required final String? initialValue,
  required final String? message,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: initialValue);
    final promptMessage = message;
    void submit() => Navigator.of(context).pop(controller.text);
    return AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          if (promptMessage != null) Text(promptMessage),
          TextField(
            controller: controller,
            autofocus: true,
            textInputAction: .done,
            onSubmitted: (_) => submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const TextLocale(LocaleKeys.common_cancel),
        ),
        TextButton(
          onPressed: submit,
          child: const TextLocale(LocaleKeys.common_confirm),
        ),
      ],
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required Widget message,
  String? title,
  Widget? detail,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: title == null ? null : Text(title),
      content: detail == null
          ? message
          : AuraColumn(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              spacing: .sm,
              children: [message, detail],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const TextLocale(LocaleKeys.common_cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const TextLocale(LocaleKeys.common_confirm),
        ),
      ],
    ),
  );
  return result ?? false;
}

typedef _InviteRequest = ({String email, String role});

Future<_InviteRequest?> _invitePrompt(
  BuildContext context, {
  required String title,
  required bool allowAdmin,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showDialog<_InviteRequest>(
    context: context,
    builder: (context) =>
        _WorkspaceInvitePrompt(title: title, allowAdmin: allowAdmin),
  );
}

class const _WorkspaceInvitePrompt({
  required final String title,
  required final bool allowAdmin,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final _ = useListenable(controller);
    final role = useState('member');
    void submit() {
      if (controller.text.trim().isEmpty) return;
      Navigator.of(context).pop((email: controller.text, role: role.value));
    }

    return AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: LocaleKeys.workspace_management_cloud_email.tr(),
            ),
            keyboardType: .emailAddress,
            textInputAction: .done,
            onSubmitted: (_) => submit(),
          ),
          if (allowAdmin)
            AuraChoicePicker<String>(
              options: const [
                AuraChoiceOption(
                  value: 'member',
                  label: TextLocale(
                    LocaleKeys.workspace_management_cloud_role_member,
                  ),
                ),
                AuraChoiceOption(
                  value: 'admin',
                  label: TextLocale(
                    LocaleKeys.workspace_management_cloud_role_admin,
                  ),
                ),
              ],
              value: [role.value],
              onChanged: (values) {
                if (values.isEmpty) return;
                role.value = values.first;
              },
            ),
          _WorkspaceRoleDescription(
            key: const ValueKey('workspace_invite_role_description'),
            role: role.value,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const TextLocale(LocaleKeys.common_cancel),
        ),
        TextButton(
          onPressed: controller.text.trim().isEmpty ? null : submit,
          child: const TextLocale(LocaleKeys.common_add),
        ),
      ],
    );
  }
}

String _cloudErrorKey(Object error) {
  if (error case AppCloudWorkspaceException(:final localizationKey))
    return localizationKey;
  try {
    CloudAppErrors.translateException(error, CloudOperationContext.workspace);
  } on CloudAppException catch (translated) {
    return translated.localizationKey;
  }
}
