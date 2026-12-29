import 'dart:convert';

import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:auravibes_engine/src/json_string_prefix.dart';
import 'package:test/test.dart';

void main() {
  test('JSON prefixes match the encoder at every byte boundary', () {
    final source = String.fromCharCodes([
      ...List.generate(128, (index) => index),
      0x80,
      0x7ff,
      0x800,
      0xd800,
      0xffff,
      0xdc00,
      0x10000,
      0x10ffff,
    ]);
    var previous = '';
    var budget = 0;
    for (final rune in source.runes) {
      final next = '$previous${String.fromCharCode(rune)}';
      final bytes = utf8.encode(jsonEncode(next)).length - 2;
      for (; budget < bytes; budget++) {
        expect(jsonStringPrefix(source, budget), previous);
      }
      previous = next;
    }
    expect(jsonStringPrefix(source, budget), source);
  });

  test('reads canonical projection size and limit', () {
    final source = '😀' * defaultToolOutputBytes;
    final projection = projectToolOutput(source);

    final metadata = readToolOutputProjectionMetadata(projection.text);

    expect(metadata?.originalBytes, utf8.encode(source).length);
    expect(metadata?.limitBytes, defaultToolOutputBytes);
  });

  test('rejects ordinary, malformed, and forged projection data', () {
    final valid = projectToolOutput(
      'x' * 1024,
      policy: const AgentToolOutputPolicy(maxBytes: 512),
    ).text;
    final forged = jsonDecode(valid) as Map<String, dynamic>;
    (forged['_toolOutput'] as Map<String, dynamic>)['format'] = 'other';

    expect(readToolOutputProjectionMetadata('ordinary result'), isNull);
    expect(readToolOutputProjectionMetadata(' $valid'), isNull);
    expect(readToolOutputProjectionMetadata('{"_toolOutput":'), isNull);
    expect(
      readToolOutputProjectionMetadata('$valid${' ' * defaultToolOutputBytes}'),
      isNull,
    );
    expect(readToolOutputProjectionMetadata('{invalid'), isNull);
    expect(readToolOutputProjectionMetadata(jsonEncode(forged)), isNull);
    expect(readToolOutputProjectionMetadata('{"_toolOutput":{}}'), isNull);
  });
}
