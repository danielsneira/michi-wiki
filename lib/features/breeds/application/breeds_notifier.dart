import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_notifier.g.dart';

/// Automatic retries are off: a failure must reach the UI as `AsyncError`
/// (and a 429 must not be hammered); retry is manual via `invalidate`.
Duration? _noRetry(int retryCount, Object error) => null;

/// The single load of the breed list. Retry is `ref.invalidate(...)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.
@Riverpod(keepAlive: true, retry: _noRetry, name: 'breedsNotifierProvider')
class BreedsNotifier extends _$BreedsNotifier {
  @override
  Future<List<Breed>> build() async {
    // PR-18 replaces this whole-list read with real pagination.
    final page = await ref
        .watch(breedsRepositoryProvider)
        .getPage(page: 0, limit: ApiConstants.maxBreedsLimit);
    return page.items;
  }
}
