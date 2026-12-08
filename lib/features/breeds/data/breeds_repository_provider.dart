import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/core/network/http_client_provider.dart';
import 'package:michi_wiki/core/time/clock.dart';
import 'package:michi_wiki/features/breeds/data/cached_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_repository_provider.g.dart';

@Riverpod(keepAlive: true)
BreedsApi breedsApi(Ref ref) =>
    BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey);

/// Not autoDispose: a rebuilt cache would spend requests the free plan does not have,
/// and the clock arrives from [clockProvider] so the decorator never calls `now()`.
@Riverpod(keepAlive: true)
IBreedsRepository breedsRepository(Ref ref) => CachedBreedsRepository(
  RemoteBreedsRepository(ref.watch(breedsApiProvider)),
  clock: ref.watch(clockProvider),
  ttl: ApiConstants.breedsCacheTtl,
);
