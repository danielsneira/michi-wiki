import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/cached_breeds_repository.dart';

void main() {
  test('the repository the app reads is the cached decorator', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response(
        '[{"id":"a","name":"A","description":"d","temperament":"t",'
        '"life_span":"1"}]',
        200,
        headers: {'pagination-count': '1'},
      );
    });
    final container = ProviderContainer(
      overrides: [
        breedsApiProvider.overrideWithValue(
          BreedsApi(client, apiKey: 'test-key'),
        ),
      ],
    );
    addTearDown(container.dispose);

    final repository = container.read(breedsRepositoryProvider);

    expect(repository, isA<CachedBreedsRepository>());

    final first = await repository.getPage(page: 0, limit: 25);
    final second = await repository.getPage(page: 0, limit: 25);

    expect(first.items.single.id, 'a');
    expect(second.items.single.id, 'a');
    expect(
      requests,
      1,
      reason: 'the wired clock and TTL must make the second page a cache hit',
    );
  });
}
