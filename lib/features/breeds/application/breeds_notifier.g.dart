// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'breeds_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single state machine of the catalog: the paginated list and the search
/// are the same state, with the query as its input.
///
/// `build()` is the first page (page `0`) of whatever the query asks for;
/// [loadMore] accumulates the next one without ever emptying the list, and
/// [refresh] drops the cache and starts over. The retry of a first load is
/// still `ref.invalidate(breedsNotifierProvider)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.

@ProviderFor(BreedsNotifier)
final breedsNotifierProvider = BreedsNotifierProvider._();

/// The single state machine of the catalog: the paginated list and the search
/// are the same state, with the query as its input.
///
/// `build()` is the first page (page `0`) of whatever the query asks for;
/// [loadMore] accumulates the next one without ever emptying the list, and
/// [refresh] drops the cache and starts over. The retry of a first load is
/// still `ref.invalidate(breedsNotifierProvider)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.
final class BreedsNotifierProvider
    extends $AsyncNotifierProvider<BreedsNotifier, BreedsState> {
  /// The single state machine of the catalog: the paginated list and the search
  /// are the same state, with the query as its input.
  ///
  /// `build()` is the first page (page `0`) of whatever the query asks for;
  /// [loadMore] accumulates the next one without ever emptying the list, and
  /// [refresh] drops the cache and starts over. The retry of a first load is
  /// still `ref.invalidate(breedsNotifierProvider)`.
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

String _$breedsNotifierHash() => r'e1995c61e5aaac70ce96586c5c67ddaaad127933';

/// The single state machine of the catalog: the paginated list and the search
/// are the same state, with the query as its input.
///
/// `build()` is the first page (page `0`) of whatever the query asks for;
/// [loadMore] accumulates the next one without ever emptying the list, and
/// [refresh] drops the cache and starts over. The retry of a first load is
/// still `ref.invalidate(breedsNotifierProvider)`.
///
/// `name:` keeps the provider identifier the widgets and tests already read:
/// the generator strips a trailing `Notifier` from the class name, which would
/// otherwise publish this as `breedsProvider`.

abstract class _$BreedsNotifier extends $AsyncNotifier<BreedsState> {
  FutureOr<BreedsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<BreedsState>, BreedsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BreedsState>, BreedsState>,
              AsyncValue<BreedsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
