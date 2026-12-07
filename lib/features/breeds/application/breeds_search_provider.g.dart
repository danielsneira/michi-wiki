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

@ProviderFor(breedsSearchDebounced)
final breedsSearchDebouncedProvider = BreedsSearchDebouncedProvider._();

/// Hand-made debounce: each new raw query rebuilds the stream, and the
/// previous timer is cancelled on dispose, so only the last value is emitted.

final class BreedsSearchDebouncedProvider
    extends $FunctionalProvider<AsyncValue<String>, String, Stream<String>>
    with $FutureModifier<String>, $StreamProvider<String> {
  /// Hand-made debounce: each new raw query rebuilds the stream, and the
  /// previous timer is cancelled on dispose, so only the last value is emitted.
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

/// Local filter by breed name only; `origin` and `temperament` are ignored.

@ProviderFor(filteredBreeds)
final filteredBreedsProvider = FilteredBreedsProvider._();

/// Local filter by breed name only; `origin` and `temperament` are ignored.

final class FilteredBreedsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Breed>>,
          AsyncValue<List<Breed>>,
          AsyncValue<List<Breed>>
        >
    with $Provider<AsyncValue<List<Breed>>> {
  /// Local filter by breed name only; `origin` and `temperament` are ignored.
  FilteredBreedsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filteredBreedsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filteredBreedsHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<List<Breed>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<Breed>> create(Ref ref) {
    return filteredBreeds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<Breed>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<Breed>>>(value),
    );
  }
}

String _$filteredBreedsHash() => r'6baf2812ceb2cb39578b1f01c20a90e28b7452c1';
