import 'package:auravibes_app/utils/string_extensions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('truncation counts whole graphemes including the suffix', () {
    final emoji = String.fromCharCodes([0x1f469, 0x200d, 0x1f680]);
    final accent = String.fromCharCode(0x301);
    final text = '${emoji}e${accent}abc';

    expect(text.truncateCharacters(5), text);
    expect(
      text.truncateCharacters(4, suffix: emoji),
      '${emoji}e${accent}a$emoji',
    );
    expect(text.truncateCharacters(3, suffix: ''), '${emoji}e${accent}a');
    expect(text.truncateCharacters(2), '..');
    expect(text.truncateCharacters(0), '');
  });

  group('orPlaceholder', () {
    test('replaces missing and unusable values', () {
      const String? missing = null;

      expect(missing.orPlaceholder(), '-');
      expect(''.orPlaceholder(), '-');
      expect('  '.orPlaceholder(), '-');
      expect('nUlL'.orPlaceholder(), '-');
    });

    test('trims valid values and accepts a custom placeholder', () {
      expect('  David  '.orPlaceholder(), 'David');
      expect(' null '.orPlaceholder('Unknown'), 'Unknown');
    });
  });

  group('toHumanReadable', () {
    test('converts snake_case to human readable', () {
      expect('read_file'.toHumanReadable(), 'Read File');
      expect('my_server_name'.toHumanReadable(), 'My Server Name');
    });

    test('converts camelCase to human readable', () {
      expect('readFile'.toHumanReadable(), 'Read File');
      expect('sendMessage'.toHumanReadable(), 'Send Message');
    });

    test('converts PascalCase to human readable', () {
      expect('MyServer'.toHumanReadable(), 'My Server');
    });

    test('converts kebab-case to human readable', () {
      expect('read-file'.toHumanReadable(), 'Read File');
      expect('my-server-name'.toHumanReadable(), 'My Server Name');
    });

    test('converts UPPER_SNAKE_CASE to human readable', () {
      expect('READ_FILE'.toHumanReadable(), 'Read File');
    });

    test('handles empty string', () {
      expect(''.toHumanReadable(), '');
    });

    test('handles string with mixed separators', () {
      expect('my-server_name'.toHumanReadable(), 'My Server Name');
    });

    test('handles already formatted string', () {
      expect('Hello'.toHumanReadable(), 'Hello');
      expect('Hello World'.toHumanReadable(), 'Hello World');
    });

    test('handles single word', () {
      expect('word'.toHumanReadable(), 'Word');
    });
  });
}
