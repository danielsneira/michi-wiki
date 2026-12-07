import 'dart:math' as math;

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
///
/// Its `search` mimics the measured endpoint: a case-insensitive substring
/// match on the breed name, sliced by `page`/`limit`. No test therefore depends
/// on the app filtering anything in memory.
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

  /// The query of the last `search`, so a test can prove what left.
  String? lastSearchQuery;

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
    lastSearchQuery = query;
    final all = await _answer();
    final needle = query.toLowerCase();
    return pageOf(
      [
        for (final breed in all)
          if (breed.name.toLowerCase().contains(needle)) breed,
      ],
      page: page,
      limit: limit,
    );
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    await _answer();
    for (final breed in servedBreeds) {
      if (breed.id == id) return breed;
    }
    // The endpoint answers an unknown id with `404 Breed not found`.
    throw const ServerException(404);
  }

  @override
  void clearCache() => clearCalls++;

  Future<List<Breed>> _answer() async {
    final failure = error;
    if (failure != null) throw failure;
    return breeds;
  }
}

/// A repository that really paginates, with the measured `/breeds` semantics:
/// `page` is zero-based, a page past the end is an empty page, and
/// `pagination-count` reports the whole catalog. Every request is recorded, so
/// a test can assert exactly how many requests an action spent and which
/// `page`/`limit`/`q` left.
///
/// [reportedLimit] exists for the one rule that cannot be proven otherwise: the
/// server may answer a `pagination-limit` different from the limit requested,
/// and `hasMore` must not be computed from it.
final class PagedBreedsRepository extends BreedsRepositoryStub {
  PagedBreedsRepository(
    this.breeds, {
    List<Breed>? searchResults,
    this.error,
    this.reportedLimit,
    this.totalCount,
    this.filterSearchResults = true,
    this.byIdAnswers = const {},
    this.byIdError,
  }) : searchResults = searchResults ?? breeds;

  /// The catalog `/breeds` serves.
  final List<Breed> breeds;

  /// What the search endpoint answers, before the name match.
  final List<Breed> searchResults;

  /// Fails every read while set. Mutable on purpose: a test fails the page
  /// after the one that already succeeded.
  AppException? error;

  /// The `pagination-limit` each page reports; `null` echoes the request.
  final int? reportedLimit;

  /// The `pagination-count` each page reports; `null` reports the catalog size.
  final int? totalCount;

  /// Whether `search` applies the measured name match. Off, it answers
  /// [searchResults] whole, which is how a test proves the app renders what the
  /// server sent instead of filtering it again in memory.
  final bool filterSearchResults;

  final List<({int page, int limit})> pageRequests = [];
  final List<({String query, int page, int limit})> searchRequests = [];

  /// What `getById` answers for an id, ahead of the catalog record: a test can
  /// prove the endpoint refresh wins over the seed the list already showed.
  final Map<String, Breed> byIdAnswers;

  /// Fails every `getById` while set, with the catalog still intact: the read a
  /// detail screen refreshes with can fail on its own.
  AppException? byIdError;

  int byIdCalls = 0;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageRequests.add((page: page, limit: limit));
    _throwIfAny();
    return _slice(breeds, page: page, limit: limit, withCount: true);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchRequests.add((query: query, page: page, limit: limit));
    _throwIfAny();
    final needle = query.toLowerCase();
    return _slice(
      [
        for (final breed in searchResults)
          if (!filterSearchResults || breed.name.toLowerCase().contains(needle))
            breed,
      ],
      page: page,
      limit: limit,
      withCount: false,
    );
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    _throwIfAny();
    final failure = byIdError;
    if (failure != null) throw failure;
    final answer = byIdAnswers[id];
    if (answer != null) return answer;
    for (final breed in breeds) {
      if (breed.id == id) return breed;
    }
    throw const ServerException(404);
  }

  void _throwIfAny() {
    final failure = error;
    if (failure != null) throw failure;
  }

  /// One page of [all].
  ///
  /// The search reports no `pagination-count` because the endpoint sends none
  /// (measured), which is exactly the degradation `hasMore` must survive.
  BreedsPage _slice(
    List<Breed> all, {
    required int page,
    required int limit,
    required bool withCount,
  }) {
    final start = page * limit;
    return BreedsPage(
      items: start >= all.length
          ? const <Breed>[]
          : all.sublist(start, math.min(start + limit, all.length)),
      page: page,
      limit: reportedLimit ?? limit,
      totalCount: withCount ? totalCount ?? all.length : null,
    );
  }
}
