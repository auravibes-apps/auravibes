import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/skills_repository.dart';
import 'package:auravibes_app/data/repositories/workspace_repository.dart';
import 'package:auravibes_app/domain/entities/skill_entity.dart';
import 'package:auravibes_app/domain/entities/workspace_entity.dart';
import 'package:auravibes_app/features/markdown/screens/markdown_editor_screen.dart';
import 'package:auravibes_app/features/skills/providers/cloud_skill_store_provider.dart';
import 'package:auravibes_app/features/skills/screens/skill_detail_screen.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_app.dart';

void main() {
  testWidgets('skill description preserves Markdown source through editing', (
    tester,
  ) async {
    final database = AppDatabase(connection: NativeDatabase.memory());
    addTearDown(database.close);
    final workspace = await WorkspaceRepository(database).createWorkspace(
      const WorkspaceToCreate(name: 'Research workspace', type: .local),
    );
    final repository = SkillsRepository(database);
    final skill = await repository.createSkill(
      workspace.id,
      const SkillToCreate(
        kind: .template,
        title: 'Research notes',
        description: 'file_name_x and [# a](https://example.com)',
        content: 'Keep primary sources.',
      ),
    );
    await tester.runAsync(
      () => tester.pumpWidget(
        TestableApp(
          child: SkillDetailScreen(
            workspaceId: workspace.id,
            skillId: skill.id,
          ),
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            cloudWorkspaceStateGatewayProvider.overrideWith(
              (_, _) async => null,
            ),
            cloudSkillStoreProvider(workspace.id).overrideWithValue(null),
          ],
          workspaceId: workspace.id,
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit description'));
    await tester.tap(find.text('Edit description'));
    final _ = await tester.pumpAndSettle();
    final input = find.descendant(
      of: find.byType(MarkdownEditorScreen),
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(input).controller.text,
      'file_name_x and [# a](https://example.com)',
    );
    const updated = 'file_name_x and [---](https://example.com)';
    await tester.enterText(input, updated);
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save skill'));
    await tester.tap(find.text('Save skill'));
    await tester.runAsync(() async {
      for (var i = 0; i < 30; i++) {
        if ((await repository.getSkillById(skill.id))?.description == updated) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      fail('Skill description was not persisted');
    });
    expect((await repository.getSkillById(skill.id))?.description, updated);
  });

  testWidgets('renders Skill instructions and connector references', (
    tester,
  ) async {
    final database = AppDatabase(connection: NativeDatabase.memory());
    addTearDown(database.close);
    final workspace = await WorkspaceRepository(database).createWorkspace(
      const WorkspaceToCreate(name: 'Research workspace', type: .local),
    );
    final skill = await SkillsRepository(database).createSkill(
      workspace.id,
      const SkillToCreate(
        kind: .template,
        title: 'Research notes',
        description: 'Collect evidence.',
        content: 'Keep primary sources.',
        connectorToolIds: ['connector/openai/web_search'],
      ),
    );

    await tester.runAsync(
      () => tester.pumpWidget(
        TestableApp(
          child: SkillDetailScreen(
            workspaceId: workspace.id,
            skillId: skill.id,
          ),
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            cloudWorkspaceStateGatewayProvider.overrideWith(
              (_, _) async => null,
            ),
            cloudSkillStoreProvider(workspace.id).overrideWithValue(null),
          ],
          workspaceId: workspace.id,
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();

    expect(find.byType(SkillDetailScreen), findsOneWidget);
    expect(find.text('Research notes'), findsOneWidget);
    expect(find.text('Keep primary sources.'), findsOneWidget);
    expect(find.text('connector/openai/web_search'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
