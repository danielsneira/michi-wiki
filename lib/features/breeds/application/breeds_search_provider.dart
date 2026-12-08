import 'dart:async';

import 'package:michi_wiki/shared/utils/app_durations.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_search_provider.g.dart';

/// The longest `q` the search accepts; 31 characters is a `400` (measured).
const int breedsSearchQueryMaxLength = 30;

/// The guard lives here, not in the field: an empty box would become a search
/// without `q` — answered with ten arbitrary breeds — and 31+ characters a `400`.
/// Cut rather than rejected, by code point, so a keystroke never looks broken and
/// half a surrogate pair never reaches the API.
String normalizeBreedsQuery(String raw) {
  final trimmed = raw.trim();
  final runes = trimmed.runes;
  if (runes.length <= breedsSearchQueryMaxLength) return trimmed;
  return String.fromCharCodes(runes.take(breedsSearchQueryMaxLength));
}

/// Raw text typed into the search field.
@Riverpod(keepAlive: true)
class BreedsSearchQuery extends _$BreedsSearchQuery {
  @override
  String build() => '';

  // A setter is not available on Notifier.
  // ignore: use_setters_to_change_properties
  void set(String value) => state = value;
}

/// Each new raw query cancels the previous timer on dispose, so only the last value is
/// emitted: typing is free, and every emission costs a request.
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

/// Only a **stabilized** text is applied, so the app opens with `''` and typing does
/// not flicker the list.
@Riverpod(keepAlive: true)
class BreedsAppliedQuery extends _$BreedsAppliedQuery {
  @override
  String build() {
    ref.listen(breedsSearchDebouncedProvider, (previous, next) {
      final stabilized = next.value;
      if (stabilized == null) return;
      state = normalizeBreedsQuery(stabilized);
    });
    return '';
  }
}
