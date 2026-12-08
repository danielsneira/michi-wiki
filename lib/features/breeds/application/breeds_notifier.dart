import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_notifier.g.dart';

/// Automatic retries are off: a failure must reach the UI as `AsyncError`, and a
/// 429 must not be hammered. Retry is manual, via `invalidate`.
Duration? _noRetry(int retryCount, Object error) => null;

/// The single state machine of the catalog: the paginated list and the search are
/// the same state, with the query as its input.
///
/// `name:` keeps the identifier widgets already read: the generator strips a
/// trailing `Notifier` and would publish this as `breedsProvider`.
@Riverpod(keepAlive: true, retry: _noRetry, name: 'breedsNotifierProvider')
class BreedsNotifier extends _$BreedsNotifier {
  /// The count `/breeds` reported; `null` on the search, whose response carries
  /// no `pagination-count`. It is the only source of `hasMore` on the list.
  int? _totalCount;

  /// Bumped whenever the list starts over (a rebuild or a refresh), so a read that
  /// left before it can tell its result is stale and drop it instead of landing on
  /// a state it never asked for.
  int _generation = 0;

  @override
  Future<BreedsState> build() {
    // Watched, not read: a repository override (a test, a scope) has to rebuild
    // this state instead of leaving the previous one in place.
    ref.watch(breedsRepositoryProvider);
    _totalCount = null;
    _generation++;
    return _firstPage(ref.watch(breedsAppliedQueryProvider));
  }

  /// Appends the next page. A no-op while a page is in flight, when `hasMore` is
  /// false, or when the list restarted (a new query, a refresh) after it left.
  ///
  /// A failure keeps every item on screen and exposes itself as
  /// [BreedsState.loadMoreError]; it also closes `hasMore`, because scrolling is
  /// not a retry.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;
    final query = current.query;
    final nextPage = current.page + 1;
    final generation = _generation;
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final page = await _read(query: query, page: nextPage);
      final latest = state.value;
      if (latest == null || latest.query != query) return;
      if (generation != _generation) return _dropStaleRead();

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
      if (generation != _generation) return _dropStaleRead();
      // The items are still on screen, so the failure is data for a notice, not a
      // state that replaces them.
      state = AsyncData(
        latest.copyWith(
          isLoadingMore: false,
          hasMore: false,
          loadMoreError: error,
        ),
      );
    }
  }

  /// Pull to refresh: drops the cached pages and reads page `0` again.
  ///
  /// Ignored while a request is in flight (the free plan allows ten per minute),
  /// and `ref.invalidate` alone would re-read the warm cache for an hour. A next
  /// page already in flight is dropped rather than flushed: the gesture spends no
  /// request, and the scroll reads that page again once it lands.
  Future<void> refresh() async {
    if (state.isLoading) return;
    final current = state.value;
    if (current != null && current.isLoadingMore) {
      // The page in flight belongs to the list this gesture restarts: dropping
      // it keeps page 0 whole instead of appending a page read before it.
      _generation++;
      return;
    }
    final query = current?.query ?? '';
    final generation = ++_generation;
    ref.read(breedsRepositoryProvider).clearCache();
    _totalCount = null;
    state = const AsyncLoading<BreedsState>();
    final refreshed = await AsyncValue.guard(() => _firstPage(query));
    // A query applied while the read was in flight already owns the state.
    if (generation != _generation) return;
    state = refreshed;
  }

  /// Drops the flag of a read whose result is going nowhere, so the scroll can ask
  /// for that page again. Skipped while a newer build is loading, because that
  /// state owns the flag.
  void _dropStaleRead() {
    final latest = state.value;
    if (latest == null || !latest.isLoadingMore || state.isLoading) return;
    state = AsyncData(latest.copyWith(isLoadingMore: false));
  }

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

  /// One read of [page] for [query]: `/breeds` while the query is empty, the search
  /// endpoint otherwise. A `429` opens the shared cooldown here, so it fires from
  /// the list, the search and the pagination alike.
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

  /// `/breeds` sends `pagination-count`, so its end is `items.length < totalCount`;
  /// the search sends no such header, so its end is a short page. Both compare
  /// against the limit **this app requested**, not the `pagination-limit` the server
  /// reports.
  bool _hasMore({
    required BreedsPage page,
    required String query,
    required int accumulated,
  }) {
    final total = _totalCount;
    if (query.isEmpty && total != null) return accumulated < total;
    return page.items.length == ApiConstants.breedsPageSize;
  }

  /// A `429` opens the shared cooldown once; reaching `0` only re-enables the
  /// action, so nothing here retries on its own.
  void _openCooldownOnRateLimit(AppException error) {
    if (error is! ServerException) return;
    if (error.statusCode != ApiConstants.rateLimitStatus) return;
    ref.read(rateLimitCooldownProvider.notifier).start();
  }
}
