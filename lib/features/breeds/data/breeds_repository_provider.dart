import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/core/network/http_client_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_repository_provider.g.dart';

/// `keepAlive` reproduces the manual `Provider` this replaced: the API object is
/// a pass-through over the shared client and holds no per-screen state.
@Riverpod(keepAlive: true)
BreedsApi breedsApi(Ref ref) =>
    BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey);

/// Not autoDispose: the repository and its connection pool outlive rebuilds.
@Riverpod(keepAlive: true)
IBreedsRepository breedsRepository(Ref ref) =>
    RemoteBreedsRepository(ref.watch(breedsApiProvider));
