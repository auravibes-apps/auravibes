import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/database/drift/enums/messages_table_type.dart';
import 'package:auravibes_app/data/repositories/attachment_file_store.dart';
import 'package:auravibes_app/data/repositories/local_workspace_asset_erasure.dart';
import 'package:auravibes_app/data/repositories/workspace_compaction_settings_repository.dart';
import 'package:auravibes_app/data/repositories/workspace_repository.dart';
import 'package:auravibes_app/domain/entities/compaction_settings.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/domain/enums/workspace_type.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../database/drift/database_test_utils.dart';

void main() {
  group('WorkspaceRepository', () {
    final database = AppDatabase(
      connection: DatabaseConnection(NativeDatabase.memory()),
    );
    var repository = WorkspaceRepository(database);

    setUp(() async {
      await clearAppDatabase(database);
      repository = WorkspaceRepository(database);
    });

    tearDownAll(database.close);

    test('rejects an empty workspace name before saving', () async {
      await expectLater(
        repository.createWorkspace(
          const WorkspaceToCreate(name: '', type: .local),
        ),
        throwsA(
          isA<WorkspaceValidationException>().having(
            (error) => error.message,
            'message',
            'Workspace name cannot be empty',
          ),
        ),
      );
      expect(await repository.getWorkspaceCount(), 0);
    });

    test('timestamp updates succeed only for existing workspaces', () async {
      final workspace = await repository.createWorkspace(
        const WorkspaceToCreate(name: 'Local', type: .local),
      );
      expect(await repository.patchWorkspaceTimestamp(workspace.id), isTrue);
      expect(await repository.patchWorkspaceTimestamp('missing'), isFalse);
      expect(await repository.workspaceExists('missing'), isFalse);
    });

    test('should create and retrieve a workspace', () async {
      // Arrange.
      const workspace = WorkspaceToCreate(name: 'Test Workspace', type: .local);

      // Act.
      final createResult = await repository.createWorkspace(workspace);
      final getResult = await repository.getWorkspaceById(createResult.id);

      // Assert.
      expect(createResult.name, 'Test Workspace');
      expect(createResult.type, WorkspaceType.local);

      expect(
        (getResult ?? fail('Expected getResult to be non-null')).id,
        createResult.id,
      );
      expect(getResult.name, 'Test Workspace');
    });

    test('should retrieve all workspaces', () async {
      // Arrange.
      const workspace1 = WorkspaceToCreate(
        name: 'Test Workspace 1',
        type: .local,
      );
      const workspace2 = WorkspaceToCreate(
        name: 'Test Workspace 2',
        type: .remote,
        url: 'https://example.com',
      );

      // Act.
      final _ = await repository.createWorkspace(workspace1);
      final _ = await repository.createWorkspace(workspace2);
      final result = await repository.getAllWorkspaces();

      // Assert.
      expect(result.length, 2);
      expect(result.firstOrNull?.name, 'Test Workspace 1');
      expect(result[1].name, 'Test Workspace 2');
    });

    test('duplicates safe settings without copying workspace data', () async {
      const workspace = WorkspaceToCreate(
        name: 'Source Workspace',
        type: .local,
      );
      final source = await repository.createWorkspace(workspace);
      final compactionRepository = WorkspaceCompactionSettingsRepository(
        database.workspaceCompactionSettingsDao,
      );
      final _ = await compactionRepository.saveOverrides(
        source.id,
        const CompactionSettings(
          autoCompactionEnabled: false,
          usagePercentageThreshold: 55,
          remainingTokenThreshold: 4000,
        ),
      );
      final _ = await database.conversationDao.insertConversation(
        .new(
          workspaceId: Value(source.id),
          title: const Value('Private conversation'),
        ),
      );
      final _ = await database
          .into(database.tools)
          .insert(
            ToolsCompanion.insert(
              workspaceId: source.id,
              toolId: 'private_tool',
            ),
          );
      final _ = await database
          .into(database.serviceConnections)
          .insert(
            ServiceConnectionsCompanion.insert(
              name: 'Private credential',
              serviceId: 'private-service',
              kind: .customHttp,
              authenticationType: .apiKey,
              encryptedAuthValue: const Value('encrypted-secret'),
              workspaceId: source.id,
            ),
          );

      final duplicate = await repository.duplicateWorkspace(
        source.id,
        name: 'Source Copy',
      );

      final copiedSettings = await compactionRepository.getEffectiveSettings(
        duplicate.id,
      );
      expect(duplicate.type, WorkspaceType.local);
      expect(copiedSettings.autoCompactionEnabled, isFalse);
      expect(copiedSettings.usagePercentageThreshold, 55);
      expect(copiedSettings.remainingTokenThreshold, 4000);
      expect(
        await database.conversationDao
            .watchConversationsByWorkspace(duplicate.id)
            .first,
        isEmpty,
      );
      expect(
        await database.workspaceToolsDao.getWorkspaceTools(duplicate.id),
        isEmpty,
      );
      expect(
        await (database.select(
          database.serviceConnections,
        )..where((row) => row.workspaceId.equals(duplicate.id))).get(),
        isEmpty,
      );
      expect(await repository.getWorkspaceById(source.id), source);
    });

    test('should update a workspace', () async {
      // Arrange.
      const workspace = WorkspaceToCreate(name: 'Test Workspace', type: .local);
      final createdWorkspace = await repository.createWorkspace(workspace);

      const updatedWorkspace = WorkspacePatch(name: 'Updated Workspace');

      // Act.
      final result = await repository.patchWorkspace(
        createdWorkspace.id,
        updatedWorkspace,
      );

      // Assert.
      expect(result.name, 'Updated Workspace');
    });

    test('should reject empty workspace patch', () async {
      // Arrange.
      const workspace = WorkspaceToCreate(name: 'Test Workspace', type: .local);
      final createdWorkspace = await repository.createWorkspace(workspace);

      // Act + Assert.
      await expectLater(
        repository.patchWorkspace(createdWorkspace.id, const WorkspacePatch()),
        throwsA(
          isA<WorkspaceValidationException>().having(
            (error) => error.message,
            'message',
            'At least one field must be provided',
          ),
        ),
      );
    });

    test('should reject invalid merged workspace patch invariants', () async {
      // Arrange.
      const localWorkspace = WorkspaceToCreate(
        name: 'Local Workspace',
        type: .local,
      );
      const remoteWorkspace = WorkspaceToCreate(
        name: 'Remote Workspace',
        type: .remote,
        url: 'https://example.com',
      );
      final createdLocal = await repository.createWorkspace(localWorkspace);
      final createdRemote = await repository.createWorkspace(remoteWorkspace);

      // Act + Assert: local + URL should fail.
      await expectLater(
        repository.patchWorkspace(
          createdLocal.id,
          const WorkspacePatch(url: 'https://invalid-for-local.com'),
        ),
        throwsA(isA<WorkspaceValidationException>()),
      );

      // Act and assert that changing remote to local without clearing URL
      // should fail.
      await expectLater(
        repository.patchWorkspace(
          createdRemote.id,
          const WorkspacePatch(type: .local),
        ),
        throwsA(isA<WorkspaceValidationException>()),
      );
    });

    test('should delete a workspace', () async {
      // Arrange.
      const workspace = WorkspaceToCreate(name: 'Test Workspace', type: .local);
      final cretadWorkspace = await repository.createWorkspace(workspace);

      // Act.
      final deleteResult = await repository.deleteWorkspace(cretadWorkspace.id);
      final getResult = await repository.getWorkspaceById(cretadWorkspace.id);

      // Assert.
      expect(deleteResult, true);

      expect(getResult, isNull);
    });

    test('should delete attachment files when deleting workspace', () async {
      final fileStore = _FakeAttachmentFileStore();
      repository = WorkspaceRepository(
        database,
        attachmentFileStore: fileStore,
      );
      const workspace = WorkspaceToCreate(name: 'Test Workspace', type: .local);
      final createdWorkspace = await repository.createWorkspace(workspace);
      final conversation = await database.conversationDao.insertConversation(
        .new(
          workspaceId: Value(createdWorkspace.id),
          title: const Value('Conversation'),
        ),
      );
      final message = await database.messageDao.insertMessage(
        .new(
          conversationId: Value(conversation.id),
          content: const Value('see attachment'),
          messageType: const Value(MessagesTableType.text),
          isUser: const Value(true),
          status: const Value(MessageTableStatus.sent),
        ),
      );
      final _ = await database
          .into(database.messageAttachments)
          .insert(
            MessageAttachmentsCompanion(
              messageId: .new(message.id),
              localPath: const Value('/support/image.png'),
              fileName: const Value('image.png'),
              displayName: const Value('image.png'),
              mimeType: const Value('image/png'),
              modality: .new(MessageAttachmentModality.image.name),
              sizeBytes: const Value(10),
            ),
          );

      expect(await repository.deleteWorkspace(createdWorkspace.id), isTrue);
      await LocalWorkspaceAssetErasure(database, fileStore).flush();

      expect(fileStore.deleted, ['/support/image.png']);
    });

    test('should search workspaces by name', () async {
      // Arrange.
      const workspace1 = WorkspaceToCreate(
        name: 'Development Workspace',
        type: .local,
      );
      const workspace2 = WorkspaceToCreate(
        name: 'Production Workspace',
        type: .remote,
        url: 'https://example.com',
      );

      final _ = await repository.createWorkspace(workspace1);
      final _ = await repository.createWorkspace(workspace2);

      // Act.
      final result = await repository.searchWorkspacesByName('Development');

      // Assert.
      expect(result.length, 1);
      expect(result.firstOrNull?.name, 'Development Workspace');
    });

    test('should handle invalid workspace creation', () async {
      // Arrange - Create invalid workspace (local with URL).
      const invalidWorkspace = WorkspaceToCreate(
        name: 'Test Workspace',
        type: .local,
        url: 'https://example.com', // Local workspace shouldn't have URL.
      );

      // Act.
      await expectLater(
        repository.createWorkspace(invalidWorkspace),
        throwsA(isA<WorkspaceValidationException>()),
      );
    });

    test('should reject remote workspace without URL', () async {
      const invalidWorkspace = WorkspaceToCreate(
        name: 'Remote Workspace',
        type: .remote,
      );

      await expectLater(
        repository.createWorkspace(invalidWorkspace),
        throwsA(
          isA<WorkspaceValidationException>().having(
            (error) => error.message,
            'message',
            'Remote workspace must have a URL or cloud ID',
          ),
        ),
      );
    });

    test('should upsert cloud mirror without duplicate rows', () async {
      final first = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-1',
        cloudAccountId: 'account-1',
        name: 'Cloud One',
        serverUrl: 'http://localhost:8080/',
      );

      final second = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-1',
        cloudAccountId: 'account-1',
        name: 'Cloud One Renamed',
        serverUrl: 'http://localhost:8080/',
      );

      expect(second.id, first.id);
      expect(second.name, 'Cloud One Renamed');
      expect(await repository.getWorkspaceCount(), 1);
    });

    test('should isolate cloud mirrors by server and account', () async {
      final first = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-1',
        cloudAccountId: 'account-1',
        name: 'First',
        serverUrl: 'https://one.example/',
      );
      final second = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-1',
        cloudAccountId: 'account-2',
        name: 'Second',
        serverUrl: 'https://two.example/',
      );

      expect(first.id, isNot(second.id));
      expect(await repository.getWorkspaceCount(), 2);
      expect(
        await repository.getCloudWorkspaceMirrorByCloudId(
          'cloud-1',
          cloudAccountId: 'account-1',
          serverUrl: 'https://one.example/',
        ),
        first,
      );
      expect(
        await repository.getCloudWorkspaceMirror(
          cloudWorkspaceId: 'cloud-1',
          cloudAccountId: 'account-2',
          serverUrl: 'https://two.example/',
        ),
        second,
      );
      expect(
        await repository.getCloudWorkspaceMirrorByCloudId(
          'cloud-1',
          cloudAccountId: 'account-1',
          serverUrl: 'https://two.example/',
        ),
        isNull,
      );
    });

    test('should delete cloud mirrors for removed account', () async {
      final _ = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-1',
        cloudAccountId: 'account-1',
        name: 'Cloud One',
        serverUrl: 'http://localhost:8080/',
      );
      final _ = await repository.upsertCloudWorkspaceMirror(
        cloudWorkspaceId: 'cloud-2',
        cloudAccountId: 'account-2',
        name: 'Cloud Two',
        serverUrl: 'http://localhost:8080/',
      );

      final deleted = await repository.deleteCloudWorkspaceMirrorsForAccount(
        'account-1',
        serverUrl: 'http://localhost:8080/',
      );

      expect(deleted, 1);
      expect(await repository.getWorkspaceCount(), 1);
      expect(
        await repository.getCloudWorkspaceMirrorByCloudId(
          'cloud-1',
          cloudAccountId: 'account-1',
          serverUrl: 'http://localhost:8080/',
        ),
        isNull,
      );
    });
  });
}

class _FakeAttachmentFileStore extends AttachmentFileStore {
  final deleted = <String>[];

  @override
  Future<void> deleteFile(String localPath) async {
    deleted.add(localPath);
  }
}
