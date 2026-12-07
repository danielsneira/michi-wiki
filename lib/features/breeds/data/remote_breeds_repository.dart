import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// Thin pass-through to [BreedsApi]: no logic of its own, no cache, and every
/// error propagates untouched.
class RemoteBreedsRepository implements IBreedsRepository {
  const RemoteBreedsRepository(this._api);

  final BreedsApi _api;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) =>
      _api.getPage(page: page, limit: limit);

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => _api.search(query: query, page: page, limit: limit);

  @override
  Future<Breed> getById(String id) => _api.fetchById(id);

  /// Nothing to drop: this layer holds no state. The cache above it does.
  @override
  void clearCache() {}
}
