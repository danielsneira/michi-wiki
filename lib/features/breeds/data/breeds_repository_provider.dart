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

/// `keepAlive` reproduces the manual `Provider` this replaced: the API object is
/// a pass-through over the shared client and holds no per-screen state.
@Riverpod(keepAlive: true)
BreedsApi breedsApi(Ref ref) =>
    BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey);

/// The repository the UI reads: the remote one behind the 1 h cache.
///
/// Not autoDispose: the cache and the connection pool outlive rebuilds, and a
/// rebuilt cache would spend requests the free plan does not have. The clock
/// comes from [clockProvider], so the decorator stays free of `DateTime.now()`.
@Riverpod(keepAlive: true)
IBreedsRepository breedsRepository(Ref ref) => CachedBreedsRepository(
  RemoteBreedsRepository(ref.watch(breedsApiProvider)),
  clock: ref.watch(clockProvider),
  ttl: ApiConstants.breedsCacheTtl,
);
