import 'package:serverpod/serverpod.dart';

import '../../generated/protocol.dart';
import '../accounts/auth_user_lock.dart';
import '../accounts/authenticated_account_resolver.dart';
import '../model_connections/domain/virtual_workspace_model_selection.dart';
import 'engine/cloud_provider_route.dart';

class CloudSharingEndpoint extends Endpoint {
  Future<void> revokeAllForAccount(Session session) async {
    final account = await const AuthenticatedAccountResolver()(session);
    await session.db.transaction((transaction) async {
      final user = await const AuthUserLock().lock(
        session,
        userId: account.userId,
        transaction: transaction,
      );
      if (user == null) {
        throw ConversationException(
          code: ConversationErrorCode.permissionDenied,
        );
      }
      final states = await CloudProviderConsentState.db.find(
        session,
        where: (table) => table.userId.equals(account.userId),
        transaction: transaction,
      );
      for (final state in states) {
        await CloudProviderConsentState.db.updateRow(
          session,
          state.copyWith(version: state.version + 1),
          transaction: transaction,
        );
      }
      final grants = await CloudProviderGrant.db.find(
        session,
        where: (table) =>
            table.userId.equals(account.userId) & table.revokedAt.equals(null),
        transaction: transaction,
      );
      final now = DateTime.now().toUtc();
      for (final grant in grants) {
        await CloudProviderGrant.db.updateRow(
          session,
          grant.copyWith(revokedAt: now),
          transaction: transaction,
        );
      }
    });
  }

  Future<CloudProviderDisclosure?> disclose(
    Session session,
    int workspaceId,
    String selectionId,
    String expectedUserId,
  ) async {
    final account = await const AuthenticatedAccountResolver()(session);
    if (account.userId != expectedUserId) {
      throw ConversationException(code: ConversationErrorCode.permissionDenied);
    }
    return session.db.transaction((transaction) async {
      await _lockAccess(session, workspaceId, account.userId, transaction);
      final state = await _consentState(
        session,
        workspaceId,
        account.userId,
        transaction,
      );
      return _disclose(
        session,
        workspaceId,
        account.userId,
        selectionId,
        state.version,
        transaction,
      );
    });
  }

  Future<CloudProviderGrant> approve(
    Session session,
    int workspaceId,
    String selectionId,
    String routeRevision,
    String scopeRevision,
    int consentVersion,
    String expectedUserId,
  ) async {
    final account = await const AuthenticatedAccountResolver()(session);
    if (account.userId != expectedUserId) {
      throw ConversationException(code: ConversationErrorCode.permissionDenied);
    }
    return session.db.transaction((transaction) async {
      await _lockAccess(session, workspaceId, account.userId, transaction);
      final state = await _consentState(
        session,
        workspaceId,
        account.userId,
        transaction,
      );
      final disclosure = await _disclose(
        session,
        workspaceId,
        account.userId,
        selectionId,
        state.version,
        transaction,
      );
      if (disclosure == null ||
          disclosure.routeRevision != routeRevision ||
          disclosure.scopeRevision != scopeRevision ||
          state.version != consentVersion) {
        throw ConversationException(code: ConversationErrorCode.staleRevision);
      }
      return CloudProviderGrant.db.insertRow(
        session,
        CloudProviderGrant(
          workspaceId: workspaceId,
          userId: account.userId,
          routeRevision: routeRevision,
          scopeRevision: scopeRevision,
          recipient: disclosure.recipient,
          createdAt: DateTime.now().toUtc(),
        ),
        transaction: transaction,
      );
    });
  }

  Future<void> revokeAll(Session session, int workspaceId) async {
    final account = await const AuthenticatedAccountResolver()(session);
    await session.db.transaction((transaction) async {
      await _lockAccess(session, workspaceId, account.userId, transaction);
      final state = await _consentState(
        session,
        workspaceId,
        account.userId,
        transaction,
      );
      await CloudProviderConsentState.db.updateRow(
        session,
        state.copyWith(version: state.version + 1),
        transaction: transaction,
      );
      final grants = await CloudProviderGrant.db.find(
        session,
        where: (table) =>
            table.workspaceId.equals(workspaceId) &
            table.userId.equals(account.userId) &
            table.revokedAt.equals(null),
        transaction: transaction,
      );
      final now = DateTime.now().toUtc();
      for (final grant in grants) {
        await CloudProviderGrant.db.updateRow(
          session,
          grant.copyWith(revokedAt: now),
          transaction: transaction,
        );
      }
    });
  }
}

Future<CloudProviderDisclosure?> _disclose(
  Session session,
  int workspaceId,
  String userId,
  String selectionId,
  int consentVersion,
  Transaction transaction,
) async {
  final selection = await const VirtualWorkspaceModelSelectionResolver()
      .resolve(
        session,
        workspaceId: workspaceId,
        selectionId: selectionId,
        transaction: transaction,
      );
  if (selection == null) return null;
  final route = cloudProviderRoute(
    selection.connection,
    selection.model.modelId,
  );
  if (route == null) return null;
  final grant = await CloudProviderGrant.db.findFirstRow(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) &
        table.userId.equals(userId) &
        table.routeRevision.equals(route.revision) &
        table.scopeRevision.equals(cloudProviderScopeRevision) &
        table.recipient.equals(route.recipient) &
        table.revokedAt.equals(null),
    transaction: transaction,
  );
  return CloudProviderDisclosure(
    recipient: route.recipient,
    recipientRoute: route.recipientRoute,
    downstreamRecipientUnknown: route.downstreamRecipientUnknown,
    routeRevision: route.revision,
    scopeRevision: cloudProviderScopeRevision,
    dataCategories: const ['conversation', 'attachments', 'tool_results'],
    consentVersion: consentVersion,
    grantId: grant?.id,
  );
}

Future<CloudProviderConsentState> _consentState(
  Session session,
  int workspaceId,
  String userId,
  Transaction transaction,
) async {
  final state = await CloudProviderConsentState.db.findFirstRow(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) & table.userId.equals(userId),
    transaction: transaction,
  );
  return state ??
      await CloudProviderConsentState.db.insertRow(
        session,
        CloudProviderConsentState(
          workspaceId: workspaceId,
          userId: userId,
          version: 0,
        ),
        transaction: transaction,
      );
}

Future<void> _lockAccess(
  Session session,
  int workspaceId,
  String userId,
  Transaction transaction,
) async {
  final user = await const AuthUserLock().lock(
    session,
    userId: userId,
    transaction: transaction,
  );
  if (user == null) {
    throw ConversationException(code: ConversationErrorCode.permissionDenied);
  }
  final workspace = await CloudWorkspace.db.findFirstRow(
    session,
    where: (table) =>
        table.id.equals(workspaceId) &
        table.deletedAt.equals(null) &
        table.erasureRequestedAt.equals(null),
    transaction: transaction,
    lockMode: LockMode.forUpdate,
  );
  if (workspace == null) {
    throw ConversationException(code: ConversationErrorCode.permissionDenied);
  }
  final member = await WorkspaceMember.db.findFirstRow(
    session,
    where: (table) =>
        table.workspaceId.equals(workspaceId) &
        table.userId.equals(userId) &
        table.removedAt.equals(null),
    transaction: transaction,
    lockMode: LockMode.forUpdate,
  );
  if (member == null) {
    throw ConversationException(code: ConversationErrorCode.permissionDenied);
  }
}
