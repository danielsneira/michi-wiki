// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single router instance of the app.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the navigation
/// stack survives every rebuild of the widget tree above
/// `MaterialApp.router`.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// The single router instance of the app.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the navigation
/// stack survives every rebuild of the widget tree above
/// `MaterialApp.router`.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The single router instance of the app.
  ///
  /// `keepAlive` reproduces the manual `Provider` this replaced: the navigation
  /// stack survives every rebuild of the widget tree above
  /// `MaterialApp.router`.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'578748725788d42e39d10825ca8167711d8b2d85';
