import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';

/// Contract seen by `application/` and `presentation/`: nothing above this line knows
/// a URL, `page` or `limit`.
///
/// The three reads live together on purpose — one reason to change, which data is
/// available — instead of two interfaces to inject.
abstract interface class IBreedsRepository {
  /// One page of the catalog. `page` is zero-based.
  Future<BreedsPage> getPage({required int page, required int limit});

  /// Server-side search; `query` is never empty.
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  });

  Future<Breed> getById(String id);

  /// Drops every cached page and detail, so a pull-to-refresh really leaves.
  void clearCache();
}
