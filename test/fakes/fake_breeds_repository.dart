import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// A page that carries [breeds] whole: for stand-ins that do not paginate.
BreedsPage pageOf(List<Breed> breeds, {int page = 0, int limit = 1000}) =>
    BreedsPage(
      items: breeds,
      page: page,
      limit: limit,
      totalCount: breeds.length,
    );

/// Answers every member a test does not observe, so each stand-in only writes
/// the one call it is about.
abstract class BreedsRepositoryStub implements IBreedsRepository {
  const BreedsRepositoryStub();

  /// The breeds this stand-in serves.
  List<Breed> get servedBreeds => const [];

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async =>
      pageOf(servedBreeds, page: page, limit: limit);

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => getPage(page: page, limit: limit);

  @override
  Future<Breed> getById(String id) async {
    for (final breed in servedBreeds) {
      if (breed.id == id) return breed;
    }
    throw const ServerException(404);
  }

  @override
  void clearCache() {}
}

/// Deterministic repository: fixed list, optional injected error, and one
/// counter per read, so a test can prove which read was called.
class FakeBreedsRepository extends BreedsRepositoryStub {
  FakeBreedsRepository({this.breeds = const [], this.error});

  /// Mutable on purpose: a cache test can swap the answer of a second call.
  List<Breed> breeds;

  /// Mutable on purpose: a test clears it to prove a failure is not cached.
  AppException? error;

  int pageCalls = 0;
  int searchCalls = 0;
  int byIdCalls = 0;
  int clearCalls = 0;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    return pageOf(await _answer(), page: page, limit: limit);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchCalls++;
    return pageOf(await _answer(), page: page, limit: limit);
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    await _answer();
    return servedBreeds.firstWhere((breed) => breed.id == id);
  }

  @override
  void clearCache() => clearCalls++;

  Future<List<Breed>> _answer() async {
    final failure = error;
    if (failure != null) throw failure;
    return breeds;
  }
}
