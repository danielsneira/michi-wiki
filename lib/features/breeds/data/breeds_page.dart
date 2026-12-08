import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:michi_wiki/core/models/breed.dart';

part 'breeds_page.freezed.dart';

/// One read of the catalog: the breeds plus the counts the server reported.
///
/// It lives in `data/` because it is the shape the repository hands upward, and
/// `breeds_api.dart` returns it — the single documented exception to "`core/` never
/// imports a feature".
///
/// [totalCount] comes from `pagination-count` and is `null` when the response does not
/// carry it: the measured behaviour of the search. With an unknown count the end of the
/// list is a page that came back short, never a guess.
@freezed
abstract class BreedsPage with _$BreedsPage {
  const factory BreedsPage({
    required List<Breed> items,
    required int page,
    required int limit,
    int? totalCount,
  }) = _BreedsPage;
}
