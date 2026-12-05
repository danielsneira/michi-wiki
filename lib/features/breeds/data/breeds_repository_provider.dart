import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/core/network/http_client_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';

final breedsApiProvider = Provider<BreedsApi>(
  (ref) =>
      BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey),
);

/// Not autoDispose: the repository and its connection pool outlive rebuilds.
final breedsRepositoryProvider = Provider<IBreedsRepository>(
  (ref) => RemoteBreedsRepository(ref.watch(breedsApiProvider)),
);
