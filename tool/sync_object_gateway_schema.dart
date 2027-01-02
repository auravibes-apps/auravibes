import 'dart:io';

const _originalVersion = '20261029124845281-object-gateway';
const _schemaStart = 'CREATE SCHEMA IF NOT EXISTS object_gateway;';
const _schemaEnd = '--\n-- MIGRATION VERSION FOR auravibes';

String _read(File file) =>
    file.readAsStringSync().replaceAll('\r\n', '\n').replaceAll('\r', '\n');

bool syncObjectGatewaySchema(Directory migrations) {
  final root = migrations.path;
  final versions = _read(File('$root/migration_registry.txt'))
      .split('\n')
      .where((line) => line.trim().isNotEmpty && !line.startsWith('#'))
      .map((line) => line.trim())
      .toList();
  final originalIndex = versions.indexOf(_originalVersion);
  if (originalIndex < 0) {
    throw const FormatException(
      'Missing $_originalVersion in migration registry',
    );
  }
  for (final version in versions.skip(originalIndex + 1)) {
    final migration = File('$root/$version/migration.sql');
    if (_read(migration).toLowerCase().contains('object_gateway')) {
      throw FormatException(
        '${migration.path} references object_gateway; update the '
        'fresh-database schema synchronizer for the new gateway migration',
      );
    }
  }
  final definition = File('$root/${versions.last}/definition.sql');
  final current = _read(definition);
  if (current.contains(_schemaStart)) return false;

  final original = _read(File('$root/$_originalVersion/migration.sql'));
  final start = original.indexOf(_schemaStart);
  final end = original.indexOf(_schemaEnd);
  if (start < 0 || end < start) {
    throw const FormatException(
      'Missing gateway schema markers in original migration',
    );
  }
  final ddl = original.substring(start, end).trim();
  definition.writeAsStringSync('${current.trimRight()}\n\n$ddl\n');
  return true;
}

void main() {
  try {
    final root = File.fromUri(Platform.script).parent.parent.path;
    syncObjectGatewaySchema(
      Directory('$root/apps/auravibes_server/migrations'),
    );
  } on FileSystemException catch (error) {
    stderr.writeln('Schema sync failed: ${error.message}: ${error.path}');
    exitCode = 1;
  } on FormatException catch (error) {
    stderr.writeln('Schema sync failed: ${error.message}');
    exitCode = 1;
  }
}
