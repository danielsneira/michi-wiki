import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// Thin pass-through to [BreedsApi]; errors propagate untouched.
class RemoteBreedsRepository implements IBreedsRepository {
  const RemoteBreedsRepository(this._api);

  final BreedsApi _api;

  @override
  Future<List<Breed>> fetchBreeds() => _api.fetchBreeds();
}
