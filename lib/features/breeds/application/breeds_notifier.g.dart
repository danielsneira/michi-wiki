// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breeds_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single load of the breed list. Retry is `ref.invalidate(...)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.

@ProviderFor(BreedsNotifier)
final breedsNotifierProvider = BreedsNotifierProvider._();

/// The single load of the breed list. Retry is `ref.invalidate(...)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.
final class BreedsNotifierProvider
    extends $AsyncNotifierProvider<BreedsNotifier, List<Breed>> {
  /// The single load of the breed list. Retry is `ref.invalidate(...)`.
  ///
  /// `name:` keeps the provider identifier the widgets and tests already read:
  /// the generator strips a trailing `Notifier` from the class name, which would
  /// otherwise publish this as `breedsProvider`.
  BreedsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'breedsNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$breedsNotifierHash();

  @$internal
  @override
  BreedsNotifier create() => BreedsNotifier();
}

String _$breedsNotifierHash() => r'fc22cc57c40d95f39b6a8e45b2360e8f23c7537b';

/// The single load of the breed list. Retry is `ref.invalidate(...)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.

abstract class _$BreedsNotifier extends $AsyncNotifier<List<Breed>> {
  FutureOr<List<Breed>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Breed>>, List<Breed>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Breed>>, List<Breed>>,
              AsyncValue<List<Breed>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
