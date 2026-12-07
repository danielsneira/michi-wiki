// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breed_detail_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The breed behind `/breeds/:id`: seeded with whatever the list already has,
/// then refreshed from the endpoint.
///
/// The seed is **read**, not watched: it is the record the user tapped, and
/// following the list would run this read again every time a page lands. The
/// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
/// data need: a search result is a complete record (`plans/api_reference.md`
/// §6 quater) and the seed reads the same items the search fills.
///
/// A failed read keeps the seeded breed, because it is exactly what the user
/// asked for when tapping the card; only an empty seed turns the failure into
/// the screen's error. A `429` opens the shared cooldown either way, so the
/// penalty also starts from this read and not only from the list.
///
/// Automatic retry is off for the same reason it is off in the list: Riverpod
/// would otherwise retry a `429` on its own, which is exactly what the free
/// plan's ten requests per minute cannot afford.

@ProviderFor(breedDetail)
final breedDetailProvider = BreedDetailFamily._();

/// The breed behind `/breeds/:id`: seeded with whatever the list already has,
/// then refreshed from the endpoint.
///
/// The seed is **read**, not watched: it is the record the user tapped, and
/// following the list would run this read again every time a page lands. The
/// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
/// data need: a search result is a complete record (`plans/api_reference.md`
/// §6 quater) and the seed reads the same items the search fills.
///
/// A failed read keeps the seeded breed, because it is exactly what the user
/// asked for when tapping the card; only an empty seed turns the failure into
/// the screen's error. A `429` opens the shared cooldown either way, so the
/// penalty also starts from this read and not only from the list.
///
/// Automatic retry is off for the same reason it is off in the list: Riverpod
/// would otherwise retry a `429` on its own, which is exactly what the free
/// plan's ten requests per minute cannot afford.

final class BreedDetailProvider
    extends $FunctionalProvider<AsyncValue<Breed>, Breed, FutureOr<Breed>>
    with $FutureModifier<Breed>, $FutureProvider<Breed> {
  /// The breed behind `/breeds/:id`: seeded with whatever the list already has,
  /// then refreshed from the endpoint.
  ///
  /// The seed is **read**, not watched: it is the record the user tapped, and
  /// following the list would run this read again every time a page lands. The
  /// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
  /// data need: a search result is a complete record (`plans/api_reference.md`
  /// §6 quater) and the seed reads the same items the search fills.
  ///
  /// A failed read keeps the seeded breed, because it is exactly what the user
  /// asked for when tapping the card; only an empty seed turns the failure into
  /// the screen's error. A `429` opens the shared cooldown either way, so the
  /// penalty also starts from this read and not only from the list.
  ///
  /// Automatic retry is off for the same reason it is off in the list: Riverpod
  /// would otherwise retry a `429` on its own, which is exactly what the free
  /// plan's ten requests per minute cannot afford.
  BreedDetailProvider._({
    required BreedDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'breedDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$breedDetailHash();

  @override
  String toString() {
    return r'breedDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Breed> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Breed> create(Ref ref) {
    final argument = this.argument as String;
    return breedDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BreedDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$breedDetailHash() => r'2eac0bf0ca7d5943478866df24a9579980bf750e';

/// The breed behind `/breeds/:id`: seeded with whatever the list already has,
/// then refreshed from the endpoint.
///
/// The seed is **read**, not watched: it is the record the user tapped, and
/// following the list would run this read again every time a page lands. The
/// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
/// data need: a search result is a complete record (`plans/api_reference.md`
/// §6 quater) and the seed reads the same items the search fills.
///
/// A failed read keeps the seeded breed, because it is exactly what the user
/// asked for when tapping the card; only an empty seed turns the failure into
/// the screen's error. A `429` opens the shared cooldown either way, so the
/// penalty also starts from this read and not only from the list.
///
/// Automatic retry is off for the same reason it is off in the list: Riverpod
/// would otherwise retry a `429` on its own, which is exactly what the free
/// plan's ten requests per minute cannot afford.

final class BreedDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Breed>, String> {
  BreedDetailFamily._()
    : super(
        retry: _noRetry,
        name: r'breedDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The breed behind `/breeds/:id`: seeded with whatever the list already has,
  /// then refreshed from the endpoint.
  ///
  /// The seed is **read**, not watched: it is the record the user tapped, and
  /// following the list would run this read again every time a page lands. The
  /// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
  /// data need: a search result is a complete record (`plans/api_reference.md`
  /// §6 quater) and the seed reads the same items the search fills.
  ///
  /// A failed read keeps the seeded breed, because it is exactly what the user
  /// asked for when tapping the card; only an empty seed turns the failure into
  /// the screen's error. A `429` opens the shared cooldown either way, so the
  /// penalty also starts from this read and not only from the list.
  ///
  /// Automatic retry is off for the same reason it is off in the list: Riverpod
  /// would otherwise retry a `429` on its own, which is exactly what the free
  /// plan's ten requests per minute cannot afford.

  BreedDetailProvider call(String id) =>
      BreedDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'breedDetailProvider';
}
