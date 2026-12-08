import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';

part 'breeds_state.freezed.dart';

/// [isLoadingMore] and [loadMoreError] are explicit instead of coming from `AsyncValue`,
/// because a next page must **not** wipe the list off the screen: the items stay
/// readable, so a failure is a notice over them.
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
