// coverage:ignore-file
// Required: Drift table DSL is unreachable at runtime.
// (See api_models.dart).
// DCL cannot score Drift's generated table behavior from schema declarations.
// ignore_for_file: number-of-methods, weight-of-class
import 'package:auravibes_app/data/database/drift/enums/messages_table_type.dart';
import 'package:auravibes_app/data/database/drift/tables/conversations.dart';
import 'package:auravibes_app/data/database/drift/tables/table_mixin.dart';
import 'package:drift/drift.dart';

export 'package:auravibes_app/data/database/drift/enums/messages_table_type.dart';

@DataClassName('MessagesTable')
@TableIndex.sql('''
CREATE INDEX IF NOT EXISTS messages_conversation_created_idx
ON messages (conversation_id, created_at)
''')
class Messages extends Table with TableMixin {
  TextColumn get conversationId =>
      text().references(Conversations, #id, onDelete: .cascade)();
  TextColumn get content => text()();
  TextColumn get messageType => textEnum<MessagesTableType>()();
  BoolColumn get isUser => boolean()();
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();
  TextColumn get status => textEnum<MessageTableStatus>()();
  TextColumn get metadata => text().nullable()();
}
