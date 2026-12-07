import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_notifier.g.dart';

/// Automatic retries are off: a failure must reach the UI as `AsyncError`
/// (and a 429 must not be hammered); retry is manual via `invalidate`.
Duration? _noRetry(int retryCount, Object error) => null;

/// The single state machine of the catalog: the paginated list and the search
/// are the same state, with the query as its input.
///
/// `build()` is the first page (page `0`) of whatever the query asks for;
/// [loadMore] accumulates the next one without ever emptying the list, and
/// [refresh] drops the cache and starts over. The retry of a first load is
/// still `ref.invalidate(breedsNotifierProvider)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.
@Riverpod(keepAlive: true, retry: _noRetry, name: 'breedsNotifierProvider')
class BreedsNotifier extends _$BreedsNotifier {
  /// The count `/breeds` reported on the last read; `null` on the search, whose
  /// response carries no `pagination-count`. It is the only source of `hasMore`
  /// on the list, so no page ever compares itself with a guessed 107.
  int? _totalCount;

  @override
  Future<BreedsState> build() {
    // Watched, not read: a repository override (a test, a scope) has to rebuild
    // this state instead of leaving the previous one in place.
    ref.watch(breedsRepositoryProvider);
    // The stabilized query is the input of the state machine: a change rebuilds
    // this provider, which is what makes the list and the search one path.
    _totalCount = null;
    return _firstPage(ref.watch(breedsAppliedQueryProvider));
  }

  /// Appends the next page of the list on screen.
  ///
  /// It is a no-op while a page is in flight, when `hasMore` is false, or when
  /// the query changed after the page left: a page belongs to the list it was
  /// requested for. A failure keeps every item already on screen and exposes
  /// itself as [BreedsState.loadMoreError], so the screen paints a notice over
  /// the list instead of replacing it. The failure closes `hasMore`: scrolling
  /// is not a retry, and the way out is the pull gesture.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;
    final query = current.query;
    final nextPage = current.page + 1;
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final page = await _read(query: query, page: nextPage);
      final latest = state.value;
      // The query changed while the page was in flight: its items belong to a
      // list the user is no longer looking at.
      if (latest == null || latest.query != query) return;

      final items = [...latest.items, ...page.items];
      _totalCount = page.totalCount ?? _totalCount;
      state = AsyncData(
        latest.copyWith(
          items: items,
          page: nextPage,
          isLoadingMore: false,
          loadMoreError: null,
          hasMore: _hasMore(
            page: page,
            query: query,
            accumulated: items.length,
          ),
        ),
      );
    } on AppException catch (error) {
      final latest = state.value;
      if (latest == null || latest.query != query) return;
      // The items are still on screen, so the failure is data for a notice, not
      // a state that replaces them: a failed page never empties the list, and a
      // `429` has already opened the cooldown that the notice renders.
      state = AsyncData(
        latest.copyWith(
          isLoadingMore: false,
          hasMore: false,
          loadMoreError: error,
        ),
      );
    }
  }

  /// Pull to refresh: drops the cached pages and reads page `0` again for the
  /// query on screen.
  ///
  /// A gesture that lands while a request is in flight is ignored: the free
  /// plan answers `429` after ten requests per minute, so a second read is a
  /// request thrown away. `ref.invalidate` is not enough here — with a warm
  /// cache it would re-read the same page for an hour.
  Future<void> refresh() async {
    if (state.isLoading) return;
    final query = state.value?.query ?? '';
    ref.read(breedsRepositoryProvider).clearCache();
    _totalCount = null;
    state = const AsyncLoading<BreedsState>();
    state = await AsyncValue.guard(() => _firstPage(query));
  }

  /// Page `0` for [query], shaped as the state the UI renders.
  Future<BreedsState> _firstPage(String query) async {
    final page = await _read(query: query, page: 0);
    _totalCount = page.totalCount;
    return BreedsState(
      items: page.items,
      page: 0,
      hasMore: _hasMore(
        page: page,
        query: query,
        accumulated: page.items.length,
      ),
      query: query,
    );
  }

  /// One read of [page] for [query]: the catalog endpoint while the query is
  /// empty, the search endpoint otherwise. Every failure is an [AppException]
  /// by the time it leaves the repository, and a `429` opens the shared
  /// cooldown here so it fires from the list, the search and the pagination.
  Future<BreedsPage> _read({required String query, required int page}) async {
    final repository = ref.read(breedsRepositoryProvider);
    try {
      return query.isEmpty
          ? await repository.getPage(
              page: page,
              limit: ApiConstants.breedsPageSize,
            )
          : await repository.search(
              query: query,
              page: page,
              limit: ApiConstants.breedsPageSize,
            );
    } on AppException catch (error) {
      _openCooldownOnRateLimit(error);
      rethrow;
    }
  }

  /// Whether another page exists once [accumulated] items are on screen.
  ///
  /// `/breeds` sends `pagination-count`, so its end is `items.length <
  /// totalCount`; the search sends no such header (measured), so its end is a
  /// short page. Both compare against the limit **this app requested**: the
  /// server may answer a different `pagination-limit`, and that value says how
  /// many items came back, not how many were asked for.
  bool _hasMore({
    required BreedsPage page,
    required String query,
    required int accumulated,
  }) {
    final total = _totalCount;
    if (query.isEmpty && total != null) return accumulated < total;
    return page.items.length == ApiConstants.breedsPageSize;
  }

  /// A `429` opens the shared cooldown once; reaching `0` only enables the
  /// action, so nothing here retries on its own.
  void _openCooldownOnRateLimit(AppException error) {
    if (error is! ServerException) return;
    if (error.statusCode != ApiConstants.rateLimitStatus) return;
    ref.read(rateLimitCooldownProvider.notifier).start();
  }
}
