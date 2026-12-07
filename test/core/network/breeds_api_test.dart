import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';

const _twoBreeds =
    '[{"id":"a","name":"A","description":"d","temperament":"t",'
    '"life_span":"1"},{"id":"b","name":"B","description":"d",'
    '"temperament":"t","life_span":"2","origin":"Egypt"}]';

/// The three headers `/v1/breeds` really sends, lowercase as `http` stores them.
const _paginationHeaders = {
  'pagination-count': '107',
  'pagination-page': '2',
  'pagination-limit': '25',
};

BreedsApi apiWith(MockClientHandler handler) =>
    BreedsApi(MockClient(handler), apiKey: 'test-key');

/// Runs [call] and returns the failure it threw, or null when it succeeded.
Future<Object?> failureOf(Future<Object?> Function() call) async {
  try {
    await call();
  } on Object catch (error) {
    return error;
  }
  return null;
}

ServerException asServerError(Object? failure) {
  expect(failure, isA<ServerException>());
  return failure! as ServerException;
}

void main() {
  group('getPage', () {
    test('sends limit, page and the x-api-key header', () async {
      late http.Request captured;
      final api = apiWith((request) async {
        captured = request;
        return http.Response(_twoBreeds, 200);
      });

      await api.getPage(page: 3, limit: 25);

      expect(captured.method, 'GET');
      expect(captured.url.path, '/v1/breeds');
      expect(captured.url.queryParameters, {'limit': '25', 'page': '3'});
      expect(captured.headers['x-api-key'], 'test-key');
    });

    test('returns the breeds of the payload in order', () async {
      final api = apiWith((_) async => http.Response(_twoBreeds, 200));
      final page = await api.getPage(page: 0, limit: 25);
      expect(page.items.map((breed) => breed.id), ['a', 'b']);
    });

    test(
      'takes page, limit and totalCount from the pagination headers',
      () async {
        final api = apiWith(
          (_) async =>
              http.Response(_twoBreeds, 200, headers: _paginationHeaders),
        );

        final page = await api.getPage(page: 0, limit: 25);

        expect(page.page, 2, reason: 'pagination-page wins over the request');
        expect(page.limit, 25);
        expect(page.totalCount, 107);
      },
    );

    test(
      'a response without pagination headers degrades without throwing',
      () async {
        final api = apiWith((_) async => http.Response(_twoBreeds, 200));

        final page = await api.getPage(page: 4, limit: 25);

        expect(page.page, 4, reason: 'the request is all the client knows');
        expect(page.limit, 25);
        expect(page.totalCount, isNull, reason: 'the count is unknown');
      },
    );

    test('decodes the real 107-breed payload', () async {
      final body = File('test/fixtures/breeds.json').readAsStringSync();
      final api = apiWith(
        (_) async => http.Response(body, 200, headers: _paginationHeaders),
      );

      final page = await api.getPage(page: 0, limit: 1000);

      expect(page.items, hasLength(107));
      expect(page.totalCount, 107);
    });

    test('an object root is a ParseException', () async {
      final api = apiWith((_) async => http.Response('{"a":1}', 200));
      expect(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
        isA<ParseException>(),
      );
    });

    test('a non-map element is a ParseException', () async {
      final api = apiWith((_) async => http.Response('[1]', 200));
      expect(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
        isA<ParseException>(),
      );
    });

    test('an undecodable body is a ParseException', () async {
      final api = apiWith((_) async => http.Response('not json', 200));
      expect(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
        isA<ParseException>(),
      );
    });

    test('a rejected request is never a raw transport error', () async {
      final api = apiWith((_) async => http.Response(jsonEncode({}), 500));
      final failure = asServerError(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
      );
      // Exactly the status failure: the body of a 500 never reaches the decoder.
      expect(failure.statusCode, 500);
      expect(failure.message, '');
    });
  });

  group('search', () {
    test('sends q, limit and page, with q encoded', () async {
      late http.Request captured;
      final api = apiWith((request) async {
        captured = request;
        return http.Response(_twoBreeds, 200);
      });

      await api.search(query: 'ab co', page: 1, limit: 25);

      expect(captured.url.path, '/v1/breeds/search');
      expect(captured.url.queryParameters, {
        'q': 'ab co',
        'limit': '25',
        'page': '1',
      });
      expect(captured.headers['x-api-key'], 'test-key');
    });

    test('no results is an empty page, never an exception', () async {
      final api = apiWith((_) async => http.Response('[]', 200));

      final page = await api.search(query: 'zzzz', page: 0, limit: 25);

      expect(page.items, isEmpty);
      expect(page.totalCount, isNull);
      expect(page.page, 0);
      expect(page.limit, 25);
    });

    test('the search page keeps the payload order', () async {
      final api = apiWith((_) async => http.Response(_twoBreeds, 200));
      final page = await api.search(query: 'a', page: 0, limit: 2);
      expect(page.items.map((breed) => breed.id), ['a', 'b']);
    });
  });

  group('fetchById', () {
    test('reads the single object the detail endpoint returns', () async {
      late http.Request captured;
      final api = apiWith((request) async {
        captured = request;
        return http.Response(
          '{"id":"abys","name":"Abyssinian","description":"d",'
          '"temperament":"t","life_span":"14-17"}',
          200,
        );
      });

      final breed = await api.fetchById('abys');

      expect(captured.url.path, '/v1/breeds/abys');
      expect(breed.id, 'abys');
      expect(breed.name, 'Abyssinian');
    });

    test(
      'a list body is a ParseException: this endpoint is not a page',
      () async {
        final api = apiWith((_) async => http.Response('[$_twoBreeds]', 200));
        expect(
          await failureOf(() => api.fetchById('abys')),
          isA<ParseException>(),
        );
      },
    );

    test('an unknown id is ServerException(404)', () async {
      final api = apiWith(
        (_) async => http.Response(
          '{"statusCode":404,"message":"Breed not found","error":"Not Found"}',
          404,
        ),
      );

      final failure = asServerError(await failureOf(() => api.fetchById('x')));

      expect(failure.statusCode, 404);
    });
  });

  group('failure mapping', () {
    test('403 is ServerException(403) with message auth', () async {
      final api = apiWith((_) async => http.Response('', 403));
      final failure = asServerError(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
      );
      expect(failure.statusCode, 403);
      expect(failure.message, 'auth');
    });

    test('429 stays ServerException(429) with no automatic retry', () async {
      var requests = 0;
      final api = apiWith((_) async {
        requests++;
        return http.Response('', 429);
      });

      final failure = asServerError(
        await failureOf(() => api.getPage(page: 0, limit: 25)),
      );

      expect(failure.statusCode, 429);
      expect(requests, 1, reason: 'one request per call, never a retry');
    });

    test('transport failures are NetworkException', () async {
      final errors = <Exception>[
        const SocketException('down'),
        http.ClientException('boom'),
        TimeoutException('slow'),
      ];
      for (final error in errors) {
        final api = apiWith((_) async => throw error);
        expect(
          await failureOf(() => api.getPage(page: 0, limit: 25)),
          isA<NetworkException>(),
          reason: '$error',
        );
      }
    });

    for (final key in ['', ' ']) {
      test('blank key "$key" throws EnvConfigException and sends nothing', () {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response('[]', 200);
        });
        expect(
          () => BreedsApi(client, apiKey: key),
          throwsA(
            isA<EnvConfigException>().having(
              (error) => error.message,
              'message',
              'Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env',
            ),
          ),
        );
        expect(calls, 0);
      });
    }

    testWidgets(
      'a request that never answers fails with NetworkException at the receive '
      'timeout',
      (tester) async {
        // The handler never completes, so only the timeout can end the request.
        final api = BreedsApi(
          MockClient((_) => Completer<http.Response>().future),
          apiKey: 'test-key',
        );

        Object? failure;
        unawaited(
          api
              .getPage(page: 0, limit: 25)
              .then<void>(
                (_) {},
                onError: (Object error) {
                  failure = error;
                },
              ),
        );

        // The knob the test turns is `ApiConstants.receiveTimeout`: one
        // millisecond before it the request is still in flight.
        await tester.pump(
          ApiConstants.receiveTimeout - const Duration(milliseconds: 1),
        );
        expect(failure, isNull, reason: 'the timeout must not fire early');

        await tester.pump(const Duration(seconds: 1));
        expect(failure, isA<NetworkException>());
      },
    );
  });
}
