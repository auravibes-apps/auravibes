import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:test/test.dart';

void main() {
  test('falls back to four words and thirty visible characters', () {
    expect(
      fallbackConversationTitle('  Hello   world this is a test  '),
      'Hello world this is',
    );
    expect(fallbackConversationTitle('a' * 100), '${'a' * 27}...');
  });

  test('keeps whole graphemes and ignores words after the fourth', () {
    final emoji = String.fromCharCodes([0x1f469, 0x200d, 0x1f680]);
    final message = 'one\ttwo\nthree  four ${'word ' * 10000}';

    expect(fallbackConversationTitle(message), 'one two three four');
    expect(fallbackConversationTitle(emoji * 30), emoji * 30);
    expect(fallbackConversationTitle(emoji * 31), '${emoji * 27}...');
    expect(fallbackConversationTitle('  \n\t'), isEmpty);
  });

  test('normalizes streaming model titles and falls back when empty', () {
    expect(
      normalizeConversationTitle(' "Title: Deep Focus" ', 'fallback title'),
      'Deep Focus',
    );
    expect(
      normalizeConversationTitle('Conversation: ', 'one two three four'),
      'one two three four',
    );
  });
}
