// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breeds_search_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Raw text typed into the search field.

@ProviderFor(BreedsSearchQuery)
final breedsSearchQueryProvider = BreedsSearchQueryProvider._();

/// Raw text typed into the search field.
final class BreedsSearchQueryProvider
    extends $NotifierProvider<BreedsSearchQuery, String> {
  /// Raw text typed into the search field.
  BreedsSearchQueryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'breedsSearchQueryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsSearchQueryHash();

  @$internal
  @override
  BreedsSearchQuery create() => BreedsSearchQuery();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$breedsSearchQueryHash() => r'34913329602f0d20fd55b76dee720a6c661aa11a';

/// Raw text typed into the search field.

abstract class _$BreedsSearchQuery extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.
///
/// The window is [AppDurations.searchDebounce], a single token: every emission
/// costs a request, so typing is free and searching is not.

@ProviderFor(breedsSearchDebounced)
final breedsSearchDebouncedProvider = BreedsSearchDebouncedProvider._();

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.
///
/// The window is [AppDurations.searchDebounce], a single token: every emission
/// costs a request, so typing is free and searching is not.

final class BreedsSearchDebouncedProvider
    extends $FunctionalProvider<AsyncValue<String>, String, Stream<String>>
    with $FutureModifier<String>, $StreamProvider<String> {
  /// Hand-made debounce: each new raw query rebuilds the stream, and the
  /// previous timer is cancelled on dispose, so only the last value is emitted.
  ///
  /// The window is [AppDurations.searchDebounce], a single token: every emission
  /// costs a request, so typing is free and searching is not.
  BreedsSearchDebouncedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'breedsSearchDebouncedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsSearchDebouncedHash();

  @$internal
  @override
  $StreamProviderElement<String> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<String> create(Ref ref) {
    return breedsSearchDebounced(ref);
  }
}

String _$breedsSearchDebouncedHash() =>
    r'31d7f18c8c4eec932eec411e5b2df19e3774c4c2';

/// The query the catalog state is built for: the input of the single state
/// machine that serves the list and the search alike.
///
/// Only a **stabilized** text is applied; until the window closes the state
/// keeps the page it already shows, so the app opens with `''` and typing does
/// not flicker the list. Applying the same value twice is a no-op — `''` when
/// the window closes on an untouched field is not a second request.

@ProviderFor(BreedsAppliedQuery)
final breedsAppliedQueryProvider = BreedsAppliedQueryProvider._();

/// The query the catalog state is built for: the input of the single state
/// machine that serves the list and the search alike.
///
/// Only a **stabilized** text is applied; until the window closes the state
/// keeps the page it already shows, so the app opens with `''` and typing does
/// not flicker the list. Applying the same value twice is a no-op — `''` when
/// the window closes on an untouched field is not a second request.
final class BreedsAppliedQueryProvider
    extends $NotifierProvider<BreedsAppliedQuery, String> {
  /// The query the catalog state is built for: the input of the single state
  /// machine that serves the list and the search alike.
  ///
  /// Only a **stabilized** text is applied; until the window closes the state
  /// keeps the page it already shows, so the app opens with `''` and typing does
  /// not flicker the list. Applying the same value twice is a no-op — `''` when
  /// the window closes on an untouched field is not a second request.
  BreedsAppliedQueryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'breedsAppliedQueryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsAppliedQueryHash();

  @$internal
  @override
  BreedsAppliedQuery create() => BreedsAppliedQuery();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$breedsAppliedQueryHash() =>
    r'd6e5326cf8ec1aa80a8b3d6644c90723946d7649';

/// The query the catalog state is built for: the input of the single state
/// machine that serves the list and the search alike.
///
/// Only a **stabilized** text is applied; until the window closes the state
/// keeps the page it already shows, so the app opens with `''` and typing does
/// not flicker the list. Applying the same value twice is a no-op — `''` when
/// the window closes on an untouched field is not a second request.

abstract class _$BreedsAppliedQuery extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
