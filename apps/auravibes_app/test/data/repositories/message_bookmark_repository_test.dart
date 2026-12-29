import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/database/drift/enums/messages_table_type.dart';
import 'package:auravibes_app/data/repositories/conversation_repository.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../database/drift/database_test_utils.dart';

void main() {
  group('MessageRepository bookmarks', () {
    final database = AppDatabase(
      connection: DatabaseConnection(NativeDatabase.memory()),
    );
    final messages = MessageRepository(database);
    final conversations = ConversationRepository(database);

    setUp(() async {
      await clearAppDatabase(database);

      final workspace = await database.workspaceDao.insertWorkspace(
        .insert(id: const Value('ws-1'), name: 'Workspace', type: .local),
      );
      final otherWorkspace = await database.workspaceDao.insertWorkspace(
        .insert(id: const Value('ws-2'), name: 'Other workspace', type: .local),
      );
      for (final id in ['source', 'other']) {
        final _ = await database.conversationDao.insertConversation(
          .insert(
            id: Value(id),
            workspaceId: workspace.id,
            title: 'Conversation $id',
          ),
        );
      }
      final _ = await database.conversationDao.insertConversation(
        .insert(
          id: const Value('other-workspace'),
          workspaceId: otherWorkspace.id,
          title: 'Conversation other-workspace',
        ),
      );
    });

    tearDownAll(database.close);

    test('rejects messages outside the visible conversation', () async {
      final first = await _createMessage(messages, 'source');
      final fork = await conversations.forkConversation('source');
      final other = await _createMessage(messages, 'other');
      final foreign = await _createMessage(messages, 'other-workspace');
      final later = await database.messageDao.insertMessage(
        .insert(
          conversationId: 'source',
          createdAt: .new(first.createdAt.add(const Duration(days: 1))),
          content: 'After the fork',
          messageType: .text,
          isUser: true,
          status: .sent,
        ),
      );
      for (final (:chat, :id) in [
        (chat: 'source', id: other.id),
        (chat: 'source', id: foreign.id),
        (chat: 'other-workspace', id: foreign.id),
        (chat: 'source', id: 'missing'),
        (chat: fork.id, id: later.id),
      ]) {
        expect(
          await messages.bookmarkMessage(
            workspaceId: 'ws-1',
            conversationId: chat,
            messageId: id,
          ),
          isFalse,
        );
      }
      expect(await messages.watchBookmarkedMessages().first, isEmpty);
    });

    test('only sent text and images can be bookmarked directly', () async {
      for (final type in MessagesTableType.values) {
        for (final status in MessageTableStatus.values) {
          final message = await database.messageDao.insertMessage(
            .insert(
              conversationId: 'source',
              content: 'Example',
              messageType: type,
              isUser: false,
              status: status,
            ),
          );
          expect(
            await messages.bookmarkMessage(
              workspaceId: 'ws-1',
              conversationId: 'source',
              messageId: message.id,
            ),
            status == MessageTableStatus.sent &&
                (type == MessagesTableType.text ||
                    type == MessagesTableType.image),
          );
        }
      }
    });

    test('lists bookmarked messages with source context', () async {
      final message = await _createMessage(messages, 'source');

      expect(
        await messages.bookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: 'source',
          messageId: message.id,
        ),
        isTrue,
      );

      final bookmarks = await messages.watchBookmarkedMessages('ws-1').first;
      expect(bookmarks, hasLength(1));
      expect(bookmarks.single.workspace.workspaceId, 'ws-1');
      expect(bookmarks.single.details.messageId, message.id);
      expect(bookmarks.single.details.conversationId, 'source');
      expect(bookmarks.single.details.conversationTitle, 'Conversation source');
      expect(bookmarks.single.details.workspaceName, 'Workspace');
      expect(bookmarks.single.details.excerpt, message.content);
      expect(bookmarks.single.details.isUser, isTrue);
    });

    test('lists assistant role for assistant bookmarks', () async {
      final message = await _createMessage(messages, 'source', isUser: false);
      expect(
        await messages.bookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: 'source',
          messageId: message.id,
        ),
        isTrue,
      );

      final bookmarks = await messages.watchBookmarkedMessages('ws-1').first;

      expect(bookmarks.single.details.isUser, isFalse);
    });

    final rocket = String.fromCharCode(0x1f680);
    for (final (:rune, :size) in [
      (rune: 'x', size: 161),
      (rune: rocket, size: 160),
      (rune: rocket, size: 161),
    ]) {
      test('preserves $size bookmark runes of width ${rune.length}', () async {
        final content = '  ${rune * size}  ';
        final message = await messages.createMessage(
          .new(
            conversationId: 'source',
            content: content,
            messageType: .text,
            isUser: true,
            status: .sent,
          ),
        );

        expect(
          await messages.bookmarkMessage(
            workspaceId: 'ws-1',
            conversationId: 'source',
            messageId: message.id,
          ),
          isTrue,
        );

        final bookmarks = await messages.watchBookmarkedMessages('ws-1').first;
        expect(
          bookmarks.single.details.excerpt,
          size == 160 ? rune * 160 : '${rune * 160}...',
        );
      });
    }
    test(
      'lists bookmarks across local workspaces with workspace context',
      () async {
        final first = await _createMessage(messages, 'source');
        final second = await _createMessage(messages, 'other-workspace');

        expect(
          await messages.bookmarkMessage(
            workspaceId: 'ws-1',
            conversationId: 'source',
            messageId: first.id,
          ),
          isTrue,
        );
        expect(
          await messages.bookmarkMessage(
            workspaceId: 'ws-2',
            conversationId: 'other-workspace',
            messageId: second.id,
          ),
          isTrue,
        );

        final bookmarks = await messages.watchBookmarkedMessages().first;
        expect(bookmarks, hasLength(2));
        expect(
          bookmarks.map((bookmark) => bookmark.workspace.workspaceId),
          containsAll(['ws-1', 'ws-2']),
        );
        expect(
          bookmarks.map((bookmark) => bookmark.details.workspaceName),
          containsAll(['Workspace', 'Other workspace']),
        );
      },
    );

    test('bookmark from fork stays attached to source conversation', () async {
      final message = await _createMessage(messages, 'source');
      final fork = await conversations.forkConversation('source');

      expect(
        await messages.bookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: fork.id,
          messageId: message.id,
        ),
        isTrue,
      );

      final bookmarks = await messages.watchBookmarkedMessages('ws-1').first;
      expect(bookmarks, hasLength(1));
      expect(bookmarks.single.details.conversationId, 'source');
      expect(bookmarks.single.details.messageId, message.id);
    });

    test(
      'source deletion removes bookmarks without copying into fork',
      () async {
        final message = await _createMessage(messages, 'source');
        expect(
          await messages.bookmarkMessage(
            workspaceId: 'ws-1',
            conversationId: 'source',
            messageId: message.id,
          ),
          isTrue,
        );
        final fork = await conversations.forkConversation('source');

        expect(await conversations.deleteConversation('source'), isTrue);

        expect(await messages.watchBookmarkedMessages('ws-1').first, isEmpty);
        expect(await messages.getMessagesByConversation(fork.id), hasLength(1));
      },
    );

    test('keeps bookmark target after its message is deleted', () async {
      final message = await _createMessage(messages, 'source');
      expect(
        await messages.bookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: 'source',
          messageId: message.id,
        ),
        isTrue,
      );

      expect(
        await messages.deleteMessage(message.id, conversationId: 'source'),
        isTrue,
      );

      final bookmarks = await messages.watchBookmarkedMessages('ws-1').first;

      expect(bookmarks, hasLength(1));
      expect(bookmarks.single.details.messageId, message.id);
      expect(bookmarks.single.details.conversationId, 'source');
      expect(bookmarks.single.details.excerpt, message.content);
      expect(bookmarks.single.details.isUser, isTrue);
      expect(
        bookmarks.single.details.createdAt.millisecondsSinceEpoch,
        message.createdAt.millisecondsSinceEpoch,
      );
    });

    test('unbookmark removes saved message from workspace list', () async {
      final message = await _createMessage(messages, 'source');
      expect(
        await messages.bookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: 'source',
          messageId: message.id,
        ),
        isTrue,
      );

      expect(
        await messages.unbookmarkMessage(
          workspaceId: 'ws-1',
          conversationId: 'source',
          messageId: message.id,
        ),
        isTrue,
      );

      expect(await messages.watchBookmarkedMessages('ws-1').first, isEmpty);
    });
  });
}

Future<MessageEntity> _createMessage(
  MessageRepository repository,
  String conversationId, {
  bool isUser = true,
}) => repository.createMessage(
  .new(
    conversationId: conversationId,
    content: 'Saved response',
    messageType: .text,
    isUser: isUser,
    status: .sent,
  ),
);
