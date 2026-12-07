import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';

import 'fake_breeds_repository.dart';

/// [BreedsApi] stand-in: no key check, no network, one counter and the last
/// request per read so a delegation test can assert the arguments untouched.
class FakeBreedsApi implements BreedsApi {
  FakeBreedsApi({this.breeds = const [], this.error});

  final List<Breed> breeds;
  final AppException? error;

  int pageCalls = 0;
  int searchCalls = 0;
  int byIdCalls = 0;
  ({int page, int limit})? lastPageRequest;
  ({String query, int page, int limit})? lastSearchRequest;
  String? lastId;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    lastPageRequest = (page: page, limit: limit);
    _throwIfAny();
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchCalls++;
    lastSearchRequest = (query: query, page: page, limit: limit);
    _throwIfAny();
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<Breed> fetchById(String id) async {
    byIdCalls++;
    lastId = id;
    _throwIfAny();
    return breeds.firstWhere((breed) => breed.id == id);
  }

  void _throwIfAny() {
    final failure = error;
    if (failure != null) throw failure;
  }
}
