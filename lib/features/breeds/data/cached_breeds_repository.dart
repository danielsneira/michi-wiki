import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/time/clock.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// The 1 h in-memory cache, as a decorator in front of the remote repository.
///
/// **What it caches:** catalog pages, keyed by `(page, limit)`, and details,
/// keyed by `id`. **What it never caches:** searches — every `q` is unique, so
/// a map keyed by free text grows without a ceiling — and failures: only a
/// successful answer is stored, so `Reintentar` after a `429` or a
/// `NetworkException` really leaves for the network.
///
/// The clock arrives by constructor ([Clock]), so the TTL boundary is a test
/// that moves time, not one that sleeps, and this class never reads
/// `DateTime.now()` on its own.
class CachedBreedsRepository implements IBreedsRepository {
  CachedBreedsRepository(
    this._inner, {
    required this._clock,
    required this._ttl,
  });

  final IBreedsRepository _inner;
  final Clock _clock;
  final Duration _ttl;

  final Map<(int, int), _Entry<BreedsPage>> _pages = {};
  final Map<String, _Entry<Breed>> _breeds = {};

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    final key = (page, limit);
    final cached = _fresh(_pages, key);
    if (cached != null) return cached;

    final answer = await _inner.getPage(page: page, limit: limit);
    _pages[key] = _Entry(answer, _clock());
    return answer;
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => _inner.search(query: query, page: page, limit: limit);

  @override
  Future<Breed> getById(String id) async {
    final cached = _fresh(_breeds, id);
    if (cached != null) return cached;

    final answer = await _inner.getById(id);
    _breeds[id] = _Entry(answer, _clock());
    return answer;
  }

  /// Drops everything. Pull-to-refresh depends on this: refreshing with a warm
  /// cache would otherwise be a silent no-op for an hour.
  @override
  void clearCache() {
    _pages.clear();
    _breeds.clear();
  }

  /// The stored value while it is inside the window, otherwise `null`.
  ///
  /// An expired entry is dropped on the way out, so the cache neither serves nor
  /// keeps a value past [_ttl] from its write.
  T? _fresh<T, K>(Map<K, _Entry<T>> store, K key) {
    final entry = store[key];
    if (entry == null) return null;
    if (_clock().difference(entry.storedAt) < _ttl) return entry.value;
    store.remove(key);
    return null;
  }
}

/// A cached value and the instant it was written.
final class _Entry<T> {
  const _Entry(this.value, this.storedAt);

  final T value;
  final DateTime storedAt;
}
