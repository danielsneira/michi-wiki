import 'package:michi_wiki/core/models/breed.dart';

/// Contract seen by `application/` and `presentation/`.
abstract interface class IBreedsRepository {
  Future<List<Breed>> fetchBreeds();
}
