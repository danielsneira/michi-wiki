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

BreedsApi apiWith(MockClientHandler handler) =>
    BreedsApi(MockClient(handler), apiKey: 'test-key');

Future<Object?> failureOf(BreedsApi api) async {
  try {
    await api.fetchBreeds();
  } on Object catch (e) {
    return e;
  }
  return null;
}

void main() {
  test('returns the breeds of a two-item payload in order', () async {
    final api = apiWith((_) async => http.Response(_twoBreeds, 200));
    final breeds = await api.fetchBreeds();
    expect(breeds.map((b) => b.id), ['a', 'b']);
  });

  test('decodes the real 107-breed payload', () async {
    final body = File('test/fixtures/breeds.json').readAsStringSync();
    final api = apiWith((_) async => http.Response(body, 200));
    expect(await api.fetchBreeds(), hasLength(107));
  });

  test(
    'sends x-api-key with the constructor key to the breeds endpoint',
    () async {
      late http.Request captured;
      final api = apiWith((r) async {
        captured = r;
        return http.Response('[]', 200);
      });
      await api.fetchBreeds();
      expect(captured.headers['x-api-key'], 'test-key');
      expect(captured.url.toString(), 'https://api.thecatapi.com/v1/breeds');
      expect(captured.method, 'GET');
    },
  );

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
            (e) => e.message,
            'message',
            'Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env',
          ),
        ),
      );
      expect(calls, 0);
    });
  }

  test('object root is a ParseException', () async {
    final api = apiWith((_) async => http.Response('{"a":1}', 200));
    expect(await failureOf(api), isA<ParseException>());
  });

  test('non-map element is a ParseException', () async {
    final api = apiWith((_) async => http.Response('[1]', 200));
    expect(await failureOf(api), isA<ParseException>());
  });

  test('undecodable body is a ParseException', () async {
    final api = apiWith((_) async => http.Response('not json', 200));
    expect(await failureOf(api), isA<ParseException>());
  });

  test('transport failures are NetworkException', () async {
    final errors = <Exception>[
      const SocketException('down'),
      http.ClientException('boom'),
      TimeoutException('slow'),
    ];
    for (final error in errors) {
      final api = apiWith((_) async => throw error);
      expect(await failureOf(api), isA<NetworkException>(), reason: '$error');
    }
  });

  test('403 is ServerException(403) with message auth', () async {
    final api = apiWith((_) async => http.Response('', 403));
    final e = await failureOf(api);
    expect(e, isA<ServerException>());
    expect((e! as ServerException).statusCode, 403);
    expect((e as ServerException).message, 'auth');
  });

  for (final status in [404, 429, 500]) {
    test('$status is ServerException($status)', () async {
      final api = apiWith((_) async => http.Response('', status));
      final e = await failureOf(api);
      expect(e, isA<ServerException>());
      expect((e! as ServerException).statusCode, status);
    });
  }

  test('a rejected request is never a raw transport error', () async {
    final api = apiWith((_) async => http.Response(jsonEncode({}), 500));
    final e = await failureOf(api);
    // Exactly the status failure, not a decode failure and not a transport one:
    // the body of a 500 never reaches the decoder.
    expect(e, isA<ServerException>());
    expect((e! as ServerException).statusCode, 500);
    expect((e as ServerException).message, '');
  });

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
        api.fetchBreeds().then<void>(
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
}
