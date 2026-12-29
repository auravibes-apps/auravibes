// Required: Existing thresholds and limits use numeric values.
// ignore_for_file: cascade_invocations
// Required: Existing test and UI helpers keep compact return flow.
// StringBuffer.write returns void, making cascades meaningless.
// The _processTable method's for-loop bodies separate consecutive
// buffer calls where cascading across control flow is misleading.

import 'package:auravibes_engine/src/connectors/models/url_response.dart';
import 'package:auravibes_engine/src/connectors/models/url_response_format.dart';
import 'package:auravibes_engine/src/url_content_format.dart';
import 'package:characters/characters.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

// Track block boundaries without copying the full document after every tag.
final class _MarkdownBuffer {
  final _text = StringBuffer();
  bool _endsWithNewline = false;
  bool _endsWithBlankLine = false;

  void write(String text) {
    if (text.isEmpty) return;
    _endsWithBlankLine =
        text.endsWith('\n\n') || (_endsWithNewline && text == '\n');
    _endsWithNewline = text.endsWith('\n');
    _text.write(text);
  }

  void writeln([String text = '']) {
    write(text);
    write('\n');
  }

  @override
  String toString() => _text.toString();
}

class const UrlContentTransformer() {
  static const int maxOutputLength = 1024 * 1024;
  static const int _maxHtmlElements = 10000;
  static const int _maxHeadingSearchElements = 100000;
  static const _truncationSuffix = '\n... [truncated]';

  static const Set<String> _blockTags = {
    'div',
    'section',
    'article',
    'main',
    'header',
    'footer',
    'aside',
    'p',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'pre',
    'blockquote',
    'figure',
    'figcaption',
    'details',
    'summary',
    'fieldset',
    'form',
  };

  static const Set<String> _stripTags = {
    'script',
    'style',
    'noscript',
    'iframe',
    'object',
    'embed',
    'svg',
    'canvas',
    'applet',
    'map',
    'area',
  };

  static const Set<String> _skipContentTags = {'nav'};

  TransformedUrlContent transform(
    UrlResponse response, {
    UrlResponseFormat requestedFormat = UrlResponseFormat.defaultFormat,
  }) {
    final contentType = _extractContentType(response.headers);
    final body = response.body;
    final originalLength = body.length;
    final elapsed = response.elapsed;

    final effectiveFormat = requestedFormat == UrlResponseFormat.defaultFormat
        ? UrlResponseFormat.markdown
        : requestedFormat;

    if (contentType == null) {
      return _passthrough(
        body,
        originalLength,
        elapsed,
        contentType,
        .unsupported,
      );
    }

    if (contentType.contains('text/html')) {
      return switch (effectiveFormat) {
        .html => _passthrough(
          body,
          originalLength,
          elapsed,
          contentType,
          .html,
        ),
        .text => _transformHtmlToText(
          body,
          originalLength,
          elapsed,
          contentType,
        ),
        _ => _transformHtml(body, originalLength, elapsed, contentType),
      };
    }

    final isJson =
        contentType == 'application/json' || contentType.endsWith('+json');
    if (isJson) {
      return _passthrough(body, originalLength, elapsed, contentType, .json);
    }

    if (contentType.contains('text/markdown') ||
        contentType.contains('text/x-markdown')) {
      return _passthrough(
        body,
        originalLength,
        elapsed,
        contentType,
        .markdown,
      );
    }

    if (contentType.contains('text/plain')) {
      return _passthrough(body, originalLength, elapsed, contentType, .text);
    }

    return _passthrough(
      body,
      originalLength,
      elapsed,
      contentType,
      .unsupported,
    );
  }

  TransformedUrlContent _transformHtml(
    String body,
    int originalLength,
    Duration elapsed,
    String contentType,
  ) {
    final document = parser.parse(body);

    _stripUnwantedElements(document);

    final titleElement = document.querySelector('title');
    final title = titleElement?.text.trim();

    final bodyElement = document.body;
    if (bodyElement == null) {
      final text = document.text?.trim() ?? '';
      final escaped = _escapeMarkdownText(text);
      final truncatedOutput = _truncateIfNeeded(escaped);

      return TransformedUrlContent(
        body: truncatedOutput.text,
        format: .markdown,
        originalLength: originalLength,
        truncated: truncatedOutput.truncated,
        elapsed: elapsed,
        contentType: contentType,
      );
    }

    if (bodyElement.querySelectorAll('*').length > _maxHtmlElements) {
      return TransformedUrlContent(
        body: _truncationSuffix.trim(),
        format: .markdown,
        originalLength: originalLength,
        truncated: true,
        elapsed: elapsed,
        contentType: contentType,
      );
    }

    final buffer = _MarkdownBuffer();
    final hasTitle = title != null && title.isNotEmpty;
    final titleMatchesH1 =
        hasTitle && _firstRenderedH1(bodyElement)?.text.trim() == title;
    if (hasTitle && !titleMatchesH1) {
      buffer
        ..writeln('# $title')
        ..writeln();
    }

    _processChildren(bodyElement, buffer, 0);

    var markdown = buffer.toString().trim();

    markdown = _collapseBlankLines(markdown);

    final truncatedOutput = _truncateIfNeeded(markdown);

    return TransformedUrlContent(
      body: truncatedOutput.text,
      format: .markdown,
      originalLength: originalLength,
      truncated: truncatedOutput.truncated,
      elapsed: elapsed,
      contentType: contentType,
    );
  }

  TransformedUrlContent _transformHtmlToText(
    String body,
    int originalLength,
    Duration elapsed,
    String contentType,
  ) {
    final document = parser.parse(body);

    _stripUnwantedElements(document);

    final bodyElement = document.body;
    final text = bodyElement?.text ?? document.text ?? '';

    final cleaned = text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    final truncatedOutput = _truncateIfNeeded(cleaned);

    return TransformedUrlContent(
      body: truncatedOutput.text,
      format: .text,
      originalLength: originalLength,
      truncated: truncatedOutput.truncated,
      elapsed: elapsed,
      contentType: contentType,
    );
  }

  void _stripUnwantedElements(dom.Document document) {
    for (final tag in _stripTags) {
      for (final element in document.querySelectorAll(tag)) {
        final _ = element.remove();
      }
    }
  }

  void _processChildren(dom.Element parent, _MarkdownBuffer buffer, int depth) {
    final isOrderedList = parent.localName?.toLowerCase() == 'ol';
    var orderedListIndex = 0;
    for (final node in parent.nodes) {
      if (node is dom.Text) {
        _processTextNode(node, buffer);
      } else if (node is dom.Element) {
        final isListItem = node.localName?.toLowerCase() == 'li';
        if (isOrderedList && isListItem) orderedListIndex++;
        _processElementNode(
          node,
          buffer,
          depth,
          orderedListIndex: isOrderedList && isListItem
              ? orderedListIndex
              : null,
        );
      }
    }
  }

  void _processInlineChildren(dom.Element parent, _MarkdownBuffer buffer) {
    for (final node in parent.nodes) {
      if (node is dom.Text) {
        _processTextNode(node, buffer);
      } else if (node is dom.Element) {
        _processElementNode(node, buffer, 0);
      }
    }
  }

  void _processTextNode(dom.Text textNode, _MarkdownBuffer buffer) {
    final text = _escapeMarkdownText(textNode.text);
    if (text.isNotEmpty) {
      buffer.write(text);
    }
  }

  String _escapeMarkdownText(String text) {
    return text
        .replaceAll(r'\', r'\\')
        .replaceAll('`', r'\`')
        .replaceAll('*', r'\*')
        .replaceAll('_', r'\_')
        .replaceAll('[', r'\[')
        .replaceAll(']', r'\]')
        .replaceAll('<', r'\<')
        .replaceAll('|', r'\|')
        .replaceAll('~', r'\~');
  }

  String _escapeCodeContent(String text) {
    if (!text.contains('`')) return '`$text`';
    var maxRun = 0;
    var run = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] == '`') {
        run++;
        if (run > maxRun) maxRun = run;
      } else {
        run = 0;
      }
    }
    final fence = '`' * (maxRun + 1);

    return '$fence $text $fence';
  }

  void _processElementNode(
    dom.Element element,
    _MarkdownBuffer buffer,
    int depth, {
    int? orderedListIndex,
  }) {
    final tag = element.localName?.toLowerCase() ?? '';

    if (_stripTags.contains(tag)) {
      return;
    }

    if (_skipContentTags.contains(tag)) {
      return;
    }

    switch (tag) {
      case 'br':
      case 'hr':
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
      case 'p':
      case 'li':
        _processTextBlockElement(
          element,
          buffer,
          depth,
          tag,
          orderedListIndex: orderedListIndex,
        );
        return;
      case 'a':
        _processAnchor(element, buffer);
        return;
      case 'strong':
      case 'b':
        _processBold(element, buffer);
        return;
      case 'em':
      case 'i':
        _processItalic(element, buffer);
        return;
      case 'code':
        _processInlineCode(element, buffer);
        return;
      case 'pre':
        _processPreElement(element, buffer);
        return;
      case 'blockquote':
        _processBlockquote(element, buffer);
        return;
      case 'img':
        _processImage(element, buffer);
        return;
      case 'ul':
      case 'ol':
        _ensureNewline(buffer);
        _processChildren(element, buffer, depth + 1);
        _ensureNewline(buffer);
        return;
      case 'table':
        _ensureNewline(buffer);
        _processTable(element, buffer);
        _ensureNewline(buffer);
        return;
      case 'thead':
      case 'tbody':
      case 'tfoot':
        _processChildren(element, buffer, depth);
        return;
      case 'tr':
      case 'th':
      case 'td':
        return;
      default:
        if (_isBlockTag(tag)) {
          _ensureNewline(buffer);
          _processChildren(element, buffer, depth + 1);
          _ensureNewline(buffer);
        } else {
          _processChildren(element, buffer, depth);
        }
    }
  }

  void _processImage(dom.Element element, _MarkdownBuffer buffer) {
    final alt = element.attributes['alt'] ?? '';
    if (alt.isNotEmpty) {
      _ensureNewline(buffer);
      buffer.writeln(_escapeMarkdownText(alt));
    }
  }

  void _processPreElement(dom.Element element, _MarkdownBuffer buffer) {
    _ensureNewline(buffer);
    buffer.writeln('```');

    final codeElement = element.querySelector('code');
    final text = codeElement?.text ?? element.text;

    if (text.isNotEmpty) {
      buffer.writeln(text.trimRight());
    }

    buffer.writeln('```');
    _ensureNewline(buffer);
  }

  void _processBlockquote(dom.Element element, _MarkdownBuffer buffer) {
    _ensureNewline(buffer);

    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isNotEmpty) {
      for (final line in text.split('\n')) {
        buffer.writeln('> $line');
      }
    }

    _ensureNewline(buffer);
  }

  void _processTable(dom.Element table, _MarkdownBuffer buffer) {
    final rows = <List<String>>[];
    for (final tr in table.querySelectorAll('tr')) {
      final cells = <String>[];
      for (final cell in tr.querySelectorAll('th, td')) {
        cells.add(
          cell.text.trim().replaceAll('\n', ' ').replaceAll('|', r'\|'),
        );
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    final firstRow = rows.firstOrNull;

    if (firstRow == null) return;

    var colCount = 0;
    for (final row in rows) {
      if (row.length > colCount) colCount = row.length;
    }

    _writeTableRow(firstRow, colCount, buffer);

    buffer.write('| ');
    for (var i = 0; i < colCount; i++) {
      buffer.write('--- | ');
    }
    buffer.writeln();

    for (var i = 1; i < rows.length; i++) {
      _writeTableRow(rows[i], colCount, buffer);
    }
  }

  bool _isBlockTag(String tag) {
    return _blockTags.contains(tag);
  }

  /// Returns the first rendered `<h1>` in [parent] within the search limit.
  dom.Element? _firstRenderedH1(dom.Element parent) {
    final pending = parent.children.reversed.toList();
    var processedElements = 0;

    while (pending.isNotEmpty &&
        processedElements < _maxHeadingSearchElements) {
      final element = pending.removeLast();
      processedElements++;

      final tag = element.localName?.toLowerCase();
      if (_skipContentTags.contains(tag)) continue;
      if (tag == 'h1') return element;

      pending.addAll(element.children.reversed);
    }

    return null;
  }

  bool _isPreChild(dom.Element element) {
    var parent = element.parent;
    while (parent != null) {
      if (parent.localName?.toLowerCase() == 'pre') return true;
      parent = parent.parent;
    }

    return false;
  }

  void _ensureNewline(_MarkdownBuffer buffer) {
    if (buffer._text.isEmpty || buffer._endsWithBlankLine) return;
    buffer.writeln();
  }

  void _processAnchor(dom.Element element, _MarkdownBuffer buffer) {
    final href = element.attributes['href'];
    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isEmpty) return;
    if (href != null && href.isNotEmpty) {
      buffer.write('[$text]($href)');
    } else {
      buffer.write(text);
    }
  }

  void _processBold(dom.Element element, _MarkdownBuffer buffer) {
    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isNotEmpty) {
      buffer.write('**$text**');
    }
  }

  void _processItalic(dom.Element element, _MarkdownBuffer buffer) {
    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isNotEmpty) {
      buffer.write('*$text*');
    }
  }

  void _processInlineCode(dom.Element element, _MarkdownBuffer buffer) {
    if (_isPreChild(element)) return;
    final text = element.text.trim();
    if (text.isNotEmpty) {
      buffer.write(_escapeCodeContent(text));
    }
  }

  void _processTextBlockElement(
    dom.Element element,
    _MarkdownBuffer buffer,
    int depth,
    String tag, {
    int? orderedListIndex,
  }) {
    switch (tag) {
      case 'br':
        buffer.writeln();
        return;
      case 'hr':
        buffer.writeln();
        buffer.writeln('---');
        buffer.writeln();
        return;
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        _processHeading(element, buffer, tag);
        return;
      case 'p':
        _processParagraph(element, buffer);
        return;
      case 'li':
        _processListItem(
          element,
          buffer,
          depth,
          orderedListIndex: orderedListIndex,
        );
        return;
    }
  }

  void _processHeading(
    dom.Element element,
    _MarkdownBuffer buffer,
    String tag,
  ) {
    final level = int.parse(tag.replaceFirst('h', ''));
    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isEmpty) return;

    _ensureNewline(buffer);
    buffer.writeln('${'#' * level} $text');
    _ensureNewline(buffer);
  }

  void _processParagraph(dom.Element element, _MarkdownBuffer buffer) {
    final inlineBuffer = _MarkdownBuffer();
    _processInlineChildren(element, inlineBuffer);
    final text = inlineBuffer.toString().trim();
    if (text.isEmpty) return;

    _ensureNewline(buffer);
    buffer.writeln(text);
  }

  void _processListItem(
    dom.Element element,
    _MarkdownBuffer buffer,
    int depth, {
    int? orderedListIndex,
  }) {
    _ensureNewline(buffer);
    final indent = '  ' * (depth > 0 ? depth - 1 : 0);
    buffer.write('$indent${_listMarker(orderedListIndex)}');
    _processChildren(element, buffer, depth);
  }

  String _listMarker(int? orderedListIndex) {
    if (orderedListIndex == null) return '- ';
    return '$orderedListIndex. ';
  }

  void _writeTableRow(
    List<String> cells,
    int colCount,
    _MarkdownBuffer buffer,
  ) {
    buffer.write('| ');
    for (var i = 0; i < colCount; i++) {
      buffer.write(i < cells.length ? cells[i] : '');
      buffer.write(' | ');
    }
    buffer.writeln();
  }

  String _collapseBlankLines(String markdown) {
    return markdown.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  TransformedUrlContent _passthrough(
    String body,
    int originalLength,
    Duration elapsed,
    String? contentType,
    UrlContentFormat format,
  ) {
    if (body.isEmpty) {
      return TransformedUrlContent(
        body: body,
        format: format,
        originalLength: originalLength,
        truncated: false,
        elapsed: elapsed,
        contentType: contentType,
      );
    }

    final truncatedOutput = _truncateIfNeeded(body);

    return TransformedUrlContent(
      body: truncatedOutput.text,
      format: format,
      originalLength: originalLength,
      truncated: truncatedOutput.truncated,
      elapsed: elapsed,
      contentType: contentType,
    );
  }

  ({String text, bool truncated}) _truncateIfNeeded(String body) {
    if (body.length <= maxOutputLength) {
      return (text: body, truncated: false);
    }

    return (
      text:
          '${body.characters.take(maxOutputLength - _truncationSuffix.length)}'
          '$_truncationSuffix',
      truncated: true,
    );
  }

  String? _extractContentType(Map<String, List<String>> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'content-type') {
        final values = entry.value;
        final contentType = values.firstOrNull;
        if (contentType != null) {
          return contentType.split(';').first.trim().toLowerCase();
        }
      }
    }

    return null;
  }
}
