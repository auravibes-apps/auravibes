// Required: Tests repeat finders and fixture lookups for clarity.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/conversation_labels_repository.dart';
import 'package:auravibes_app/data/repositories/conversation_repository.dart';
import 'package:auravibes_app/data/repositories/workspace_tools_repository.dart';
import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/conversation_list_query_options.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/domain/enums/workspace_type.dart';
import 'package:auravibes_app/features/chats/models/chat_draft.dart';
import 'package:auravibes_app/features/chats/models/conversation_archive.dart';
import 'package:auravibes_app/features/chats/models/conversation_archive_export_preview.dart';
import 'package:auravibes_app/features/chats/models/conversation_list_scope.dart';
import 'package:auravibes_app/features/chats/notifiers/conversation_draft.dart';
import 'package:auravibes_app/features/chats/providers/agent_cancellation_runtime.dart';
import 'package:auravibes_app/features/chats/providers/cloud_conversation_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_archive_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_draft_cleanup_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_labels_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_labels_repository_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_providers.dart';
import 'package:auravibes_app/features/chats/providers/conversation_repository_provider.dart';
import 'package:auravibes_app/features/chats/providers/delete_conversation_provider.dart';
import 'package:auravibes_app/features/chats/services/cloud_chat_gateway.dart';
import 'package:auravibes_app/features/chats/services/conversation_archive_file_service.dart';
import 'package:auravibes_app/features/chats/usecases/conversation_archive_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/delete_conversation_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/local_chat_attachment_usecase.dart';
import 'package:auravibes_app/features/chats/widgets/chat_list_widget.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_archive_export_review_dialog.dart';
import 'package:auravibes_app/features/models/providers/workspace_model_selections_providers.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_state_gateway.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:collection/collection.dart';
import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/test_app.dart';

void main() {
  setUpAll(() => registerFallbackValue(_DeleteConversationRequestFake()));
  Widget buildSubject({
    required String workspaceId,
    required List<Object> overrides,
    Widget? content,
    Locale startLocale = const Locale('en'),
  }) {
    final labelDatabase = AppDatabase(
      connection: DatabaseConnection(NativeDatabase.memory()),
    );
    addTearDown(labelDatabase.close);

    return TestableApp(
      child: Theme(
        data: .new(),
        child: Portal(
          child: Material(
            child: content ?? ChatListWidget(workspaceId: workspaceId),
          ),
        ),
      ),
      overrides: [
        ...overrides,
        conversationLabelsRepositoryProvider.overrideWithValue(
          _PassthroughConversationLabelsRepository(labelDatabase),
        ),
        conversationLabelsStreamProvider.overrideWith(
          (ref, workspaceId) => Stream.value(const []),
        ),
      ],
      workspaceId: workspaceId,
      workspaceSession: .new(LocalWorkspaceRef(localWorkspaceId: workspaceId)),
      startLocale: startLocale,
    );
  }

  ConversationEntity _createConversation({
    String id = 'conv-1',
    String title = 'Test Chat',
    bool isPinned = false,
    String? modelId,
  }) {
    return ConversationEntity(
      id: id,
      title: title,
      workspaceId: 'ws-1',
      isPinned: isPinned,
      createdAt: .new(2025),
      updatedAt: .new(2025),
      modelId: modelId,
    );
  }

  Future<void> pumpAndInit(WidgetTester tester, Widget widget) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(widget);
    });
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('ChatListWidget', () {
    testWidgets('localizes and exposes attachment review controls', (
      tester,
    ) async {
      ({bool includeAttachments})? decision;
      final preview = ConversationArchiveExportPreview(
        sourceConversations: [
          ConversationArchivePreviewConversation(
            conversationId: 'conversation-1',
            title: 'Investigation',
            sourceAttachments: const [
              ConversationArchivePreviewAttachment(
                attachmentId: 'attachment-1',
                fileName: 'informe.pdf',
                mimeType: 'application/pdf',
                sizeBytes: 2048,
              ),
            ],
          ),
        ],
      );
      final emptyPreview = ConversationArchiveExportPreview(
        sourceConversations: [
          ConversationArchivePreviewConversation(
            conversationId: 'conversation-2',
            title: 'Notas',
            sourceAttachments: const [],
          ),
        ],
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: const [],
          startLocale: const Locale('es'),
          content: Builder(
            builder: (context) {
              Future<void> openReview(
                ConversationArchiveExportPreview value,
              ) async {
                decision = await ConversationArchiveExportReviewDialog.show(
                  context,
                  fileName: 'conversation.auravibes.json',
                  preview: value,
                );
              }

              return Column(
                children: [
                  TextButton(
                    onPressed: () => openReview(preview),
                    child: const Text('Open review'),
                  ),
                  TextButton(
                    onPressed: () => openReview(emptyPreview),
                    child: const Text('Open empty review'),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open review'));
      final _ = await tester.pumpAndSettle();
      final accent = String.fromCharCode(243);
      final reviewTitle =
          'Revisa la copia de seguridad de tu conversaci${accent}n';
      expect(find.text(reviewTitle), findsOneWidget);
      expect(find.text('informe.pdf'), findsOneWidget);
      expect(find.text('Tipo: application/pdf'), findsOneWidget);
      final checkbox = find.byKey(
        const ValueKey('archive-export-include-attachments'),
      );
      final semantics = tester.getSemantics(checkbox);
      expect(semantics.label, contains('Incluir archivos adjuntos'));
      expect(tester.widget<CheckboxListTile>(checkbox).value, isTrue);

      await tester.tap(find.text('Continuar para guardar'));
      final _ = await tester.pumpAndSettle();
      expect(decision, (includeAttachments: true));

      decision = null;
      await tester.tap(find.text('Open empty review'));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Sin archivos adjuntos'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('archive-export-include-attachments')),
        findsNothing,
      );
      await tester.tap(find.text('Cancelar'));
      final _ = await tester.pumpAndSettle();
      expect(decision, isNull);
    });

    testWidgets('shows empty state when no chats', (tester) async {
      final repo = _StubConversationRepository(conversationsStream: .value([]));

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.byIcon(Icons.chat_outlined), findsOneWidget);
    });

    testWidgets('shows loading spinner while loading', (tester) async {
      final controller = StreamController<List<ConversationEntity>>();
      addTearDown(controller.close);

      final repo = _StubConversationRepository(
        conversationsStream: controller.stream,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.byType(AuraSpinner), findsOneWidget);
    });

    testWidgets('renders chat tiles for conversations', (tester) async {
      final conversations = [
        _createConversation(title: 'Chat One'),
        _createConversation(id: 'conv-2', title: 'Chat Two'),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.text('Chat One'), findsOneWidget);
      expect(find.text('Chat Two'), findsOneWidget);
    });

    testWidgets(
      'shows and updates draft badges for the matching workspace conversation',
      (tester) async {
        final conversations = [
          _createConversation(title: 'Pinned Chat', isPinned: true),
          _createConversation(id: 'conv-2', title: 'Attachment Chat'),
          _createConversation(id: 'conv-3', title: 'Whitespace Chat'),
          _createConversation(id: 'conv-4', title: 'Empty Chat'),
        ];
        final repo = _StubConversationRepository(
          conversationsStream: .value(conversations),
        );
        ProviderContainer? providerContainer;

        await pumpAndInit(
          tester,
          buildSubject(
            workspaceId: 'ws-1',
            overrides: [
              conversationRepositoryProvider.overrideWithValue(repo),
              listWorkspaceModelSelectionsProvider.overrideWith(
                (ref, workspaceId) => Stream.value([]),
              ),
            ],
            content: Consumer(
              builder: (context, ref, _) {
                providerContainer = ProviderScope.containerOf(context);

                return const ChatListWidget(workspaceId: 'ws-1');
              },
            ),
          ),
        );

        final container =
            providerContainer ??
            (throw StateError('Chat list provider container was unavailable'));
        const attachment = MessageAttachmentToCreate(
          localPath: '/tmp/report.pdf',
          fileName: 'report.pdf',
          displayName: 'report.pdf',
          mimeType: 'application/pdf',
          modality: .file,
          sizeBytes: 2048,
        );

        container
            .read(conversationDraftProvider('ws-2', 'conv-1').notifier)
            .save(const ChatDraft(text: 'Other workspace draft'));
        container
            .read(conversationDraftProvider('ws-1', 'conv-2').notifier)
            .save(const ChatDraft(text: '', attachments: [attachment]));
        container
            .read(conversationDraftProvider('ws-1', 'conv-3').notifier)
            .save(const ChatDraft(text: '  \n  '));
        container
            .read(conversationDraftProvider('ws-1', 'conv-4').notifier)
            .save(const ChatDraft(text: ''));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('conversation-draft-marker-conv-1')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('conversation-draft-marker-conv-2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('conversation-draft-marker-conv-3')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('conversation-draft-marker-conv-4')),
          findsNothing,
        );
        expect(find.text('Draft'), findsOneWidget);

        final firstDraft = container.read(
          conversationDraftProvider('ws-1', 'conv-1').notifier,
        )..save(const ChatDraft(text: 'Unsent message'));
        await tester.pump();

        final firstMarker = find.byKey(
          const ValueKey('conversation-draft-marker-conv-1'),
        );
        expect(firstMarker, findsOneWidget);
        expect(tester.getSemantics(firstMarker).label, 'Draft');
        expect(
          find.byKey(const ValueKey('conversation-draft-marker-conv-2')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.push_pin_outlined), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('conversation-selection-conv-1')),
        );
        await tester.pump();
        expect(
          tester
              .widget<AuraCheckbox>(
                find.byKey(const ValueKey('conversation-selection-conv-1')),
              )
              .value,
          isTrue,
        );

        firstDraft.save(const ChatDraft(text: 'Edited message'));
        await tester.pump();
        expect(firstMarker, findsOneWidget);

        firstDraft.clear();
        await tester.pump();
        expect(firstMarker, findsNothing);
      },
    );

    testWidgets('localizes the accessible draft badge in Spanish', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation(title: 'Chat')]),
      );
      ProviderContainer? providerContainer;

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          startLocale: const Locale('es'),
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
          content: Consumer(
            builder: (context, ref, _) {
              providerContainer = ProviderScope.containerOf(context);

              return const ChatListWidget(workspaceId: 'ws-1');
            },
          ),
        ),
      );

      final container =
          providerContainer ??
          (throw StateError('Chat list provider container was unavailable'));
      container
          .read(conversationDraftProvider('ws-1', 'conv-1').notifier)
          .save(const ChatDraft(text: 'Mensaje pendiente'));
      await tester.pump();

      final marker = find.byKey(
        const ValueKey('conversation-draft-marker-conv-1'),
      );
      expect(marker, findsOneWidget);
      expect(find.text('Borrador'), findsOneWidget);
      expect(tester.getSemantics(marker).label, 'Borrador');
    });

    testWidgets(
      'shows isolated live sub-agent counts and routes the selected child',
      (tester) async {
        final repo = _StubConversationRepository(
          conversationsStream: .value([
            _createConversation(title: 'Release Plan'),
            _createConversation(id: 'conv-2', title: 'Design Brief'),
          ]),
        );
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
            GoRoute(
              path: '/workspaces/:workspaceId/chats/:chatId/sub-agents/:subAgentConversationId',
              builder: (_, _) => const SizedBox.shrink(),
            ),
          ],
        );
        addTearDown(router.dispose);
        ActiveSubAgentRuntime? capturedRuntime;

        await pumpAndInit(
          tester,
          buildSubject(
            workspaceId: 'ws-1',
            overrides: [
              conversationRepositoryProvider.overrideWithValue(repo),
              streamingTitleProvider.overrideWith((ref, id) => null),
              listWorkspaceModelSelectionsProvider.overrideWith(
                (ref, workspaceId) => Stream.value([]),
              ),
            ],
            content: InheritedGoRouter(
              child: Consumer(
                builder: (context, ref, _) {
                  capturedRuntime = ref.read(
                    activeSubAgentRuntimeProvider.notifier,
                  );

                  return const ChatListWidget(workspaceId: 'ws-1');
                },
              ),
              goRouter: router,
            ),
          ),
        );
        final runtime =
            capturedRuntime ??
            (throw StateError('Active sub-agent runtime was not captured'));

        const statusKey = ValueKey<String>(
          'chat_list_active_sub_agents_conv-1',
        );
        final status = find.byKey(statusKey);
        expect(status, findsNothing);

        final foreignRequest = runtime.start(
          parentId: 'foreign-conversation',
          childId: 'foreign-child',
        );
        final firstRequest = runtime.start(
          parentId: 'conv-1',
          childId: 'child-1',
        );
        await tester.pump();

        expect(status, findsOneWidget);
        expect(
          find.descendant(of: status, matching: find.text('1')),
          findsOneWidget,
        );
        final semantics = tester.ensureSemantics();
        expect(tester.getSemantics(status).label, contains('Release Plan'));
        expect(
          tester.getSemantics(status).label,
          contains('1 sub-agent running'),
        );

        final secondRequest = runtime.start(
          parentId: 'conv-1',
          childId: 'child-2',
        );
        await tester.pump();
        expect(
          find.descendant(of: status, matching: find.text('2')),
          findsOneWidget,
        );

        secondRequest.finish();
        await tester.pump();
        expect(
          find.descendant(of: status, matching: find.text('1')),
          findsOneWidget,
        );

        await tester.tap(status, kind: .mouse);
        await tester.pump();
        expect(
          router.routeInformationProvider.value.uri.path,
          '/workspaces/ws-1/chats/conv-1/sub-agents/child-1',
        );

        firstRequest.finish();
        foreignRequest.finish();
        await tester.pump();
        expect(status, findsNothing);
        semantics.dispose();
      },
    );

    testWidgets('filters chats by title and restores all chats when cleared', (
      tester,
    ) async {
      final conversations = [
        _createConversation(title: 'Release Plan'),
        _createConversation(id: 'conv-2', title: 'Design Brief'),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.byType(AuraInput), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'RELEASE');
      await tester.pump(const Duration(milliseconds: 301));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Release Plan'), findsOneWidget);
      expect(find.text('Design Brief'), findsNothing);

      await tester.enterText(find.byType(EditableText), '');
      await tester.pump(const Duration(milliseconds: 301));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Release Plan'), findsOneWidget);
      expect(find.text('Design Brief'), findsOneWidget);
    });

    testWidgets('keeps search focused while query reloads', (tester) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation(title: 'Release')]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      final searchField = find.byType(EditableText);
      await tester.tap(searchField);
      final focusNode = tester.widget<EditableText>(searchField).focusNode;
      expect(focusNode.hasFocus, isTrue);
      expect(repo.queries, hasLength(1));

      await tester.enterText(searchField, 'R');
      await tester.pump();

      expect(repo.queries, hasLength(1));
      expect(find.byType(AuraSpinner), findsOneWidget);
      expect(focusNode.hasFocus, isTrue);

      await tester.pump(const Duration(milliseconds: 301));
      await tester.pump();

      expect(repo.queries.last.search, 'R');
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('dragging conversation results dismisses search focus', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          for (var index = 0; index < 20; index++)
            _createConversation(id: 'conv-$index', title: 'Chat $index'),
        ]),
      );
      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      final search = find.byType(EditableText);
      await tester.tap(search);
      await tester.pump();
      final focusNode = tester.widget<EditableText>(search).focusNode;
      expect(focusNode.hasFocus, isTrue);

      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pump();

      expect(focusNode.hasFocus, isFalse);
    });

    testWidgets('shows a no-results state for an unmatched title', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Release Plan'),
        ]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.enterText(find.byType(EditableText), 'missing');
      await tester.pump(const Duration(milliseconds: 301));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Release Plan'), findsNothing);
      expect(find.byIcon(Icons.search_off), findsOneWidget);
      expect(find.text('No conversations match your search'), findsOneWidget);
    });

    testWidgets('shows pinned icon for pinned conversations', (tester) async {
      final conversations = [
        _createConversation(title: 'Pinned Chat', isPinned: true),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.byIcon(Icons.push_pin_outlined), findsOneWidget);
    });

    testWidgets('shows options menu button for each chat', (tester) async {
      final conversations = [_createConversation(title: 'Chat One')];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.byIcon(Icons.more_vert), findsOneWidget);
    });

    testWidgets('archives, searches, and restores a conversation', (
      tester,
    ) async {
      final database = AppDatabase(
        connection: DatabaseConnection(NativeDatabase.memory()),
      );
      addTearDown(database.close);
      final workspace = await database.workspaceDao.insertWorkspace(
        .insert(name: 'Archive UI test', type: WorkspaceType.local),
      );
      final conversation = await ConversationRepository(database)
          .createConversation(
            .new(title: 'Project research', workspaceId: workspace.id),
          );
      final scope = ValueNotifier(ConversationListScope.active);
      addTearDown(scope.dispose);

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: workspace.id,
          content: ValueListenableBuilder<ConversationListScope>(
            valueListenable: scope,
            builder: (_, currentScope, _) =>
                ChatListWidget(workspaceId: workspace.id, scope: currentScope),
          ),
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            conversationRepositoryProvider.overrideWithValue(.new(database)),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      final container = tester
          .widget<UncontrolledProviderScope>(
            find.byType(UncontrolledProviderScope),
          )
          .container;

      Future<void> waitForConversationVisibility({
        required bool isVisible,
      }) async {
        for (var attempt = 0; attempt < 30; attempt++) {
          await tester.pump(const Duration(milliseconds: 100));
          final isSearching = find
              .byKey(const ValueKey('conversation-searching'))
              .evaluate()
              .isNotEmpty;
          final titleIsVisible = find
              .text('Project research')
              .evaluate()
              .isNotEmpty;
          if (!isSearching && titleIsVisible == isVisible) return;
        }
        fail('Timed out waiting for conversation visibility: $isVisible');
      }

      await waitForConversationVisibility(isVisible: true);

      final conversationState = container.read(
        conversationsStreamProvider((
          workspaceId: workspace.id,
          search: '',
          labelIds: const {},
          scope: ConversationListScope.active,
          pagination: (limit: 21, offset: 0),
        )),
      );
      expect(
        find.text('Project research'),
        findsOneWidget,
        reason: 'Conversation stream state: $conversationState',
      );
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Export backup'), findsOneWidget);
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        await database.conversationArchiveStateDao.getArchivedConversationIds(
          workspace.id,
        ),
        {conversation.id},
      );
      expect(find.text('Project research'), findsNothing);
      scope.value = ConversationListScope.archived;
      await tester.pump();

      await waitForConversationVisibility(isVisible: true);
      expect(find.text('Project research'), findsOneWidget);
      expect(
        find.byKey(ValueKey('conversation-selection-${conversation.id}')),
        findsNothing,
      );
      expect(find.text('Delete selected'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'missing');
      await tester.pump(const Duration(milliseconds: 301));
      await waitForConversationVisibility(isVisible: false);
      expect(find.text('Project research'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'Project');
      await tester.pump(const Duration(milliseconds: 301));
      await waitForConversationVisibility(isVisible: true);
      expect(find.text('Project research'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.more_vert));
      for (var attempt = 0; attempt < 5; attempt++) {
        if (find.text('Restore').evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Restore'), findsOneWidget);
      expect(find.text('Archive'), findsNothing);
      await tester.tap(find.text('Restore'));
      await tester.pump();

      expect(
        await database.conversationArchiveStateDao.getArchivedConversationIds(
          workspace.id,
        ),
        isEmpty,
      );
      await waitForConversationVisibility(isVisible: false);
      expect(find.text('Project research'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
    });

    testWidgets('archives cloud conversations only in the device database', (
      tester,
    ) async {
      final database = AppDatabase(
        connection: DatabaseConnection(NativeDatabase.memory()),
      );
      addTearDown(database.close);
      final workspace = await database.workspaceDao.insertWorkspace(
        .insert(name: 'Cloud archive UI test', type: WorkspaceType.remote),
      );
      final conversation = _createConversation(title: 'Shared research')
          .copyWith(workspaceId: workspace.id);
      final cloudWorkspace = CloudWorkspaceRef(
        localWorkspaceId: workspace.id,
        serverUrl: 'https://example.com',
        accountId: 'account',
        cloudWorkspaceId: 7,
      );
      final session = WorkspaceSession(cloudWorkspace);

      await pumpAndInit(
        tester,
        TestableApp(
          child: ChatListWidget(workspaceId: workspace.id),
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            conversationsStreamProvider.overrideWith(
              (ref, _) => Stream.value([conversation]),
            ),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
          workspaceId: workspace.id,
          workspaceSession: session,
        ),
      );
      final _ = await tester.pumpAndSettle();

      final container = tester
          .widget<UncontrolledProviderScope>(
            find.byType(UncontrolledProviderScope),
          )
          .container;
      final conversationState = container.read(
        conversationsStreamProvider((
          workspaceId: workspace.id,
          search: '',
          labelIds: const {},
          scope: ConversationListScope.active,
          pagination: (limit: 21, offset: 0),
        )),
      );
      expect(
        find.byIcon(Icons.more_vert),
        findsOneWidget,
        reason: 'Cloud conversation stream state: $conversationState',
      );
      await tester.tap(find.byIcon(Icons.more_vert));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Export backup'), findsNothing);
      await tester.tap(find.text('Archive'));
      final _ = await tester.pumpAndSettle();

      expect(
        await database.conversationArchiveStateDao.getArchivedConversationIds(
          workspace.id,
        ),
        {conversation.id},
      );
    });

    testWidgets('opens an archived conversation when its card is tapped', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Archived project'),
        ]),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
          GoRoute(
            path: '/workspaces/:workspaceId/chats/:chatId',
            builder: (_, _) => const SizedBox.shrink(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          content: InheritedGoRouter(
            child: const ChatListWidget(workspaceId: 'ws-1', scope: .archived),
            goRouter: router,
          ),
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(find.text('Archived project'));
      final _ = await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        '/workspaces/ws-1/chats/conv-1',
      );
    });

    testWidgets('pins a conversation from its options menu', (tester) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation()]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      await tester.tap(find.byIcon(Icons.more_vert));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Pin conversation'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Pin conversation'));
      final _ = await tester.pumpAndSettle();

      expect(
        repo.patches,
        equals([
          (id: 'conv-1', patch: const ConversationPatch(isPinned: true)),
        ]),
      );
    });

    testWidgets('unpins a conversation from its options menu', (tester) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation(isPinned: true)]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      await tester.tap(find.byIcon(Icons.more_vert));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Unpin conversation'), findsOneWidget);

      await tester.tap(find.text('Unpin conversation'));
      final _ = await tester.pumpAndSettle();

      expect(
        repo.patches,
        equals([
          (id: 'conv-1', patch: const ConversationPatch(isPinned: false)),
        ]),
      );
    });

    testWidgets('renames a chat from its menu', (tester) async {
      final initial = _createConversation(title: 'Original');
      final renamed = _createConversation(title: 'Renamed');
      final controller = StreamController<List<ConversationEntity>>.broadcast();
      final patched = <ConversationPatch>[];
      addTearDown(controller.close);
      final repo = _StubConversationRepository(
        conversationsStream: controller.stream,
        onPatch: (id, patch) async {
          patched.add(patch);
          controller.add([renamed]);

          return renamed;
        },
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            conversationByIdStreamProvider.overrideWith(
              (ref, conversationId) => Stream.value(initial),
            ),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      controller.add([initial]);
      await tester.pump();

      await tester.tap(find.byIcon(Icons.more_vert));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOneWidget);

      await tester.tap(find.text('Rename'));
      final _ = await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        'Original',
      );

      await tester.enterText(find.byType(TextField).last, 'Renamed');
      await tester.tap(find.text('Save'));
      final _ = await tester.pumpAndSettle();

      expect(patched, hasLength(1));
      expect(patched.single.title, 'Renamed');
      expect(find.text('Renamed'), findsOneWidget);
    });

    testWidgets('shows error state when stream has error', (tester) async {
      final controller = StreamController<List<ConversationEntity>>();
      addTearDown(controller.close);

      final repo = _StubConversationRepository(
        conversationsStream: controller.stream,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      controller.addError(Exception('load failed'));
      final _ = await tester.pumpAndSettle();

      expect(
        find.text(LocaleKeys.workspace_management_unexpected_error.tr()),
        findsOneWidget,
      );
    });

    testWidgets('shows model badge when model is set', (tester) async {
      final conversations = [
        _createConversation(title: 'Chat One', modelId: 'gpt-4'),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.text('Chat One'), findsOneWidget);
    });

    testWidgets('uses streaming title when available', (tester) async {
      final conversations = [_createConversation(title: 'Original Title')];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => 'Streamed Title'),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.text('Streamed Title'), findsOneWidget);
    });

    testWidgets('renders multiple chats in list', (tester) async {
      final conversations = [
        _createConversation(title: 'Chat One'),
        _createConversation(id: 'conv-2', title: 'Chat Two'),
        _createConversation(id: 'conv-3', title: 'Chat Three'),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.text('Chat One'), findsOneWidget);
      expect(find.text('Chat Two'), findsOneWidget);
      expect(find.text('Chat Three'), findsOneWidget);
    });

    testWidgets('shows no chats text in empty state', (tester) async {
      final repo = _StubConversationRepository(conversationsStream: .value([]));

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(
        find.text(LocaleKeys.home_screen_conversation_states_no_chats_yet.tr()),
        findsOneWidget,
      );
      expect(find.byType(AuraInput), findsNothing);
    });

    testWidgets('selects multiple conversations and shows selection count', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Chat One'),
          _createConversation(id: 'conv-2', title: 'Chat Two'),
        ]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-2')),
      );
      await tester.pump();

      expect(find.text('2 selected'), findsOneWidget);
    });

    testWidgets('clears selection when switching workspaces', (tester) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation(title: 'Chat One')]),
      );
      var workspaceId = 'ws-1';

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: workspaceId,
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
          content: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                TextButton(
                  onPressed: () => setState(() => workspaceId = 'ws-2'),
                  child: const Text('Switch workspace'),
                ),
                Expanded(child: ChatListWidget(workspaceId: workspaceId)),
              ],
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.text('Switch workspace'));
      await tester.pump();

      expect(find.text('1 selected'), findsNothing);
    });

    testWidgets('keeps selected conversations when search filters the list', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Alpha'),
          _createConversation(id: 'conv-2', title: 'Beta'),
        ]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.enterText(find.byType(EditableText), 'Beta');
      await tester.pump(const Duration(milliseconds: 301));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Alpha'), findsNothing);
      expect(find.text('Beta'), findsNWidgets(2));
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.text('Pin selected'));
      final _ = await tester.pumpAndSettle();

      expect(
        repo.patches,
        equals([
          (id: 'conv-1', patch: const ConversationPatch(isPinned: true)),
        ]),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Beta',
      );
    });

    testWidgets('bulk unpin preserves search and selection', (tester) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Alpha', isPinned: true),
          _createConversation(id: 'conv-2', title: 'Beta', isPinned: true),
        ]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-2')),
      );
      await tester.enterText(find.byType(EditableText), 'Beta');
      await tester.pump(const Duration(milliseconds: 301));
      final _ = await tester.pumpAndSettle();

      expect(find.text('Alpha'), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.text('Unpin selected'));
      final _ = await tester.pumpAndSettle();

      expect(
        repo.patches,
        equals([
          (id: 'conv-2', patch: const ConversationPatch(isPinned: false)),
        ]),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Beta',
      );
      expect(find.text('1 selected'), findsOneWidget);
    });

    Future<void> testArchiveExport(WidgetTester tester, bool streaming) async {
      final database = AppDatabase(
        connection: DatabaseConnection(NativeDatabase.memory()),
      );
      addTearDown(database.close);
      final workspace = await database.workspaceDao.insertWorkspace(
        .insert(name: 'Archive UI test', type: .local),
      );
      final archiveConversations = ConversationRepository(database);
      final conversations = [
        await archiveConversations.createConversation(
          .new(title: 'Chat One', workspaceId: workspace.id),
        ),
        await archiveConversations.createConversation(
          .new(title: 'Chat Two', workspaceId: workspace.id),
        ),
      ];
      final workspaceTools = WorkspaceToolsRepository(database);
      final archiveUsecase = _RecordingConversationArchiveUsecase(
        .new(
          conversationRepository: archiveConversations,
          messageRepository: .new(database),
          attachmentService: .new(),
          conversationToolsRepository: .new(database, workspaceTools),
          workspaceToolsRepository: workspaceTools,
          toolsGroupsRepository: .new(database),
        ),
        preview: .new(
          sourceConversations: [
            ConversationArchivePreviewConversation(
              conversationId:
                  (conversations.firstOrNull ??
                          fail('Expected the first conversation'))
                      .id,
              title: 'Chat One',
              sourceAttachments: const [
                ConversationArchivePreviewAttachment(
                  attachmentId: 'attachment-1',
                  fileName: 'research-notes.txt',
                  mimeType: 'text/plain',
                  sizeBytes: 4,
                ),
              ],
            ),
            ConversationArchivePreviewConversation(
              conversationId: conversations.last.id,
              title: 'Chat Two',
              sourceAttachments: const [],
            ),
          ],
        ),
      );
      final fileService = _RecordingArchiveFileService(streaming: streaming);
      final listRepository = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: workspace.id,
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            conversationRepositoryProvider.overrideWithValue(listRepository),
            conversationArchiveUsecaseProvider.overrideWithValue(
              archiveUsecase,
            ),
            conversationArchiveFileServiceProvider.overrideWithValue(
              fileService,
            ),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      for (final conversation in conversations) {
        await tester.tap(
          find.byKey(ValueKey('conversation-selection-${conversation.id}')),
        );
      }
      await tester.pump();
      expect(find.text('Export selected'), findsOneWidget);

      await tester.tap(find.text('Export selected'));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Review your conversation backup'), findsOneWidget);
      expect(
        find.text(
          'In the next save dialog, choose where to save '
          'conversations.auravibes.json.',
        ),
        findsOneWidget,
      );
      final reviewDialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: reviewDialog, matching: find.text('Chat One')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: reviewDialog, matching: find.text('Chat Two')),
        findsOneWidget,
      );
      expect(find.text('research-notes.txt'), findsOneWidget);
      expect(find.text('Type: text/plain'), findsOneWidget);
      expect(find.text('Size: 4 bytes'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('archive-export-include-attachments')),
            )
            .value,
        isTrue,
      );
      expect(
        find.textContaining('Saved connection credentials'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      final _ = await tester.pumpAndSettle();
      expect(archiveUsecase.bulkExportCalls, 0);
      expect(fileService.savedJson, isNull);
      expect(fileService.saveCalls, 0);

      await tester.tap(find.text('Export selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('archive-export-include-attachments')),
      );
      await tester.pump();
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('archive-export-include-attachments')),
            )
            .value,
        isFalse,
      );
      fileService.saveResult = false;
      await tester.tap(find.text('Continue to save'));
      final _ = await tester.pumpAndSettle();
      expect(archiveUsecase.bulkExportCalls, 1);
      expect(archiveUsecase.includeAttachments, [false]);
      expect(
        archiveUsecase.expectedPreviews.single,
        same(archiveUsecase.preview),
      );
      expect(
        archiveUsecase.conversationIds.single,
        conversations.map((conversation) => conversation.id).toList(),
      );
      expect(fileService.saveCalls, 1);
      expect(fileService.offeredJson, isNotNull);
      expect(fileService.savedJson, isNull);

      fileService.saveResult = true;
      await tester.tap(find.text('Export selected'));
      final _ = await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('archive-export-include-attachments')),
            )
            .value,
        isTrue,
      );
      await tester.tap(find.text('Continue to save'));
      final _ = await tester.pumpAndSettle();
      final decoded = ConversationArchiveCodec.decodeMany(
        fileService.savedJson ?? fail('Archive was not saved'),
      );

      expect(archiveUsecase.bulkExportCalls, 2);
      expect(archiveUsecase.includeAttachments, [false, true]);
      expect(archiveUsecase.expectedPreviews, hasLength(2));
      expect(
        archiveUsecase.expectedPreviews.first,
        same(archiveUsecase.preview),
      );
      expect(
        archiveUsecase.expectedPreviews.last,
        same(archiveUsecase.preview),
      );
      expect(fileService.saveCalls, 2);
      expect(fileService.streamCalls, streaming ? 2 : 0);
      expect(fileService.savedFileName, 'conversations.auravibes.json');
      expect(decoded.map((archive) => archive.title), ['Chat One', 'Chat Two']);
    }

    for (final streaming in [false, true]) {
      testWidgets(
        'exports selected local conversations as one archive (streaming: $streaming)',
        (tester) => testArchiveExport(tester, streaming),
      );
    }

    testWidgets('bulk pin reports failures and keeps failed chats selected', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Failed Chat'),
          _createConversation(id: 'conv-2', title: 'Pinned Chat'),
        ]),
        onPatch: (id, patch) async {
          if (id == 'conv-1') throw StateError('pin denied');

          return _createConversation(
            id: id,
            title: 'Pinned Chat',
            isPinned: patch.isPinned ?? false,
          );
        },
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-2')),
      );
      await tester.pump();
      await tester.tap(find.text('Pin selected'));
      final _ = await tester.pumpAndSettle();

      expect(
        repo.patches,
        equals([
          (id: 'conv-1', patch: const ConversationPatch(isPinned: true)),
          (id: 'conv-2', patch: const ConversationPatch(isPinned: true)),
        ]),
      );
      expect(
        find.text('Could not update pin for: Failed Chat'),
        findsOneWidget,
      );
      expect(find.text('2 selected'), findsOneWidget);
      expect(
        tester
            .widget<AuraCheckbox>(
              find.byKey(const ValueKey('conversation-selection-conv-1')),
            )
            .value,
        isTrue,
      );
    });

    testWidgets('prevents selection changes while bulk pin is in flight', (
      tester,
    ) async {
      final finishPin = Completer<ConversationEntity>();
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Chat One'),
          _createConversation(id: 'conv-2', title: 'Chat Two'),
        ]),
        onPatch: (id, patch) => finishPin.future,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      final staleClear = tester
          .widget<AuraIconButton>(
            find.ancestor(
              of: find.byTooltip(
                LocaleKeys.chats_screens_chats_list_clear_selection.tr(),
              ),
              matching: find.byType(AuraIconButton),
            ),
          )
          .onPressed;
      await tester.tap(find.text('Pin selected'));
      await tester.pump();

      expect(repo.patches, hasLength(1));
      expect(
        tester
            .widget<AuraCheckbox>(
              find.byKey(const ValueKey('conversation-selection-conv-1')),
            )
            .onChanged,
        isNull,
      );
      staleClear?.call();
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Chat Two'));
      await tester.pump();

      expect(find.text('1 selected'), findsOneWidget);
      expect(repo.patches, hasLength(1));

      finishPin.complete(
        _createConversation(title: 'Chat One', isPinned: true),
      );
      final _ = await tester.pumpAndSettle();

      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('prevents selection changes while bulk delete is in flight', (
      tester,
    ) async {
      final finishDelete = Completer<bool>();
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Chat One'),
          _createConversation(id: 'conv-2', title: 'Chat Two'),
        ]),
        onDelete: (id) => finishDelete.future,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            deleteConversationUsecaseProvider.overrideWithValue(
              DeleteConversationUsecase(
                repo,
                (_) => Future<void>.value(),
                prepareBackgroundWorkDeletion: (_) => Future<void>.value(),
                restoreBackgroundWorkAfterFailedDeletion: (id) =>
                    expect(id, isNotEmpty),
                clearConversationDraft: (_, _) => Future<void>.value(),
              ),
            ),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Delete selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pump();

      expect(repo.deleteCalls, ['conv-1']);
      expect(
        tester
            .widget<AuraCheckbox>(
              find.byKey(const ValueKey('conversation-selection-conv-1')),
            )
            .onChanged,
        isNull,
      );
      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Chat Two'));
      await tester.pump();

      expect(find.text('1 selected'), findsOneWidget);
      expect(repo.deleteCalls, ['conv-1']);

      finishDelete.complete(true);
      final _ = await tester.pumpAndSettle();

      expect(find.text('1 selected'), findsNothing);
      expect(repo.deleteCalls, ['conv-1']);
    });

    testWidgets('cancelled bulk delete leaves conversations unchanged', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation()]),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            deleteConversationUsecaseProvider.overrideWithValue(
              DeleteConversationUsecase(
                repo,
                (_) => Future<void>.value(),
                prepareBackgroundWorkDeletion: (_) => Future<void>.value(),
                restoreBackgroundWorkAfterFailedDeletion: (id) =>
                    expect(id, isNotEmpty),
                clearConversationDraft: (_, _) => Future<void>.value(),
              ),
            ),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Delete selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      final _ = await tester.pumpAndSettle();

      expect(repo.deleteCalls, isEmpty);
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('cloud delete failure never falls back to local delete', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation()]),
      );
      final stateGateway = _WorkspaceGateway();
      final client = _Client();
      final endpoint = _ConversationEndpoint();
      when(() => stateGateway.workspace).thenReturn(_cloudWorkspace);
      when(() => stateGateway.client).thenReturn(client);
      when(() => client.conversation).thenReturn(endpoint);
      when(() => endpoint.delete(any()))
          .thenThrow(StateError('cloud permission denied'));
      final gateway = CloudChatGateway(stateGateway);

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            deleteConversationUsecaseProvider.overrideWithValue(
              DeleteConversationUsecase(
                repo,
                (_) => Future<void>.value(),
                prepareBackgroundWorkDeletion: (_) => Future<void>.value(),
                restoreBackgroundWorkAfterFailedDeletion: (id) =>
                    expect(id, isNotEmpty),
                clearConversationDraft: (_, _) => Future<void>.value(),
              ),
            ),
            cloudConversationUsecaseProvider.overrideWithValue(.new(gateway)),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Delete selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      final _ = await tester.pumpAndSettle();

      verify(() => endpoint.delete(any())).called(1);
      expect(repo.deleteCalls, isEmpty);
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('successful cloud bulk delete clears the draft', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([_createConversation()]),
      );
      final stateGateway = _WorkspaceGateway();
      final client = _Client();
      final endpoint = _ConversationEndpoint();
      when(() => stateGateway.workspace).thenReturn(_cloudWorkspace);
      when(() => stateGateway.client).thenReturn(client);
      when(() => client.conversation).thenReturn(endpoint);
      when(() => endpoint.delete(any()))
          .thenAnswer((_) => Future<void>.value());
      final gateway = CloudChatGateway(stateGateway);
      final attachmentUsecase = _RecordingLocalChatAttachmentUsecase();

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            localChatAttachmentUsecaseProvider.overrideWithValue(
              attachmentUsecase,
            ),
            deleteConversationUsecaseProvider.overrideWithValue(
              DeleteConversationUsecase(
                repo,
                (_) => Future<void>.value(),
                prepareBackgroundWorkDeletion: (_) => Future<void>.value(),
                restoreBackgroundWorkAfterFailedDeletion: (id) =>
                    expect(id, isNotEmpty),
                clearConversationDraft: (_, _) => Future<void>.value(),
              ),
            ),
            cloudConversationUsecaseProvider.overrideWithValue(.new(gateway)),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatListWidget)),
      );
      const attachment = MessageAttachmentToCreate(
        localPath: '/tmp/cloud-draft.txt',
        fileName: 'cloud-draft.txt',
        displayName: 'cloud-draft.txt',
        mimeType: 'text/plain',
        modality: .file,
        sizeBytes: 25,
      );
      final draftProvider = conversationDraftProvider('ws-1', 'conv-1');
      container
          .read(draftProvider.notifier)
          .save(
            const ChatDraft(
              text: 'remove after cloud deletion',
              attachments: [attachment],
            ),
          );

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.pump();
      await tester.tap(find.text('Delete selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      final _ = await tester.pumpAndSettle();

      verify(() => endpoint.delete(any())).called(1);
      expect(repo.deleteCalls, isEmpty);
      expect(container.read(draftProvider), isNull);
      expect(attachmentUsecase.deletedPaths, [attachment.localPath]);
    });

    testWidgets('bulk delete reports and retains failed conversations', (
      tester,
    ) async {
      final repo = _StubConversationRepository(
        conversationsStream: .value([
          _createConversation(title: 'Failed Chat'),
          _createConversation(id: 'conv-2', title: 'Deleted Chat'),
        ]),
        onDelete: (id) async => id != 'conv-1',
      );
      final attachmentUsecase = _RecordingLocalChatAttachmentUsecase();

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            localChatAttachmentUsecaseProvider.overrideWithValue(
              attachmentUsecase,
            ),
            deleteConversationUsecaseProvider.overrideWith((ref) {
              final cleanup = ref.read(conversationDraftCleanupUsecaseProvider);

              return DeleteConversationUsecase(
                repo,
                (_) => Future<void>.value(),
                prepareBackgroundWorkDeletion: (_) => Future<void>.value(),
                restoreBackgroundWorkAfterFailedDeletion: (id) =>
                    expect(id, isNotEmpty),
                clearConversationDraft: cleanup.clearConversation,
              );
            }),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatListWidget)),
      );
      const failedDraft = ChatDraft(text: 'keep this draft');
      const deletedAttachment = MessageAttachmentToCreate(
        localPath: '/tmp/deleted-draft.txt',
        fileName: 'deleted-draft.txt',
        displayName: 'deleted-draft.txt',
        mimeType: 'text/plain',
        modality: .file,
        sizeBytes: 25,
      );
      const deletedDraft = ChatDraft(
        text: 'remove this draft',
        attachments: [deletedAttachment],
      );
      final failedDraftProvider = conversationDraftProvider('ws-1', 'conv-1');
      final deletedDraftProvider = conversationDraftProvider('ws-1', 'conv-2');
      container.read(failedDraftProvider.notifier).save(failedDraft);
      container.read(deletedDraftProvider.notifier).save(deletedDraft);

      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-1')),
      );
      await tester.tap(
        find.byKey(const ValueKey('conversation-selection-conv-2')),
      );
      await tester.pump();
      await tester.tap(find.text('Delete selected'));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      final _ = await tester.pumpAndSettle();

      expect(repo.deleteCalls, ['conv-1', 'conv-2']);
      expect(container.read(failedDraftProvider), same(failedDraft));
      expect(container.read(deletedDraftProvider), isNull);
      expect(attachmentUsecase.deletedPaths, [deletedAttachment.localPath]);
      expect(find.text('Could not delete: Failed Chat'), findsOneWidget);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('Failed Chat'), findsOneWidget);
      expect(
        tester
            .widget<AuraCheckbox>(
              find.byKey(const ValueKey('conversation-selection-conv-1')),
            )
            .value,
        isTrue,
      );
    });
    testWidgets('loads the next page from the repository', (tester) async {
      final conversations = [
        for (var index = 1; index <= 21; index++)
          _createConversation(id: 'conv-$index', title: 'Chat $index'),
      ];
      final repo = _StubConversationRepository(
        conversationsStream: .value(conversations),
      );

      await pumpAndInit(
        tester,
        buildSubject(
          workspaceId: 'ws-1',
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            streamingTitleProvider.overrideWith((ref, id) => null),
            listWorkspaceModelSelectionsProvider.overrideWith(
              (ref, workspaceId) => Stream.value([]),
            ),
          ],
        ),
      );

      expect(find.text('Show more'), findsOneWidget);
      expect(repo.queries.single.offset, 0);

      await tester.tap(find.text('Show more'));
      final _ = await tester.pumpAndSettle();

      expect(repo.queries.last.offset, 20);
      expect(find.text('Show more'), findsNothing);
    });
  });
}

class _PassthroughConversationLabelsRepository(super._database)
    extends ConversationLabelsRepository {
  @override
  Stream<List<ConversationEntity>> withLabels({
    required String workspaceId,
    required Stream<List<ConversationEntity>> conversations,
  }) => conversations;
}

class _RecordingArchiveFileService extends ConversationArchiveFileService {
  new({this.streaming = false});

  final bool streaming;
  int streamCalls = 0;

  @override
  bool get supportsStreaming => streaming;

  @override
  Future<bool> saveArchiveStream(
    Iterable<Uint8List> chunks, {
    String fileName = 'conversation.auravibes.json',
  }) {
    streamCalls++;
    return saveArchiveJson(
      utf8.decode(chunks.expand((chunk) => chunk).toList()),
      fileName: fileName,
    );
  }

  String? savedJson;
  String? offeredJson;
  String? savedFileName;
  bool saveResult = true;
  int saveCalls = 0;

  @override
  Future<bool> saveArchiveJson(
    String json, {
    String fileName = 'conversation.auravibes.json',
  }) async {
    saveCalls++;
    offeredJson = json;
    savedFileName = fileName;
    if (!saveResult) return false;
    savedJson = json;

    return saveResult;
  }
}

class _RecordingConversationArchiveUsecase extends ConversationArchiveUsecase {
  new(ConversationArchiveUsecase delegate, {required this.preview})
    : super(
        conversationRepository: delegate.conversationRepository,
        messageRepository: delegate.messageRepository,
        attachmentService: delegate.attachmentService,
        conversationToolsRepository: delegate.conversationToolsRepository,
        workspaceToolsRepository: delegate.workspaceToolsRepository,
        toolsGroupsRepository: delegate.toolsGroupsRepository,
      );
  int bulkExportCalls = 0;
  final includeAttachments = <bool>[];
  final expectedPreviews = <ConversationArchiveExportPreview>[];
  final conversationIds = <List<String>>[];
  final ConversationArchiveExportPreview preview;

  @override
  Future<ConversationArchiveExportPreview> previewConversations({
    required String workspaceId,
    required List<String> conversationIds,
  }) async => preview;

  @override
  Future<String> exportConversations({
    required String workspaceId,
    required List<String> conversationIds,
    required ConversationArchiveExportPreview expectedPreview,
    bool includeAttachments = true,
  }) async {
    bulkExportCalls++;
    this.includeAttachments.add(includeAttachments);
    expectedPreviews.add(expectedPreview);
    this.conversationIds.add(List.of(conversationIds));

    return ConversationArchiveCodec.encodeMany([
      for (final conversation in preview.conversations)
        ConversationArchive(
          title: conversation.title,
          createdAt: .utc(2025),
          updatedAt: .utc(2025),
          messages: const [],
        ),
    ]);
  }

  @override
  Future<Iterable<Uint8List>> exportConversationsChunks({
    required String workspaceId,
    required List<String> conversationIds,
    required ConversationArchiveExportPreview expectedPreview,
    bool includeAttachments = true,
  }) async => [
    Uint8List.fromList(
      utf8.encode(
        await exportConversations(
          workspaceId: workspaceId,
          conversationIds: conversationIds,
          expectedPreview: expectedPreview,
          includeAttachments: includeAttachments,
        ),
      ),
    ),
  ];
}

class _WorkspaceGateway extends Mock implements CloudWorkspaceStateGateway;

class _Client extends Mock implements Client;

class _ConversationEndpoint extends Mock implements EndpointConversation;

class _DeleteConversationRequestFake extends Fake
    implements DeleteConversationRequest;

const _cloudWorkspace = CloudWorkspaceRef(
  localWorkspaceId: 'ws-1',
  serverUrl: 'https://example.com/',
  accountId: 'account',
  cloudWorkspaceId: 1,
);

class _RecordingLocalChatAttachmentUsecase
    implements LocalChatAttachmentUsecase {
  final deletedPaths = <String>[];

  @override
  Future<void> deleteAttachment(String localPath) async {
    deletedPaths.add(localPath);
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _StubConversationRepository({
  required final Stream<List<ConversationEntity>> conversationsStream,
  final Future<ConversationEntity> Function(String, ConversationPatch)? onPatch,
  final Future<bool> Function(String)? onDelete,
}) implements ConversationRepository {
  final queries = <({String? search, int? limit, int offset})>[];
  final patches = <({String id, ConversationPatch patch})>[];

  final deleteCalls = <String>[];
  List<ConversationEntity>? _cachedConversations;

  @override
  Stream<List<ConversationEntity>> watchConversationsByWorkspace(
    String workspaceId, {
    ConversationListQueryOptions options = const (
      search: '',
      archivedOnly: false,
      limit: null,
      offset: 0,
    ),
  }) {
    queries.add((
      search: options.search,
      limit: options.limit,
      offset: options.offset,
    ));
    final cachedConversations = _cachedConversations;
    if (cachedConversations != null) {
      return Stream.value(
        _page(
          cachedConversations,
          search: options.search,
          limit: options.limit,
          offset: options.offset,
        ),
      );
    }

    return conversationsStream.map((conversations) {
      _cachedConversations = conversations;

      return _page(
        conversations,
        search: options.search,
        limit: options.limit,
        offset: options.offset,
      );
    });
  }

  @override
  Stream<List<ConversationEntity>> watchChildConversations(
    String parentConversationId,
  ) {
    return const Stream.empty();
  }

  @override
  Future<List<ConversationEntity>> getChildConversations(
    String parentConversationId,
  ) async {
    return const [];
  }

  @override
  Future<ConversationEntity> createConversation(
    ConversationToCreate conversation,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<bool> deleteConversation(String id) async {
    deleteCalls.add(id);
    final delete = onDelete;
    final deleted = delete == null || await delete(id);
    if (deleted) {
      _cachedConversations = _cachedConversations
          ?.where((conversation) => conversation.id != id)
          .toList();
    }

    return deleted;
  }

  @override
  Future<ConversationEntity> forkConversation(
    String sourceConversationId, {
    String? throughMessageId,
  }) => throw UnimplementedError();

  @override
  Future<ConversationEntity?> getConversationById(String id) {
    throw UnimplementedError();
  }

  @override
  Future<ConversationEntity> patchConversation(
    String id,
    ConversationPatch conversation,
  ) async {
    patches.add((id: id, patch: conversation));

    if (onPatch case final callback?) {
      return await callback(id, conversation);
    }

    return ConversationEntity(
      id: id,
      title: 'Updated chat',
      workspaceId: 'ws-1',
      isPinned: conversation.isPinned ?? false,
      createdAt: .new(2025),
      updatedAt: .new(2025),
    );
  }

  @override
  Stream<ConversationEntity?> watchConversationById(String id) {
    return const Stream.empty();
  }

  List<ConversationEntity> _page(
    List<ConversationEntity> conversations, {
    required String? search,
    required int? limit,
    required int offset,
  }) {
    final normalizedSearch = search?.trim().toLowerCase() ?? '';
    final matching = normalizedSearch.isEmpty
        ? conversations
        : conversations
              .where(
                (conversation) =>
                    conversation.title.toLowerCase().contains(normalizedSearch),
              )
              .toList();

    return matching.skip(offset).take(limit ?? matching.length).toList();
  }
}
