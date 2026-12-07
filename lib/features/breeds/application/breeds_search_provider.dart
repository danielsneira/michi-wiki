import 'dart:async';

import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_search_provider.g.dart';

/// Raw text typed into the search field.
@Riverpod(keepAlive: true)
class BreedsSearchQuery extends _$BreedsSearchQuery {
  @override
  String build() => '';

  // Notifier API mandated by the plan; a setter is not available on Notifier.
  // ignore: use_setters_to_change_properties
  void set(String value) => state = value;
}

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.
@Riverpod(keepAlive: true)
Stream<String> breedsSearchDebounced(Ref ref) {
  final query = ref.watch(breedsSearchQueryProvider);
  final controller = StreamController<String>();
  final timer = Timer(AppDurations.searchDebounce, () => controller.add(query));
  ref.onDispose(() {
    timer.cancel();
    unawaited(controller.close());
  });
  return controller.stream;
}

/// Local filter by breed name only; `origin` and `temperament` are ignored.
@Riverpod(keepAlive: true)
AsyncValue<List<Breed>> filteredBreeds(Ref ref) {
  final query =
      ref.watch(breedsSearchDebouncedProvider).value?.trim().toLowerCase() ??
      '';
  return ref.watch(breedsNotifierProvider).whenData((breeds) {
    if (query.isEmpty) return breeds;
    return breeds
        .where((b) => b.name.toLowerCase().contains(query))
        .toList(growable: false);
  });
}
