import 'dart:io';

import 'package:test/test.dart';

import 'sync_object_gateway_schema.dart';

void main() {
  late Directory root;
  late File definition;
  late File latestMigration;

  setUp(() {
    root = Directory.systemTemp.createTempSync('gateway-schema-');
    final original = Directory('${root.path}/20261029124845281-object-gateway')
      ..createSync();
    final latest = Directory('${root.path}/newest')..createSync();
    File('${root.path}/migration_registry.txt').writeAsStringSync(
      '# versions\n20261029124845281-object-gateway\nnewest\n',
    );
    File('${original.path}/migration.sql').writeAsStringSync(
      'BEGIN;\nCREATE SCHEMA IF NOT EXISTS object_gateway;\n'
      'CREATE TABLE object_gateway.keys (id int);\n\n'
      '--\n-- MIGRATION VERSION FOR auravibes\n',
    );
    latestMigration = File('${latest.path}/migration.sql')
      ..writeAsStringSync('CREATE TABLE public.example (id int);');
    definition = File('${latest.path}/definition.sql')
      ..writeAsStringSync('BEGIN;\nCOMMIT;\n');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('appends the original DDL exactly once', () {
    expect(syncObjectGatewaySchema(root), isTrue);
    const expected =
        'BEGIN;\nCOMMIT;\n\nCREATE SCHEMA IF NOT EXISTS object_gateway;\n'
        'CREATE TABLE object_gateway.keys (id int);\n';
    expect(definition.readAsStringSync(), expected);
    expect(syncObjectGatewaySchema(root), isFalse);
    expect(definition.readAsStringSync(), expected);

    latestMigration.writeAsStringSync(
      'ALTER TABLE "OBJECT_GATEWAY".keys ADD COLUMN label text;',
    );
    expect(
      () => syncObjectGatewaySchema(root),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('new gateway migration'),
        ),
      ),
    );
    expect(definition.readAsStringSync(), expected);
  });

  test('reports missing inputs without changing the definition', () {
    latestMigration.deleteSync();
    expect(
      () => syncObjectGatewaySchema(root),
      throwsA(isA<FileSystemException>()),
    );
    expect(definition.readAsStringSync(), 'BEGIN;\nCOMMIT;\n');
  });

  test('fails clearly when the registry or schema markers are missing', () {
    File('${root.path}/migration_registry.txt').writeAsStringSync('newest\n');
    expect(() => syncObjectGatewaySchema(root), throwsFormatException);
    File('${root.path}/migration_registry.txt')
        .writeAsStringSync('20261029124845281-object-gateway\nnewest\n');
    File('${root.path}/20261029124845281-object-gateway/migration.sql')
        .writeAsStringSync('BEGIN;');
    expect(() => syncObjectGatewaySchema(root), throwsFormatException);
    expect(definition.readAsStringSync(), 'BEGIN;\nCOMMIT;\n');
  });

  test('command reports missing inputs on stderr with a nonzero exit', () {
    final tool = Directory('${root.path}/tool')..createSync();
    final script = File('tool/sync_object_gateway_schema.dart')
        .copySync('${tool.path}/sync_object_gateway_schema.dart');
    final result = Process.runSync(Platform.resolvedExecutable, [script.path]);
    expect(result.exitCode, isNot(0));
    expect(result.stdout, isEmpty);
    expect(result.stderr, contains('Schema sync failed:'));
    expect(result.stderr, contains('migration_registry.txt'));
  });
}
