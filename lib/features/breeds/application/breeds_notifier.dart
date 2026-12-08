import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_notifier.g.dart';

/// Retries off: a `429` must not be hammered, and a failure must reach the UI as
/// `AsyncError`.
Duration? _noRetry(int retryCount, Object error) => null;

/// `name:` keeps the identifier widgets already read: the generator strips a
/// trailing `Notifier` and would publish this as `breedsProvider`.
@Riverpod(keepAlive: true, retry: _noRetry, name: 'breedsNotifierProvider')
class BreedsNotifier extends _$BreedsNotifier {
  /// `null` on the search: its response carries no `pagination-count`.
  int? _totalCount;

  /// Bumped when the list starts over, so a read that left before it drops its
  /// stale result.
  int _generation = 0;

  @override
  Future<BreedsState> build() {
    // Watched, not read: a repository override must rebuild this state.
    ref.watch(breedsRepositoryProvider);
    _totalCount = null;
    _generation++;
    return _firstPage(ref.watch(breedsAppliedQueryProvider));
  }

  /// A failure keeps every item on screen and closes `hasMore`: scrolling is not
  /// a retry.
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
      state = AsyncData(
        latest.copyWith(
          isLoadingMore: false,
          hasMore: false,
          loadMoreError: error,
        ),
      );
    }
  }

  /// Ignored while a request is in flight; `ref.invalidate` alone would re-read
  /// the warm cache for an hour.
  Future<void> refresh() async {
    if (state.isLoading) return;
    final current = state.value;
    if (current != null && current.isLoadingMore) {
      // The page in flight is dropped, not flushed: page 0 stays whole.
      _generation++;
      return;
    }
    final query = current?.query ?? '';
    final generation = ++_generation;
    ref.read(breedsRepositoryProvider).clearCache();
    _totalCount = null;
    state = const AsyncLoading<BreedsState>();
    final refreshed = await AsyncValue.guard(() => _firstPage(query));
    if (generation != _generation) return;
    state = refreshed;
  }

  /// Clears the in-flight flag of a dropped read so the scroll can ask again;
  /// skipped while a build owns the flag.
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

  /// A `429` opens the shared cooldown here, so it fires from the list, the search
  /// and the pagination alike.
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

  /// The measured end of each read: `/breeds` sends `pagination-count`, the search
  /// sends no such header. Compare against the limit **this app requested**, never
  /// the `pagination-limit` the server reports.
  bool _hasMore({
    required BreedsPage page,
    required String query,
    required int accumulated,
  }) {
    final total = _totalCount;
    if (query.isEmpty && total != null) return accumulated < total;
    return page.items.length == ApiConstants.breedsPageSize;
  }

  void _openCooldownOnRateLimit(AppException error) {
    if (error is! ServerException) return;
    if (error.statusCode != ApiConstants.rateLimitStatus) return;
    ref.read(rateLimitCooldownProvider.notifier).start();
  }
}
