import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// Deterministic repository: fixed list, optional injected error.
class FakeBreedsRepository implements IBreedsRepository {
  FakeBreedsRepository({this.breeds = const [], this.error});

  final List<Breed> breeds;
  final AppException? error;
  int fetchCalls = 0;

  @override
  Future<List<Breed>> fetchBreeds() async {
    fetchCalls++;
    final failure = error;
    if (failure != null) throw failure;
    return breeds;
  }
}
