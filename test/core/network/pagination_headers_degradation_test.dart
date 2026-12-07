import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';

const _body =
    '[{"id":"a","name":"A","description":"d","temperament":"t",'
    '"life_span":"1"}]';

BreedsApi _apiWith(MockClientHandler handler) =>
    BreedsApi(MockClient(handler), apiKey: 'test-key');

/// The pagination headers are the one part of the contract the client cannot
/// trust blindly: `/breeds/search` sends none at all (measured), and a proxy or
/// a future version of the endpoint can send them garbled. The client degrades
/// to what it asked for instead of throwing, because losing 25 decodable breeds
/// over one unparseable header would be the worse failure.
void main() {
  group('pagination headers', () {
    for (final header in ['abc', '', '1 0', '25px', ' ']) {
      test(
        'a "$header" value falls back to the requested page and limit',
        () async {
          final api = _apiWith(
            (_) async => http.Response(
              _body,
              200,
              headers: {
                'pagination-count': header,
                'pagination-page': header,
                'pagination-limit': header,
              },
            ),
          );

          final page = await api.getPage(page: 4, limit: 25);

          expect(page.page, 4, reason: 'the request is all the client knows');
          expect(page.limit, 25);
          expect(page.totalCount, isNull, reason: 'the count is unknown');
          expect(page.items, hasLength(1), reason: 'the body is still usable');
        },
      );
    }

    test('a negative count degrades instead of throwing', () async {
      // Negative numbers parse as integers, so nothing is invented: the client
      // keeps what the header said and leaves `hasMore` to the accumulation.
      final api = _apiWith(
        (_) async => http.Response(
          _body,
          200,
          headers: {'pagination-count': '-1', 'pagination-page': '-2'},
        ),
      );

      final page = await api.getPage(page: 0, limit: 25);

      expect(page.page, -2);
      expect(page.totalCount, -1);
    });
  });

  group('search query', () {
    test(
      'reserved characters are percent-encoded and page/limit survive',
      () async {
        late http.Request captured;
        final api = _apiWith((request) async {
          captured = request;
          return http.Response(_body, 200);
        });

        await api.search(query: 'a b&c#d', page: 2, limit: 25);

        // The raw query never reaches the URL unencoded: `&` would open a new
        // parameter and `#` would truncate the path.
        expect(captured.url.query, contains('q=a+b%26c%23d'));
        expect(captured.url.queryParameters, {
          'q': 'a b&c#d',
          'limit': '25',
          'page': '2',
        });
      },
    );
  });

  group('detail', () {
    test('sends the x-api-key header the contract requires', () async {
      late http.Request captured;
      final api = _apiWith((request) async {
        captured = request;
        return http.Response(
          '{"id":"abys","name":"Abyssinian","description":"d",'
          '"temperament":"t","life_span":"14-17"}',
          200,
        );
      });

      await api.fetchById('abys');

      expect(captured.url.path, '/v1/breeds/abys');
      expect(captured.headers['x-api-key'], 'test-key');
    });
  });
}
