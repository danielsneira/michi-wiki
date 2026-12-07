// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_image_factory.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The image loading injection point. Only screens read it; widgets receive
/// the factory by constructor.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the choice is a
/// constant, not a resource, and a screen rebuilt by a search must not rebuild
/// it.

@ProviderFor(networkImageFactory)
final networkImageFactoryProvider = NetworkImageFactoryProvider._();

/// The image loading injection point. Only screens read it; widgets receive
/// the factory by constructor.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the choice is a
/// constant, not a resource, and a screen rebuilt by a search must not rebuild
/// it.

final class NetworkImageFactoryProvider
    extends
        $FunctionalProvider<
          NetworkImageFactory,
          NetworkImageFactory,
          NetworkImageFactory
        >
    with $Provider<NetworkImageFactory> {
  /// The image loading injection point. Only screens read it; widgets receive
  /// the factory by constructor.
  ///
  /// `keepAlive` reproduces the manual `Provider` this replaced: the choice is a
  /// constant, not a resource, and a screen rebuilt by a search must not rebuild
  /// it.
  NetworkImageFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkImageFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkImageFactoryHash();

  @$internal
  @override
  $ProviderElement<NetworkImageFactory> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NetworkImageFactory create(Ref ref) {
    return networkImageFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NetworkImageFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NetworkImageFactory>(value),
    );
  }
}

String _$networkImageFactoryHash() =>
    r'b4e6696cd64d8e4235b1ccf28b043fbd95e49ed7';
