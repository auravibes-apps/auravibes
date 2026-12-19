import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Offset> markdownTextOffset(WidgetTester tester, String label) async {
  final finder = find.byWidgetPredicate(
    (widget) => widget is RichText && widget.text.toPlainText().contains(label),
  );
  await tester.ensureVisible(finder);
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final text = tester.widget<RichText>(finder).text.toPlainText();
  final start = text.indexOf(label);
  final boxes = paragraph.getBoxesForSelection(
    .new(baseOffset: start, extentOffset: start + label.length),
  );
  final box = boxes.firstOrNull;
  if (box == null) throw StateError('No text box found for $label');

  return paragraph.localToGlobal(box.toRect().center);
}

Future<void> tapMarkdownLink(WidgetTester tester, String label) async {
  await tester.tapAt(await markdownTextOffset(tester, label));
}
