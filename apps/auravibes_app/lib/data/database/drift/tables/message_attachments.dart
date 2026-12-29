// coverage:ignore-file
// Required: Drift table DSL is unreachable at runtime.
// DCL cannot score Drift's generated table behavior from schema declarations.
// ignore_for_file: number-of-methods, weight-of-class
import 'package:auravibes_app/data/database/drift/tables/messages.dart';
import 'package:auravibes_app/data/database/drift/tables/table_mixin.dart';
import 'package:auravibes_app/data/database/drift/tables/workspace_assets.dart';
import 'package:drift/drift.dart';

@DataClassName('MessageAttachmentsTable')
@TableIndex.sql('''
CREATE INDEX IF NOT EXISTS message_attachments_message_idx
ON message_attachments (message_id)
''')
class MessageAttachments extends Table with TableMixin {
  TextColumn get messageId =>
      text().references(Messages, #id, onDelete: .cascade)();
  TextColumn get toolCallId => text().nullable()();
  TextColumn get assetId =>
      text().nullable().references(WorkspaceAssets, #id)();
  TextColumn get localPath => text()();
  TextColumn get fileName => text()();
  TextColumn get displayName => text().withDefault(const Constant(''))();
  TextColumn get mimeType => text()();
  TextColumn get modality => text()();
  IntColumn get sizeBytes => integer()();
}
