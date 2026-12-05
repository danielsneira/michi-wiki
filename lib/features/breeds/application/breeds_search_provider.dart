import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// Raw text typed into the search field.
class BreedsSearchQuery extends Notifier<String> {
  @override
  String build() => '';

  // Notifier API mandated by the plan; a setter is not available on Notifier.
  // ignore: use_setters_to_change_properties
  void set(String value) => state = value;
}

final breedsSearchQueryProvider = NotifierProvider<BreedsSearchQuery, String>(
  BreedsSearchQuery.new,
);

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.
final breedsSearchDebouncedProvider = StreamProvider<String>((ref) {
  final query = ref.watch(breedsSearchQueryProvider);
  final controller = StreamController<String>();
  final timer = Timer(AppDurations.searchDebounce, () => controller.add(query));
  ref.onDispose(() {
    timer.cancel();
    unawaited(controller.close());
  });
  return controller.stream;
});

/// Local filter by breed name only; `origin` and `temperament` are ignored.
final filteredBreedsProvider = Provider<AsyncValue<List<Breed>>>((ref) {
  final query =
      ref.watch(breedsSearchDebouncedProvider).value?.trim().toLowerCase() ??
      '';
  return ref.watch(breedsNotifierProvider).whenData((breeds) {
    if (query.isEmpty) return breeds;
    return breeds
        .where((b) => b.name.toLowerCase().contains(query))
        .toList(growable: false);
  });
});
