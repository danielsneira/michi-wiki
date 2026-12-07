// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breed_detail_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The breed behind `/breeds/:id`, read from the endpoint.
///
/// It is the confirmation the screen shows on top of the record the list already
/// loaded, and nothing else: the seed is a **screen** decision, because the seed
/// is a record the list holds and this provider only knows the endpoint. That is
/// why a failure is never swallowed here — it resolves as an error, which is how
/// the screen learns that the refresh it asked for did not land.
///
/// A `429` opens the shared cooldown before leaving: the penalty belongs to the
/// read that spent the request. Automatic retry is off for the same reason as in
/// the list, since Riverpod would retry a `429` the free plan cannot afford.

@ProviderFor(breedDetail)
final breedDetailProvider = BreedDetailFamily._();

/// The breed behind `/breeds/:id`, read from the endpoint.
///
/// It is the confirmation the screen shows on top of the record the list already
/// loaded, and nothing else: the seed is a **screen** decision, because the seed
/// is a record the list holds and this provider only knows the endpoint. That is
/// why a failure is never swallowed here — it resolves as an error, which is how
/// the screen learns that the refresh it asked for did not land.
///
/// A `429` opens the shared cooldown before leaving: the penalty belongs to the
/// read that spent the request. Automatic retry is off for the same reason as in
/// the list, since Riverpod would retry a `429` the free plan cannot afford.

final class BreedDetailProvider
    extends $FunctionalProvider<AsyncValue<Breed>, Breed, FutureOr<Breed>>
    with $FutureModifier<Breed>, $FutureProvider<Breed> {
  /// The breed behind `/breeds/:id`, read from the endpoint.
  ///
  /// It is the confirmation the screen shows on top of the record the list already
  /// loaded, and nothing else: the seed is a **screen** decision, because the seed
  /// is a record the list holds and this provider only knows the endpoint. That is
  /// why a failure is never swallowed here — it resolves as an error, which is how
  /// the screen learns that the refresh it asked for did not land.
  ///
  /// A `429` opens the shared cooldown before leaving: the penalty belongs to the
  /// read that spent the request. Automatic retry is off for the same reason as in
  /// the list, since Riverpod would retry a `429` the free plan cannot afford.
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

String _$breedDetailHash() => r'232ec87d0a6b6988334747a009745656c943f7a4';

/// The breed behind `/breeds/:id`, read from the endpoint.
///
/// It is the confirmation the screen shows on top of the record the list already
/// loaded, and nothing else: the seed is a **screen** decision, because the seed
/// is a record the list holds and this provider only knows the endpoint. That is
/// why a failure is never swallowed here — it resolves as an error, which is how
/// the screen learns that the refresh it asked for did not land.
///
/// A `429` opens the shared cooldown before leaving: the penalty belongs to the
/// read that spent the request. Automatic retry is off for the same reason as in
/// the list, since Riverpod would retry a `429` the free plan cannot afford.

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

  /// The breed behind `/breeds/:id`, read from the endpoint.
  ///
  /// It is the confirmation the screen shows on top of the record the list already
  /// loaded, and nothing else: the seed is a **screen** decision, because the seed
  /// is a record the list holds and this provider only knows the endpoint. That is
  /// why a failure is never swallowed here — it resolves as an error, which is how
  /// the screen learns that the refresh it asked for did not land.
  ///
  /// A `429` opens the shared cooldown before leaving: the penalty belongs to the
  /// read that spent the request. Automatic retry is off for the same reason as in
  /// the list, since Riverpod would retry a `429` the free plan cannot afford.

  BreedDetailProvider call(String id) =>
      BreedDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'breedDetailProvider';
}
