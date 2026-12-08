import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/time/clock.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// Never caches a search — every `q` is unique, so a map keyed by free text grows
/// without a ceiling — and never a failure, so `Retry` after a `429` really leaves
/// for the network.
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

  /// Refreshing over a warm cache would otherwise be a silent no-op for an hour.
  @override
  void clearCache() {
    _pages.clear();
    _breeds.clear();
  }

  /// An expired entry is dropped on the way out, so it is neither served nor kept.
  T? _fresh<T, K>(Map<K, _Entry<T>> store, K key) {
    final entry = store[key];
    if (entry == null) return null;
    if (_clock().difference(entry.storedAt) < _ttl) return entry.value;
    store.remove(key);
    return null;
  }
}

final class _Entry<T> {
  const _Entry(this.value, this.storedAt);

  final T value;
  final DateTime storedAt;
}
