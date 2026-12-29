import 'package:auravibes_engine/src/connectors/execution/connector_response_decoder.dart';
import 'package:auravibes_engine/src/connectors/models/url_response.dart';
import 'package:test/test.dart';

void main() {
  String decode(String body) => const ConnectorResponseDecoder()(
    UrlResponse(
      statusCode: 200,
      body: body,
      headers: const {
        'content-type': ['text/event-stream'],
      },
      elapsed: Duration.zero,
    ),
  ).body;

  test('splits adjacent events after a long multiline JSON payload', () {
    final items = List.filled(4096, 'data: "item",  ').join('\n');
    final body =
        'data: {"delta":"a","items":[\n$items\n'
        'data: "end"]}\ndata: {"delta":"b"}';

    expect(decode(body), 'ab');
  });

  test('keeps malformed and truncated data at event boundaries', () {
    expect(decode('data: text,\ndata: more\n\ndata: {'), 'text,\nmore{');
  });
}
