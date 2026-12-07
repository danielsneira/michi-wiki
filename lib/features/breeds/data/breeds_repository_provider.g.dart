// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breeds_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `keepAlive` reproduces the manual `Provider` this replaced: the API object is
/// a pass-through over the shared client and holds no per-screen state.

@ProviderFor(breedsApi)
final breedsApiProvider = BreedsApiProvider._();

/// `keepAlive` reproduces the manual `Provider` this replaced: the API object is
/// a pass-through over the shared client and holds no per-screen state.

final class BreedsApiProvider
    extends $FunctionalProvider<BreedsApi, BreedsApi, BreedsApi>
    with $Provider<BreedsApi> {
  /// `keepAlive` reproduces the manual `Provider` this replaced: the API object is
  /// a pass-through over the shared client and holds no per-screen state.
  BreedsApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'breedsApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsApiHash();

  @$internal
  @override
  $ProviderElement<BreedsApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BreedsApi create(Ref ref) {
    return breedsApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BreedsApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BreedsApi>(value),
    );
  }
}

String _$breedsApiHash() => r'9d1363184264190657826546d77c650c3ca0392b';

/// The repository the UI reads: the remote one behind the 1 h cache.
///
/// Not autoDispose: the cache and the connection pool outlive rebuilds, and a
/// rebuilt cache would spend requests the free plan does not have. The clock
/// comes from [clockProvider], so the decorator stays free of `DateTime.now()`.

@ProviderFor(breedsRepository)
final breedsRepositoryProvider = BreedsRepositoryProvider._();

/// The repository the UI reads: the remote one behind the 1 h cache.
///
/// Not autoDispose: the cache and the connection pool outlive rebuilds, and a
/// rebuilt cache would spend requests the free plan does not have. The clock
/// comes from [clockProvider], so the decorator stays free of `DateTime.now()`.

final class BreedsRepositoryProvider
    extends
        $FunctionalProvider<
          IBreedsRepository,
          IBreedsRepository,
          IBreedsRepository
        >
    with $Provider<IBreedsRepository> {
  /// The repository the UI reads: the remote one behind the 1 h cache.
  ///
  /// Not autoDispose: the cache and the connection pool outlive rebuilds, and a
  /// rebuilt cache would spend requests the free plan does not have. The clock
  /// comes from [clockProvider], so the decorator stays free of `DateTime.now()`.
  BreedsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'breedsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsRepositoryHash();

  @$internal
  @override
  $ProviderElement<IBreedsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IBreedsRepository create(Ref ref) {
    return breedsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IBreedsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IBreedsRepository>(value),
    );
  }
}

String _$breedsRepositoryHash() => r'93628296581f7ea27bef028154e8aefafcf6e5bf';
