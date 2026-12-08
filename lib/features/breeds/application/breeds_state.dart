import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';

part 'breeds_state.freezed.dart';

/// The single state of the catalog: the list, the search and pagination share it,
/// with the query as the only input that changes which read runs.
///
/// [isLoadingMore] and [loadMoreError] are explicit instead of coming from
/// `AsyncValue`, because a next page must **not** wipe the list off the screen: the
/// items stay readable, so a failure is a notice over them. [hasMore] never guesses:
/// the count comes from the server or the page came back short.
@freezed
abstract class BreedsState with _$BreedsState {
  const factory BreedsState({
    @Default(<Breed>[]) List<Breed> items,
    @Default(0) int page,
    @Default(true) bool hasMore,
    @Default(false) bool isLoadingMore,
    @Default('') String query,
    AppException? loadMoreError,
  }) = _BreedsState;
}
