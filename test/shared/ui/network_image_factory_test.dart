import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

void main() {
  test('the default factory requests the width it was given', () {
    final provider = defaultNetworkImageFactory(
      'https://example.test/cat.jpg',
      memCacheWidth: 960,
    );

    expect(provider, isA<CachedNetworkImageProvider>());
    expect((provider as CachedNetworkImageProvider).maxWidth, 960);
  });

  test('the default factory caps the decoded width at 1080', () {
    final provider =
        defaultNetworkImageFactory(
              'https://example.test/cat.jpg',
              memCacheWidth: 5000,
            )
            as CachedNetworkImageProvider;

    expect(networkImageMaxCacheWidth, 1080);
    expect(provider.maxWidth, networkImageMaxCacheWidth);
  });

  test('the provider exposes the default factory', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(networkImageFactoryProvider),
      same(defaultNetworkImageFactory),
    );
  });
}
