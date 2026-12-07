import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';

part 'breeds_state.freezed.dart';

/// The single state of the catalog: the list, the search and pagination share
/// it, with the query as the only input that changes which read runs.
///
/// [isLoadingMore] is explicit instead of derived from `AsyncLoading` because a
/// next page must **not** wipe the list off the screen: `AsyncValue` describes
/// the first load and its failures, this state describes the accumulation.
///
/// [loadMoreError] is the failure of the page that did not land. It lives here,
/// not in an `AsyncError`, for the same reason: the items are still readable, so
/// the failure is a notice over them instead of a state that replaces them.
///
/// [hasMore] is computed from the counts the server reported — `items.length <
/// totalCount` on `/breeds`, a full page on the search, which sends no
/// `pagination-count` — and never from the 107 the catalog happens to have.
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
