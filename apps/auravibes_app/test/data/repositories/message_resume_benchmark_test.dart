import 'dart:async';

import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../database/drift/database_test_utils.dart';

void main() {
  final gate = _AttachmentQueryGate();
  final database = AppDatabase(
    connection: DatabaseConnection(NativeDatabase.memory()).interceptWith(gate),
  );
  setUp(() async {
    gate.reset();
    await clearAppDatabase(database);
  });
  tearDownAll(database.close);

  test('watch catches a transaction during initial hydration', () async {
    await _seedDatabase(database, 1);
    final repository = MessageRepository(database);
    gate.armed = true;
    addTearDown(gate.release);
    final rows = StreamIterator(
      repository.watchMessagesByConversation('resume-1'),
    );
    addTearDown(rows.cancel);
    final initial = rows.moveNext();
    await gate.started.future;
    await database.transaction(() async {
      for (final content in ['pending', 'committed']) {
        final _ = await database.messageDao.patchMessage(
          'message-0',
          MessagesCompanion(content: Value(content)),
        );
      }
    });
    gate.release();
    expect(await initial, isTrue);
    expect(await rows.moveNext(), isTrue);
    expect(rows.current.single.content, 'committed');
    expect(gate.fullTableReads, isEmpty);
  });

  test('an unrelated message cannot leak into the transcript', () async {
    await _seedDatabase(database, 1);
    final repository = MessageRepository(database);
    final rows = StreamIterator(
      repository.watchTranscriptMessagesByConversation('resume-1'),
    );
    addTearDown(rows.cancel);
    expect(await rows.moveNext(), isTrue);
    final workspace = (await database.workspaceDao.getAllWorkspaces()).single;
    await database.transaction(() async {
      final other = await database.conversationDao.insertConversation(
        .insert(workspaceId: workspace.id, title: 'other'),
      );
      final _ = await database.messageDao.insertMessage(
        .insert(
          conversationId: other.id,
          content: 'outside',
          messageType: .text,
          isUser: true,
          status: .sent,
        ),
      );
    });
    expect(await rows.moveNext(), isTrue);
    expect(rows.current.single.id, 'message-0');
  });

  test('watch refreshes on attachment and conversation writes', () async {
    await _seedDatabase(database, 1);
    final repository = MessageRepository(database);
    final rows = StreamIterator(
      repository.watchMessagesByConversation('resume-1'),
    );
    addTearDown(rows.cancel);
    expect(await rows.moveNext(), isTrue);
    expect(rows.current.single.attachments, hasLength(1));
    final _ = await database.delete(database.messageAttachments).go();
    expect(await rows.moveNext(), isTrue);
    expect(rows.current.single.attachments, isEmpty);
    final changed = await database.conversationDao.patchConversation(
      'resume-1',
      const ConversationsCompanion(title: Value('updated')),
    );
    expect(changed, isTrue);
    expect(await rows.moveNext(), isTrue);
    await rows.cancel();
    final next = await repository.watchMessagesByConversation('resume-1').first;
    expect(next.single.attachments, isEmpty);
  });

  for (final messageCount in [40, 2000]) {
    test('resume baseline: $messageCount messages', () async {
      final conversationId = 'resume-$messageCount';
      final attachmentCount = messageCount ~/ 4;
      await _seedDatabase(database, messageCount);
      final streamRepository = MessageRepository(database);
      final firstValue = Completer<List<MessageEntity>>();
      final streamTimer = Stopwatch()..start();
      void handleValue(List<MessageEntity> value) {
        if (!firstValue.isCompleted && value.isNotEmpty) {
          streamTimer.stop();
          firstValue.complete(value);
        }
      }

      final subscription = streamRepository
          .watchMessagesByConversation(conversationId)
          .listen(handleValue, onError: firstValue.completeError);
      addTearDown(subscription.cancel);
      final streamed = await firstValue.future.timeout(
        const Duration(seconds: 30),
      );
      _expectRows(streamed, messageCount, attachmentCount);
      await subscription.cancel();

      await _seedDatabase(database, messageCount);
      final readRepository = MessageRepository(database);
      final readTimer = Stopwatch()..start();
      final hydrated = await readRepository.getMessagesByConversation(
        conversationId,
      );
      readTimer.stop();
      _expectRows(hydrated, messageCount, attachmentCount);

      addTearDown(gate.release);
      gate.reset();
      await _seedDatabase(database, messageCount);
      final cancelRepository = MessageRepository(database);
      gate.armed = true;
      var canceledEmissions = 0;
      final pendingSubscription = cancelRepository
          .watchMessagesByConversation(conversationId)
          .listen((_) => canceledEmissions++);
      addTearDown(pendingSubscription.cancel);
      await gate.started.future.timeout(const Duration(seconds: 30));
      final cancelTimer = Stopwatch()..start();
      await pendingSubscription.cancel();
      cancelTimer.stop();
      expect(canceledEmissions, 0);
      expect(gate.completed.isCompleted, isFalse);
      final continuedTimer = Stopwatch()..start();
      gate.release();
      await gate.completed.future.timeout(const Duration(seconds: 30));
      continuedTimer.stop();
      expect(canceledEmissions, 0);

      debugPrint(
        'resume baseline messages=$messageCount attachments=$attachmentCount '
        'firstUsefulStreamUs=${streamTimer.elapsedMicroseconds} '
        'fullHydrationUs=${readTimer.elapsedMicroseconds} '
        'cancelPendingWatchUs=${cancelTimer.elapsedMicroseconds} '
        'attachmentQueryAfterCancelUs=${continuedTimer.elapsedMicroseconds}',
      );
    });
  }
}

void _expectRows(
  List<MessageEntity> rows,
  int messageCount,
  int attachmentCount,
) {
  expect(rows, hasLength(messageCount));
  expect(
    rows.fold<int>(0, (total, message) => total + message.attachments.length),
    attachmentCount,
  );
}

Future<void> _seedDatabase(AppDatabase database, int messageCount) async {
  await clearAppDatabase(database);
  final workspace = await database.workspaceDao.insertWorkspace(
    .insert(name: 'Benchmark Workspace', type: .local),
  );
  final conversationId = 'resume-$messageCount';
  final _ = await database.conversationDao.insertConversation(
    .insert(
      id: Value(conversationId),
      workspaceId: workspace.id,
      title: 'Resume benchmark',
    ),
  );
  final createdAt = DateTime.utc(2026);
  await database.transaction(() async {
    await database.batch((batch) {
      batch
        ..insertAll(database.messages, [
          for (var index = 0; index < messageCount; index++)
            MessagesCompanion.insert(
              id: .new('message-$index'),
              createdAt: .new(createdAt.add(.new(seconds: index))),
              conversationId: conversationId,
              content: 'Message $index ${'content ' * 32}',
              messageType: .text,
              isUser: index.isEven,
              status: .sent,
            ),
        ])
        ..insertAll(database.messageAttachments, [
          for (var index = 0; index < messageCount; index += 4)
            MessageAttachmentsCompanion.insert(
              id: .new('attachment-$index'),
              messageId: 'message-$index',
              localPath: '/benchmark/image-$index.png',
              fileName: 'image-$index.png',
              displayName: .new('image-$index.png'),
              mimeType: 'image/png',
              modality: 'image',
              sizeBytes: 1024,
            ),
        ]);
    });
  });
}

class _AttachmentQueryGate extends QueryInterceptor {
  new() {
    reset();
  }

  bool armed = false;
  final fullTableReads = <String>[];
  Completer<void> started = Completer<void>();
  Completer<void> completed = Completer<void>();
  Completer<void> _resume = Completer<void>();

  void reset() {
    fullTableReads.clear();
    armed = false;
    started = Completer<void>();
    completed = Completer<void>();
    _resume = Completer<void>();
  }

  void release() {
    if (!_resume.isCompleted) _resume.complete();
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    if (statement.startsWith('SELECT * FROM') &&
        !statement.contains(' WHERE ')) {
      fullTableReads.add(statement);
    }
    if (!armed ||
        started.isCompleted ||
        !statement.contains('message_attachments') ||
        !statement.contains(' IN ')) {
      return await executor.runSelect(statement, args);
    }
    started.complete();
    await _resume.future;
    final rows = await executor.runSelect(statement, args);
    completed.complete();

    return rows;
  }
}
