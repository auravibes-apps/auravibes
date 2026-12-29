/// Longest complete rune prefix fitting the UTF-8 budget inside JSON quotes.
String jsonStringPrefix(String source, int budget) {
  final prefix = StringBuffer();
  var remaining = budget;
  for (final rune in source.runes) {
    final size = switch (rune) {
      // Quotes, backslash and the five short control escapes.
      0x22 || 0x5c || 8 || 9 || 10 || 12 || 13 => 2,
      < 0x20 || >= 0xd800 && <= 0xdfff => 6,
      <= 0x7f => 1,
      <= 0x7ff => 2,
      <= 0xffff => 3,
      _ => 4,
    };
    if (size > remaining) break;
    prefix.writeCharCode(rune);
    remaining -= size;
  }

  return prefix.toString();
}
