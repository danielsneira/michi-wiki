// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'power_save_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The wrapper itself, injected so tests replace it with a hand-written fake.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the wrapper holds
/// no state and must not be rebuilt by a listener that comes and goes.

@ProviderFor(powerSaveService)
final powerSaveServiceProvider = PowerSaveServiceProvider._();

/// The wrapper itself, injected so tests replace it with a hand-written fake.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the wrapper holds
/// no state and must not be rebuilt by a listener that comes and goes.

final class PowerSaveServiceProvider
    extends
        $FunctionalProvider<
          PowerSaveService,
          PowerSaveService,
          PowerSaveService
        >
    with $Provider<PowerSaveService> {
  /// The wrapper itself, injected so tests replace it with a hand-written fake.
  ///
  /// `keepAlive` reproduces the manual `Provider` this replaced: the wrapper holds
  /// no state and must not be rebuilt by a listener that comes and goes.
  PowerSaveServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'powerSaveServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$powerSaveServiceHash();

  @$internal
  @override
  $ProviderElement<PowerSaveService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PowerSaveService create(Ref ref) {
    return powerSaveService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PowerSaveService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PowerSaveService>(value),
    );
  }
}

String _$powerSaveServiceHash() => r'ed60c039af14bd57aff42376b817ee642fab17cf';

/// The resolved power-save state the UI watches.
///
/// Deliberately kept alive: the answer is device-wide and cheap, and a grid
/// rebuilt by a search must not ask the platform again. A caller treats an error
/// as **not** in power save, because [PowerSaveService] maps every failure to
/// `false`; a still-loading state is never treated as permission to prefetch,
/// since a `precacheImage` cannot be cancelled later.

@ProviderFor(powerSaveMode)
final powerSaveModeProvider = PowerSaveModeProvider._();

/// The resolved power-save state the UI watches.
///
/// Deliberately kept alive: the answer is device-wide and cheap, and a grid
/// rebuilt by a search must not ask the platform again. A caller treats an error
/// as **not** in power save, because [PowerSaveService] maps every failure to
/// `false`; a still-loading state is never treated as permission to prefetch,
/// since a `precacheImage` cannot be cancelled later.

final class PowerSaveModeProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// The resolved power-save state the UI watches.
  ///
  /// Deliberately kept alive: the answer is device-wide and cheap, and a grid
  /// rebuilt by a search must not ask the platform again. A caller treats an error
  /// as **not** in power save, because [PowerSaveService] maps every failure to
  /// `false`; a still-loading state is never treated as permission to prefetch,
  /// since a `precacheImage` cannot be cancelled later.
  PowerSaveModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'powerSaveModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$powerSaveModeHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return powerSaveMode(ref);
  }
}

String _$powerSaveModeHash() => r'5ef16e13834ce1fa82daaa746b3487444dd9ce93';
