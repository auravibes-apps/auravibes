import 'package:auravibes_app/data/repositories/cloud_workspace_folder_repository.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_folder.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_resource_store.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart' as cloud;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

void main() {
  test('folder pagination rejects repeated cursors', () async {
    final store = _Store();
    var calls = 0;
    when(() => store.read(pages: any(named: 'pages'))).thenAnswer((_) async {
      calls++;
      if (calls > 3) throw StateError('Unbounded pagination');

      return cloud.ReadWorkspaceStateResponse(
        pages: [
          cloud.WorkspaceResourcePage(
            resourceKind: .folder,
            resources: [],
            nextResourceId: 'same',
          ),
        ],
        currentSequence: 0,
        events: [],
        requiresSnapshot: false,
      );
    });
    final repository = CloudWorkspaceFolderRepository(store);

    await expectLater(
      repository.list(),
      throwsA(isA<WorkspaceFolderException>()),
    );
    expect(calls, 2);
  });
}

class _Store extends Mock implements CloudWorkspaceResourceStore;
