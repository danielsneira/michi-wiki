import 'dart:async';

import 'package:michi_wiki/shared/utils/app_durations.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breeds_search_provider.g.dart';

/// The longest `q` `/v1/breeds/search` accepts; 31 characters is a `400`
/// (measured, `plans/api_reference.md` §6 quater).
const int breedsSearchQueryMaxLength = 30;

/// The text the search is really sent with.
///
/// The guard lives here, in `application/`, and not in the field: an empty box
/// would otherwise become a search without `q` — which the endpoint answers
/// with ten arbitrary breeds — and 31+ characters would become a `400`. A query
/// that is empty after trimming is the paginated list, and a longer one is
/// **cut** to the first [breedsSearchQueryMaxLength] characters instead of
/// rejected, because the field has no length limit of its own and a rejected
/// keystroke would look like a broken search.
///
/// The cut counts **code points**, not UTF-16 code units: cutting a surrogate
/// pair in half would leave a lone surrogate, which is not a character and
/// cannot match anything the endpoint holds.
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

  // Notifier API mandated by the plan; a setter is not available on Notifier.
  // ignore: use_setters_to_change_properties
  void set(String value) => state = value;
}

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.
///
/// The window is [AppDurations.searchDebounce], a single token: every emission
/// costs a request, so typing is free and searching is not.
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

/// The query the catalog state is built for: the input of the single state
/// machine that serves the list and the search alike.
///
/// Only a **stabilized** text is applied; until the window closes the state
/// keeps the page it already shows, so the app opens with `''` and typing does
/// not flicker the list. Applying the same value twice is a no-op — `''` when
/// the window closes on an untouched field is not a second request.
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
