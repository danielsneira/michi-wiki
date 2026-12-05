import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';

/// [BreedsApi] stand-in: no key check, no network.
class FakeBreedsApi implements BreedsApi {
  FakeBreedsApi({this.breeds = const [], this.error});

  final List<Breed> breeds;
  final AppException? error;

  @override
  Future<List<Breed>> fetchBreeds() async {
    final failure = error;
    if (failure != null) throw failure;
    return breeds;
  }

  // Unused members of the concrete class.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
