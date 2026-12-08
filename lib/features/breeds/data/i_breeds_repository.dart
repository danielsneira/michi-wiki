import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';

/// Nothing above this line knows a URL, `page` or `limit`.
abstract interface class IBreedsRepository {
  /// `page` is zero-based.
  Future<BreedsPage> getPage({required int page, required int limit});

  /// `query` is never empty.
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  });

  Future<Breed> getById(String id);

  void clearCache();
}
