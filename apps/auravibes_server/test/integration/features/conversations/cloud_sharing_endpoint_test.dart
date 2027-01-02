import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_server/src/features/model_connections/domain/virtual_workspace_model_selection.dart';
import 'package:auravibes_server/src/features/workspace_state/workspace_secret_resolver.dart';
import 'package:auravibes_server/src/features/workspaces/repositories/cloud_workspace_repository.dart'
    as workspace_repo;
import 'package:auravibes_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('CloudSharingEndpoint', (sessionBuilder, endpoints) {
    test(
      'revocation rejects a stale disclosure and revokes existing grants',
      () async {
        final userId = const Uuid().v4().toString();
        final session = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            userId,
            const {},
          ),
        );
        final database = session.build();
        await AuthUser.db.insertRow(
          database,
          AuthUser(id: UuidValue.fromString(userId), scopeNames: const {}),
        );
        await EmailAccount.db.insertRow(
          database,
          EmailAccount(
            authUserId: UuidValue.fromString(userId),
            email: '$userId@example.com',
            passwordHash: 'unused',
          ),
        );
        final now = DateTime.now().toUtc();
        final workspace = await workspace_repo.CloudWorkspaceRepository()
            .createWorkspace(
              database,
              name: 'Workspace',
              ownerUserId: userId,
              now: now,
            );
        await WorkspaceModelConnection.db.insertRow(
          database,
          WorkspaceModelConnection(
            workspaceId: workspace.id!,
            connectionId: 'connection',
            providerId: 'openai',
            name: 'OpenAI',
            hasSecret: true,
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await ApiModel.db.insertRow(
          database,
          ApiModel(
            providerId: 'openai',
            modelId: 'model',
            name: 'Model',
            limitContext: 1000,
            limitOutput: 100,
            modalitiesInput: const ['text'],
            modalitiesOutput: const ['text'],
            costInput: 0,
            costCacheRead: 0,
            costOutput: 0,
            openWeights: false,
            supportsReasoning: false,
            isCanonical: true,
            supportsPriorityMode: false,
            supportsToolCalls: true,
            createdAt: now,
            updatedAt: now,
          ),
        );
        final selectionId = VirtualWorkspaceModelSelectionId.encode(
          connectionId: 'connection',
          modelId: 'model',
        );
        final disclosure = (await endpoints.cloudSharing.disclose(
          session,
          workspace.id!,
          selectionId,
          userId,
        ))!;
        await expectLater(
          endpoints.cloudSharing.disclose(
            session,
            workspace.id!,
            selectionId,
            'another-user',
          ),
          throwsA(
            isA<ConversationException>().having(
              (error) => error.code,
              'code',
              ConversationErrorCode.permissionDenied,
            ),
          ),
        );
        await expectLater(
          endpoints.cloudSharing.approve(
            session,
            workspace.id!,
            selectionId,
            disclosure.routeRevision,
            disclosure.scopeRevision,
            disclosure.consentVersion,
            'another-user',
          ),
          throwsA(
            isA<ConversationException>().having(
              (error) => error.code,
              'code',
              ConversationErrorCode.permissionDenied,
            ),
          ),
        );
        final grant = await endpoints.cloudSharing.approve(
          session,
          workspace.id!,
          selectionId,
          disclosure.routeRevision,
          disclosure.scopeRevision,
          disclosure.consentVersion,
          userId,
        );
        expect(
          (await endpoints.cloudSharing.disclose(
            session,
            workspace.id!,
            selectionId,
            userId,
          ))!.grantId,
          grant.id,
        );
        await endpoints.cloudSharing.revokeAll(session, workspace.id!);
        await expectLater(
          endpoints.cloudSharing.approve(
            session,
            workspace.id!,
            selectionId,
            disclosure.routeRevision,
            disclosure.scopeRevision,
            disclosure.consentVersion,
            userId,
          ),
          throwsA(
            isA<ConversationException>().having(
              (error) => error.code,
              'code',
              ConversationErrorCode.staleRevision,
            ),
          ),
        );
        expect(
          (await CloudProviderGrant.db.findById(
            database,
            grant.id!,
          ))!.revokedAt,
          isNotNull,
        );
        final fresh = (await endpoints.cloudSharing.disclose(
          session,
          workspace.id!,
          selectionId,
          userId,
        ))!;
        expect(fresh.consentVersion, disclosure.consentVersion + 1);
        expect(fresh.grantId, isNull);
        var currentGrant = await endpoints.cloudSharing.approve(
          session,
          workspace.id!,
          selectionId,
          fresh.routeRevision,
          fresh.scopeRevision,
          fresh.consentVersion,
          userId,
        );
        final memberId = const Uuid().v4().toString();
        final memberSession = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            memberId,
            const {},
          ),
        );
        await AuthUser.db.insertRow(
          database,
          AuthUser(id: UuidValue.fromString(memberId), scopeNames: const {}),
        );
        await EmailAccount.db.insertRow(
          database,
          EmailAccount(
            authUserId: UuidValue.fromString(memberId),
            email: '$memberId@example.com',
            passwordHash: 'unused',
          ),
        );
        await WorkspaceMember.db.insertRow(
          database,
          WorkspaceMember(
            workspaceId: workspace.id!,
            userId: memberId,
            role: 'member',
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        final memberDisclosure = (await endpoints.cloudSharing.disclose(
          memberSession,
          workspace.id!,
          selectionId,
          memberId,
        ))!;
        final memberGrant = await endpoints.cloudSharing.approve(
          memberSession,
          workspace.id!,
          selectionId,
          memberDisclosure.routeRevision,
          memberDisclosure.scopeRevision,
          memberDisclosure.consentVersion,
          memberId,
        );
        for (final id in ['shared', 'shared-with-grant', 'revoked']) {
          await Conversation.db.insertRow(
            database,
            Conversation(
              workspaceId: workspace.id!,
              stableId: id,
              title: id,
              modelId: selectionId,
              isPinned: false,
              revision: 1,
              projectionRevision: 1,
              eventSequence: 0,
              executionState: 'idle',
              createdAt: now,
              updatedAt: now,
            ),
          );
          await endpoints.conversation.queueConversationMessage(
            session,
            QueueConversationMessageRequest(
              workspaceId: workspace.id!,
              providerGrantId: currentGrant.id,
              requestId: 'queue-$id',
              conversationId: id,
              expectedProjectionRevision: 1,
              clientMessageId: 'message-$id',
              content: 'Hello',
              attachmentIds: const [],
            ),
          );
        }
        await endpoints.conversation.continueConversation(
          memberSession,
          ContinueConversationRequest(
            workspaceId: workspace.id!,
            requestId: 'shared-continue',
            conversationId: 'shared',
            expectedProjectionRevision: 2,
          ),
        );
        final shared = (await Conversation.db.findFirstRow(
          database,
          where: (table) => table.stableId.equals('shared'),
        ))!;
        final sharedTurn = (await ConversationTurn.db.findFirstRow(
          database,
          where: (table) => table.conversationId.equals(shared.id),
        ))!;
        expect(sharedTurn.initiatorUserId, memberId);
        expect(sharedTurn.providerGrantId, currentGrant.id);
        final sharedJob = (await ConversationJob.db.findFirstRow(
          database,
          where: (table) => table.turnId.equals(sharedTurn.id),
        ))!;
        expect(
          (jsonDecode(sharedJob.payloadJson!) as Map)['actorUserId'],
          memberId,
        );
        Future<WorkspaceSecret> addUserSecret(String owner) =>
            WorkspaceSecret.db.insertRow(
              database,
              WorkspaceSecret(
                workspaceId: workspace.id!,
                secretKind: .provider,
                scope: .user,
                ownerUserId: owner,
                resourceId: 'connection',
                ciphertext: ByteData(1),
                nonce: ByteData(1),
                authenticationTag: ByteData(1),
                algorithm: 'test',
                keyVersion: 1,
                revision: 1,
                createdAt: now,
                updatedAt: now,
              ),
            );
        await addUserSecret(userId);
        final memberSecret = await addUserSecret(memberId);
        final selectedSecret = await const WorkspaceSecretResolver()
            .findForInitiator(
              database,
              workspaceId: workspace.id!,
              kind: .provider,
              initiatorUserId: sharedTurn.initiatorUserId,
              resourceId: 'connection',
              allowWorkspaceFallback: true,
            );
        expect(selectedSecret?.id, memberSecret.id);
        await endpoints.conversation.continueConversation(
          memberSession,
          ContinueConversationRequest(
            workspaceId: workspace.id!,
            requestId: 'shared-with-grant-continue',
            conversationId: 'shared-with-grant',
            expectedProjectionRevision: 2,
            providerGrantId: memberGrant.id,
          ),
        );
        final sharedWithGrant = (await Conversation.db.findFirstRow(
          database,
          where: (table) => table.stableId.equals('shared-with-grant'),
        ))!;
        final dualTurn = (await ConversationTurn.db.findFirstRow(
          database,
          where: (table) => table.conversationId.equals(sharedWithGrant.id),
        ))!;
        expect(dualTurn.providerGrantId, currentGrant.id);
        expect(dualTurn.additionalProviderGrantIds, [memberGrant.id]);
        final thirdId = const Uuid().v4().toString();
        final thirdSession = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            thirdId,
            const {},
          ),
        );
        await AuthUser.db.insertRow(
          database,
          AuthUser(id: UuidValue.fromString(thirdId), scopeNames: const {}),
        );
        await EmailAccount.db.insertRow(
          database,
          EmailAccount(
            authUserId: UuidValue.fromString(thirdId),
            email: '$thirdId@example.com',
            passwordHash: 'unused',
          ),
        );
        await WorkspaceMember.db.insertRow(
          database,
          WorkspaceMember(
            workspaceId: workspace.id!,
            userId: thirdId,
            role: 'member',
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        final thirdDisclosure = (await endpoints.cloudSharing.disclose(
          thirdSession,
          workspace.id!,
          selectionId,
          thirdId,
        ))!;
        final thirdGrant = await endpoints.cloudSharing.approve(
          thirdSession,
          workspace.id!,
          selectionId,
          thirdDisclosure.routeRevision,
          thirdDisclosure.scopeRevision,
          thirdDisclosure.consentVersion,
          thirdId,
        );
        final awaiting = await ConversationTurn.db.updateRow(
          database,
          dualTurn.copyWith(status: 'awaitingApproval'),
        );
        await ConversationToolCall.db.insertRow(
          database,
          ConversationToolCall(
            workspaceId: workspace.id!,
            conversationId: sharedWithGrant.id!,
            turnId: awaiting.id!,
            messageId: awaiting.assistantMessageId!,
            stableId: 'third-tool',
            name: 'tool',
            argumentsJson: '{}',
            argumentsDigest: 'digest',
            status: 'pending',
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await endpoints.conversation.submitToolDecision(
          thirdSession,
          SubmitToolDecisionRequest(
            workspaceId: workspace.id!,
            requestId: 'third-decision',
            conversationId: sharedWithGrant.stableId,
            turnId: awaiting.requestId,
            toolCallId: 'third-tool',
            argumentsDigest: 'digest',
            expectedTurnRevision: awaiting.revision,
            decision: 'deny',
            providerGrantId: thirdGrant.id,
          ),
        );
        final threeActorTurn = (await ConversationTurn.db.findById(
          database,
          awaiting.id!,
        ))!;
        expect(threeActorTurn.providerGrantId, currentGrant.id);
        expect(threeActorTurn.additionalProviderGrantIds, [
          memberGrant.id,
          thirdGrant.id,
        ]);
        final extraOwnerGrant = await endpoints.cloudSharing.approve(
          session,
          workspace.id!,
          selectionId,
          fresh.routeRevision,
          fresh.scopeRevision,
          fresh.consentVersion,
          userId,
        );
        final ownerAwaiting = await ConversationTurn.db.updateRow(
          database,
          threeActorTurn.copyWith(status: 'awaitingApproval'),
        );
        await ConversationToolCall.db.insertRow(
          database,
          ConversationToolCall(
            workspaceId: workspace.id!,
            conversationId: sharedWithGrant.id!,
            turnId: ownerAwaiting.id!,
            messageId: ownerAwaiting.assistantMessageId!,
            stableId: 'owner-tool',
            name: 'tool',
            argumentsJson: '{}',
            argumentsDigest: 'digest',
            status: 'pending',
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await endpoints.conversation.submitToolDecision(
          session,
          SubmitToolDecisionRequest(
            workspaceId: workspace.id!,
            requestId: 'owner-decision',
            conversationId: sharedWithGrant.stableId,
            turnId: ownerAwaiting.requestId,
            toolCallId: 'owner-tool',
            argumentsDigest: 'digest',
            expectedTurnRevision: ownerAwaiting.revision,
            decision: 'deny',
            providerGrantId: extraOwnerGrant.id,
          ),
        );
        final rebound = (await ConversationTurn.db.findById(
          database,
          ownerAwaiting.id!,
        ))!;
        expect(rebound.providerGrantId, currentGrant.id);
        expect(rebound.additionalProviderGrantIds, [
          memberGrant.id,
          thirdGrant.id,
          extraOwnerGrant.id,
        ]);
        await endpoints.cloudSharing.revokeAll(session, workspace.id!);
        await expectLater(
          endpoints.conversation.continueConversation(
            memberSession,
            ContinueConversationRequest(
              workspaceId: workspace.id!,
              requestId: 'revoked-continue',
              conversationId: 'revoked',
              expectedProjectionRevision: 2,
              providerGrantId: memberGrant.id,
            ),
          ),
          throwsA(
            isA<ConversationException>().having(
              (error) => error.code,
              'code',
              ConversationErrorCode.permissionDenied,
            ),
          ),
        );
        final renewed = (await endpoints.cloudSharing.disclose(
          session,
          workspace.id!,
          selectionId,
          userId,
        ))!;
        currentGrant = await endpoints.cloudSharing.approve(
          session,
          workspace.id!,
          selectionId,
          renewed.routeRevision,
          renewed.scopeRevision,
          renewed.consentVersion,
          userId,
        );
        final conversation = await Conversation.db.insertRow(
          database,
          Conversation(
            workspaceId: workspace.id!,
            stableId: 'conversation',
            title: 'Chat',
            modelId: selectionId,
            isPinned: false,
            revision: 1,
            projectionRevision: 1,
            eventSequence: 0,
            executionState: 'idle',
            createdAt: now,
            updatedAt: now,
          ),
        );
        await endpoints.conversation.queueConversationMessage(
          session,
          QueueConversationMessageRequest(
            workspaceId: workspace.id!,
            providerGrantId: currentGrant.id,
            requestId: 'queue',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 1,
            clientMessageId: 'message',
            content: 'Hello',
            attachmentIds: const [],
          ),
        );
        await endpoints.conversation.continueConversation(
          session,
          ContinueConversationRequest(
            workspaceId: workspace.id!,
            requestId: 'continue',
            conversationId: conversation.stableId,
            expectedProjectionRevision: 2,
          ),
        );
        final turn = await ConversationTurn.db.findFirstRow(
          database,
          where: (table) => table.conversationId.equals(conversation.id),
        );
        expect(turn!.providerGrantId, currentGrant.id);
        final legacyTurn = await ConversationTurn.db.updateRow(
          database,
          turn.copyWith(
            providerGrantId: null,
            sharingConsentRequired: false,
            status: 'awaitingApproval',
          ),
        );
        await ConversationToolCall.db.insertRow(
          database,
          ConversationToolCall(
            workspaceId: workspace.id!,
            conversationId: conversation.id!,
            turnId: legacyTurn.id!,
            messageId: legacyTurn.assistantMessageId!,
            stableId: 'tool',
            name: 'tool',
            argumentsJson: '{}',
            argumentsDigest: 'digest',
            status: 'pending',
            revision: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await endpoints.conversation.submitToolDecision(
          session,
          SubmitToolDecisionRequest(
            workspaceId: workspace.id!,
            requestId: 'decision',
            conversationId: conversation.stableId,
            turnId: legacyTurn.requestId,
            toolCallId: 'tool',
            argumentsDigest: 'digest',
            expectedTurnRevision: legacyTurn.revision,
            decision: 'deny',
            providerGrantId: currentGrant.id,
          ),
        );
        expect(
          (await ConversationTurn.db.findById(
            database,
            legacyTurn.id!,
          ))!.providerGrantId,
          currentGrant.id,
        );
      },
    );
  });
}
