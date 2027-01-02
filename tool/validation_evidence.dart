import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const _snapshotVersion = 'auravibes-validation-snapshot-v1\u0000';

class SourceSnapshot {
  const new(this.root, this.head, this.fingerprint, this.dirty);
  final String root;
  final String head;
  final String fingerprint;
  final bool dirty;
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

List<int> _git(String root, List<String> arguments) {
  final result = Process.runSync(
    'git',
    ['-C', root, ...arguments],
    stdoutEncoding: null,
    stderrEncoding: null,
  );
  if (result.exitCode != 0) {
    throw StateError('could not inspect the Git source snapshot');
  }
  return result.stdout as List<int>;
}

String _gitText(String root, List<String> arguments) =>
    utf8.decode(_git(root, arguments)).trim();

String resolvePath(String input) {
  final path = p.normalize(p.absolute(input));
  if (FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    return File(path).resolveSymbolicLinksSync();
  }
  final parent = p.dirname(path);
  if (parent == path) return path;
  return p.join(resolvePath(parent), p.basename(path));
}

SourceSnapshot repositoryContext(String directory) {
  final root = Directory(_gitText(directory, ['rev-parse', '--show-toplevel']))
      .resolveSymbolicLinksSync();
  final head = _gitText(root, ['rev-parse', 'HEAD']);
  final status = _git(root, [
    'status',
    '--porcelain=v1',
    '-z',
    '--untracked-files=all',
    '--renames',
  ]);
  final diff = _git(root, [
    'diff',
    '--binary',
    '--no-ext-diff',
    '--no-textconv',
    'HEAD',
    '--',
  ]);
  final untracked = _git(root, [
    'ls-files',
    '--others',
    '--exclude-standard',
    '-z',
  ]);
  final result = _DigestSink();
  final bytes = sha256.startChunkedConversion(result)
    ..add(utf8.encode(_snapshotVersion));
  void length(int size) =>
      bytes.add((ByteData(8)..setUint64(0, size)).buffer.asUint8List());
  void part(List<int> value) {
    length(value.length);
    bytes.add(value);
  }

  part(utf8.encode(head));
  part(status);
  part(diff);
  final paths = <List<int>>[];
  var start = 0;
  for (var index = 0; index < untracked.length; index++) {
    if (untracked[index] == 0) {
      if (index > start) paths.add(untracked.sublist(start, index));
      start = index + 1;
    }
  }
  paths.sort((a, b) {
    for (var i = 0; i < min(a.length, b.length); i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return a.length.compareTo(b.length);
  });
  for (final encoded in paths) {
    part(encoded);
    try {
      final name = p.join(root, utf8.decode(encoded));
      final type = FileSystemEntity.typeSync(name, followLinks: false);
      if (type == FileSystemEntityType.link) {
        part(utf8.encode('symlink\u0000${Link(name).targetSync()}'));
      } else if (type == FileSystemEntityType.file) {
        final file = File(name).openSync();
        try {
          final size = file.lengthSync();
          length(size + 5);
          bytes.add(utf8.encode('file\u0000'));
          var read = 0;
          while (true) {
            final chunk = file.readSync(256 * 1024);
            if (chunk.isEmpty) break;
            read += chunk.length;
            bytes.add(chunk);
          }
          if (read != size) {
            throw StateError('file changed during validation snapshot');
          }
        } on FileSystemException {
          throw StateError('file could not be read during validation snapshot');
        } finally {
          file.closeSync();
        }
      } else {
        part(utf8.encode('missing\u0000'));
      }
    } on FileSystemException {
      part(utf8.encode('unreadable\u0000'));
    }
  }
  bytes.close();
  return SourceSnapshot(root, head, result.value.toString(), status.isNotEmpty);
}

String defaultStorePath(String root) {
  final common = resolvePath(
    p.join(root, _gitText(root, ['rev-parse', '--git-common-dir'])),
  );
  final env = Platform.environment;
  var state = Platform.isWindows
      ? env['LOCALAPPDATA'] ?? p.join(env['USERPROFILE']!, 'AppData', 'Local')
      : env['XDG_STATE_HOME'] ?? p.join(env['HOME']!, '.local', 'state');
  state = resolvePath(state);
  if (p.equals(state, root) || p.isWithin(root, state)) {
    state = p.join(common, 'auravibes-validation-evidence');
  }
  final key = sha256.convert(utf8.encode(common)).toString().substring(0, 24);
  return p.join(state, 'auravibes', 'validation-evidence', '$key.sqlite3');
}

void _chmod(String mode, String path) {
  if (Platform.isWindows) return;
  if (Process.runSync('chmod', [mode, path]).exitCode != 0) {
    throw StateError('could not protect local evidence');
  }
}

Database openStore(String path) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  _chmod('700', file.parent.path);
  if (!file.existsSync()) file.createSync();
  _chmod('600', file.path);
  final db = sqlite3.open(path)
    ..execute('PRAGMA busy_timeout=30000')
    ..execute('PRAGMA journal_mode=DELETE')
    ..execute('''
CREATE TABLE IF NOT EXISTS validation_evidence (
    id TEXT PRIMARY KEY, started_at TEXT NOT NULL, ended_at TEXT,
    duration_ms INTEGER, command_json TEXT NOT NULL,
    working_directory TEXT NOT NULL,
    package TEXT NOT NULL, head TEXT NOT NULL, fingerprint TEXT NOT NULL,
    toolchain_version TEXT NOT NULL, status TEXT NOT NULL CHECK (status IN
    ('success', 'failure', 'skipped', 'cancelled', 'incomplete')),
    exit_code INTEGER, detail TEXT, reused_from TEXT,
    reuse_allowed INTEGER NOT NULL DEFAULT 1)''');
  if (!db
      .select('PRAGMA table_info(validation_evidence)')
      .any((row) => row['name'] == 'reuse_allowed')) {
    db.execute(
      'ALTER TABLE validation_evidence ADD COLUMN '
      'reuse_allowed INTEGER NOT NULL DEFAULT 1',
    );
  }
  return db;
}

final _sensitive = RegExp(
  '(?:password|passwd|passphrase|secret|token|api[-_]?key|'
  'access[-_]?(?:key|token)|credential|authorization|auth|cookie|'
  r'private[-_]?key|(?:^|[-_])key(?:$|[-_]))',
  caseSensitive: false,
);
final _assignment = RegExp(r'^([A-Za-z_][A-Za-z0-9_-]*)=(.*)$', dotAll: true);

String safeSummary(String input) {
  var value = input.replaceAllMapped(
    RegExp(r'([A-Za-z][A-Za-z0-9+.-]*://)[^/\s?#@]*@'),
    (match) => '${match[1]}<redacted>@',
  );
  value = value.replaceAllMapped(
    RegExp(
      '([?&](?:password|passwd|passphrase|secret|client[-_]?secret|token|'
      'api[-_]?key|access[-_]?(?:key|token)|credential|authorization|auth|'
      r'cookie|key)=)[^&#\s]*',
      caseSensitive: false,
    ),
    (match) => '${match[1]}<redacted>',
  );
  value = value.replaceAllMapped(
    RegExp(
      '((?:[a-z0-9-]*(?:authorization|token|secret|api[-_]?key|cookie)'
      r'[a-z0-9-]*)\s*:\s*)(?:(?:bearer|basic)\s+)?[^,\s;]+',
      caseSensitive: false,
    ),
    (match) => '${match[1]}<redacted>',
  );
  value = value.replaceAllMapped(
    RegExp(r'\b(bearer|basic)\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
    (match) => '${match[1]} <redacted>',
  );
  value = value.replaceAllMapped(
    RegExp(r'\b([A-Za-z_][A-Za-z0-9_-]*=)[^\s]+'),
    (match) => _sensitive.hasMatch(match[1]!.substring(0, match[1]!.length - 1))
        ? '${match[1]}<redacted>'
        : match[0]!,
  );
  return value.replaceAll('\u0000', '').trim().replaceAll(RegExp(r'\s+'), ' ');
}

String _redactJson(String argument) {
  Object? value;
  try {
    value = jsonDecode(argument);
  } on FormatException {
    return argument;
  }
  var changed = false;
  Object? redact(Object? input) {
    if (input is List) return input.map(redact).toList();
    if (input is Map) {
      return input.map((key, item) {
        if (_sensitive.hasMatch(key.toString())) {
          if (item != '<redacted>') changed = true;
          return MapEntry(key, '<redacted>');
        }
        return MapEntry(key, redact(item));
      });
    }
    return input;
  }

  final sanitized = redact(value);
  return changed ? jsonEncode(sanitized) : argument;
}

List<String> sanitizeCommand(
  List<String> command, [
  Set<int> explicit = const {},
]) {
  final sanitized = <String>[];
  var redactNext = false;
  for (var index = 0; index < command.length; index++) {
    var argument = command[index];
    if (redactNext || explicit.contains(index)) {
      sanitized.add('<redacted>');
      redactNext = false;
      continue;
    }
    if (argument.startsWith('-') &&
        !argument.contains('=') &&
        _sensitive.hasMatch(argument)) {
      sanitized.add(argument);
      redactNext = true;
      continue;
    }
    final equals = argument.indexOf('=');
    if (equals >= 0) {
      final prefix = argument.substring(0, equals);
      final value = argument.substring(equals + 1);
      final key = prefix.split('.').last.replaceFirst(RegExp('^-+'), '');
      if (_sensitive.hasMatch(key)) {
        sanitized.add('${safeSummary(prefix)}=<redacted>');
        continue;
      }
      final nested = _assignment.firstMatch(value);
      if (nested != null && _sensitive.hasMatch(nested[1]!)) {
        sanitized.add('${safeSummary(prefix)}=${nested[1]}=<redacted>');
        continue;
      }
      final json = _redactJson(value);
      if (json != value) {
        sanitized.add('${safeSummary(prefix)}=$json');
        continue;
      }
    }
    argument = safeSummary(argument);
    final assignment = _assignment.firstMatch(argument);
    if (assignment != null && _sensitive.hasMatch(assignment[1]!)) {
      argument = '${assignment[1]}=<redacted>';
    }
    sanitized.add(_redactJson(argument));
  }
  return sanitized;
}

String _commandJson(List<String> command) =>
    '[${command.map(jsonEncode).join(', ')}]';
String _now() =>
    '${DateTime.now().toUtc().toIso8601String().substring(0, 23)}+00:00';
String _id() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String _relative(String root, String input) {
  final path = resolvePath(input);
  if (!p.equals(root, path) && !p.isWithin(root, path)) {
    throw ArgumentError(
      'working directory and package must be inside the Git repo',
    );
  }
  return p.relative(path, from: root);
}

Map<String, Object?>? _reusable(
  Database db,
  List<String> command,
  String cwd,
  String package,
  SourceSnapshot source,
  String toolchain,
) {
  final rows = db.select(
    '''
SELECT * FROM validation_evidence WHERE command_json = ?
    AND working_directory = ? AND package = ? AND head = ? AND fingerprint = ?
    AND toolchain_version = ? ORDER BY started_at DESC, rowid DESC LIMIT 1''',
    [
      _commandJson(command),
      cwd,
      package,
      source.head,
      source.fingerprint,
      toolchain,
    ],
  );
  if (rows.isEmpty ||
      rows.first['status'] != 'success' ||
      rows.first['exit_code'] != 0 ||
      rows.first['reuse_allowed'] != 1) {
    return null;
  }
  return Map<String, Object?>.from(rows.first);
}

Map<String, Object?> _machine(Map<String, Object?> row, {bool reused = false}) {
  final result = Map<String, Object?>.from(row);
  result['command'] = jsonDecode(result.remove('command_json')! as String);
  if (reused) result['reused'] = true;
  return result;
}

void _emit(Map<String, Object?> row, {bool json = false, bool reused = false}) {
  if (json) {
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert(_machine(row, reused: reused)),
    );
    return;
  }
  final safeShell = RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$');
  final command = (jsonDecode(row['command_json']! as String) as List)
      .map((v) => v.toString())
      .map(
        (value) => safeShell.hasMatch(value)
            ? value
            : "'${value.replaceAll("'", "'\"'\"'")}'",
      )
      .join(' ');
  final stale = row['stale'] == true ? ' (stale for current source)' : '';
  final code = row['exit_code'] == null ? '' : '; exit ${row['exit_code']}';
  final duration = row['duration_ms'] == null
      ? ''
      : '; ${row['duration_ms']} ms';
  final detail = row['detail'] == null ? '' : ' — ${row['detail']}';
  stdout.writeln(
    '${reused ? 'REUSED ' : ''}${(row['status']! as String).toUpperCase()}'
    '$stale$code$duration; ${row['toolchain_version']}: '
    '$command$detail [evidence ${row['id']}]',
  );
}

Future<String> _toolchain(List<String> command, String cwd) async {
  final executable = p.basenameWithoutExtension(command.first).toLowerCase();
  final known = RegExp(
    r'^(flutter|dart|python(?:2|3)?(?:\.\d+)*|node|npm|go|cargo|pytest)$',
  );
  Future<String?> version(List<String> args) async {
    try {
      final process = await Process.start(
        command.first,
        args,
        workingDirectory: cwd,
      );
      final stdoutText = process.stdout.transform(utf8.decoder).join();
      final stderrText = process.stderr.transform(utf8.decoder).join();
      int result;
      try {
        result = await process.exitCode.timeout(const Duration(seconds: 4));
      } on TimeoutException {
        process.kill();
        await process.exitCode;
        return null;
      }
      if (result != 0) return null;
      final out = await stdoutText;
      final err = await stderrText;
      final text = out.trim().isNotEmpty ? out : err;
      final first = text.trim().split('\n').first;
      return first.isEmpty
          ? null
          : safeSummary(first)
                .substring(0, min(200, safeSummary(first).length));
    } on ProcessException {
      return null;
    }
  }

  if (executable == 'fvm') {
    final fvm = await version(['--version']);
    final flutter = await version(['flutter', '--version']);
    final dart = await version(['dart', '--version']);
    final parts = [if (fvm != null) 'FVM $fvm', ?flutter, ?dart];
    if (parts.isNotEmpty) return parts.join('; ');
  } else if (known.hasMatch(executable)) {
    final value = await version(['--version']);
    if (value != null) return value;
  }
  throw ArgumentError(
    'could not safely detect this toolchain; '
    'pass --toolchain-version explicitly',
  );
}

Future<int> runEvidence(List<String> args) async {
  if (args.isEmpty ||
      !{'run', 'require', 'skip', 'list', 'show'}.contains(args.first)) {
    throw ArgumentError('expected run, require, skip, list, or show');
  }
  final action = args.first;
  final options = <String, String>{};
  final flags = <String>{};
  final redactions = <int>{};
  var command = <String>[];
  String? showId;
  for (var i = 1; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--') {
      command = args.sublist(i + 1);
      break;
    }
    if (arg == '--json' || arg == '--reuse') {
      flags.add(arg);
      continue;
    }
    if ({
      '--package',
      '--toolchain-version',
      '--timeout',
      '--reason',
      '--limit',
      '--redact-arg',
    }.contains(arg)) {
      if (++i >= args.length) throw ArgumentError('missing value for $arg');
      if (arg == '--redact-arg') {
        redactions.add(int.parse(args[i]));
      } else {
        options[arg] = args[i];
      }
      continue;
    }
    if (action == 'show' && showId == null) {
      showId = arg;
      continue;
    }
    if (!arg.startsWith('-') && {'run', 'require', 'skip'}.contains(action)) {
      command = args.sublist(i);
      break;
    }
    throw ArgumentError('unknown argument: $arg');
  }
  final directory = Directory.current.resolveSymbolicLinksSync();
  final source = repositoryContext(directory);
  final db = openStore(defaultStorePath(source.root));
  try {
    final asJson = flags.contains('--json');
    if (action == 'list' || action == 'show') {
      final limit = int.parse(options['--limit'] ?? '20');
      if (limit < 1) throw ArgumentError('--limit must be at least 1');
      final rows = action == 'list'
          ? db.select(
              'SELECT * FROM validation_evidence '
              'ORDER BY started_at DESC LIMIT ?',
              [limit],
            )
          : db.select('SELECT * FROM validation_evidence WHERE id = ?', [
              showId,
            ]);
      if (action == 'show' && rows.isEmpty) {
        throw ArgumentError('validation evidence id was not found');
      }
      final records = rows.map((row) {
        final record = Map<String, Object?>.from(row);
        record['stale'] =
            record['head'] != source.head ||
            record['fingerprint'] != source.fingerprint;
        return record;
      }).toList();
      if (action == 'show') {
        _emit(records.single, json: asJson);
      } else if (asJson) {
        stdout.writeln(
          const JsonEncoder.withIndent('  ')
              .convert(records.map(_machine).toList()),
        );
      } else if (records.isEmpty) {
        stdout.writeln('No validation evidence recorded for this repository.');
      } else {
        records.forEach(_emit);
      }
      return 0;
    }
    if (command.isEmpty) throw ArgumentError('provide a command after --');
    final cwd = _relative(source.root, directory);
    final package = _relative(
      source.root,
      p.join(directory, options['--package'] ?? '.'),
    );
    final sanitized = sanitizeCommand(command, redactions);
    final hasRedactions =
        redactions.isNotEmpty || jsonEncode(sanitized) != jsonEncode(command);
    final rawToolchain = safeSummary(
      options['--toolchain-version'] ?? await _toolchain(command, directory),
    );
    final toolchain = rawToolchain.substring(0, min(200, rawToolchain.length));
    if (action == 'require' && hasRedactions) {
      throw ArgumentError('redacted commands cannot be matched safely');
    }
    if (action == 'require' || (flags.contains('--reuse') && !hasRedactions)) {
      final reusable = _reusable(
        db,
        sanitized,
        cwd,
        package,
        source,
        toolchain,
      );
      if (reusable != null) {
        _emit(reusable, json: asJson, reused: action == 'run');
        return 0;
      }
      if (action == 'require') {
        stderr.writeln(
          'validation evidence: no matching completed success '
          'for the current source snapshot',
        );
        return 1;
      }
    }
    final timeout = options['--timeout'] == null
        ? null
        : double.parse(options['--timeout']!);
    if (timeout != null && timeout <= 0) {
      throw ArgumentError('--timeout must be greater than zero');
    }
    if (action == 'skip' && options['--reason'] == null) {
      throw ArgumentError('--reason is required');
    }
    final id = _id();
    final skipped = action == 'skip';
    final reason = safeSummary(options['--reason'] ?? '');
    db.execute(
      '''
INSERT INTO validation_evidence
      (id, started_at, ended_at, duration_ms, command_json, working_directory, package, head,
       fingerprint, toolchain_version, status, exit_code, detail, reused_from, reuse_allowed)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, NULL, ?)''',
      [
        id,
        _now(),
        if (skipped) _now() else null,
        if (skipped) 0 else null,
        _commandJson(sanitized),
        cwd,
        package,
        source.head,
        source.fingerprint,
        toolchain,
        if (skipped) 'skipped' else 'incomplete',
        if (skipped)
          reason.substring(0, min(300, reason.length))
        else
          'started; no command exit code has been recorded',
        if (skipped || hasRedactions) 0 else 1,
      ],
    );
    if (skipped) {
      _emit(
        Map.from(
          db.select('SELECT * FROM validation_evidence WHERE id = ?', [
            id,
          ]).single,
        ),
        json: asJson,
      );
      return 0;
    }
    final watch = Stopwatch()..start();
    int? code;
    String? detail;
    var cancelled = false;
    final interrupted = Completer<int>();
    final signal = ProcessSignal.sigint.watch().listen((_) {
      if (!interrupted.isCompleted) interrupted.complete(-9999);
    });
    try {
      final process = await Process.start(
        command.first,
        command.sublist(1),
        workingDirectory: directory,
        mode: ProcessStartMode.inheritStdio,
      );
      try {
        var result = Future.any([process.exitCode, interrupted.future]);
        if (timeout != null) {
          result = result.timeout(
            Duration(milliseconds: (timeout * 1000).round()),
          );
        }
        final value = await result;
        if (value == -9999) {
          cancelled = true;
          detail = 'cancelled by user';
          process.kill();
          try {
            await process.exitCode.timeout(const Duration(seconds: 2));
          } on TimeoutException {
            process.kill(ProcessSignal.sigkill);
            await process.exitCode;
          }
        } else {
          code = value;
        }
      } on TimeoutException {
        process.kill();
        try {
          await process.exitCode.timeout(const Duration(seconds: 2));
        } on TimeoutException {
          process.kill(ProcessSignal.sigkill);
          await process.exitCode;
        }
        detail = 'timed out without a command exit code';
      }
    } on ProcessException {
      detail = 'process could not be started';
    } finally {
      await signal.cancel();
    }
    var status = cancelled
        ? 'cancelled'
        : code == null
        ? 'incomplete'
        : code == 0
        ? 'success'
        : 'failure';
    if (status == 'success') {
      final after = repositoryContext(directory);
      if (source.head != after.head ||
          source.fingerprint != after.fingerprint) {
        status = 'incomplete';
        code = null;
        detail = 'source changed during validation';
      }
    }
    db.execute(
      'UPDATE validation_evidence SET ended_at = ?, duration_ms = ?, '
      'status = ?, exit_code = ?, detail = ? WHERE id = ?',
      [_now(), watch.elapsedMilliseconds, status, code, detail, id],
    );
    _emit(
      Map.from(
        db.select('SELECT * FROM validation_evidence WHERE id = ?', [
          id,
        ]).single,
      ),
      json: asJson,
    );
    if (detail == 'timed out without a command exit code') return 124;
    if (cancelled) return 130;
    if (detail == 'source changed during validation') return 1;
    if (code == null) return 127;
    return code < 0 ? 128 + code.abs() : min(code, 255);
  } finally {
    db.close();
  }
}

Future<void> main(List<String> args) async {
  try {
    exitCode = await runEvidence(args);
  } on Object catch (error) {
    stderr.writeln('validation evidence: $error');
    exitCode = 2;
  }
}
