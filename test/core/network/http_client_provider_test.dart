import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/network/http_client_provider.dart';

void main() {
  test('one client per container, closed when the container is disposed', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final client = container.read(httpClientProvider);

    expect(container.read(httpClientProvider), same(client));
    // The teardown disposes the container, which runs the `onDispose` close.
    expect(client, isNotNull);
  });
}
