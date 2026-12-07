// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rate_limit_cooldown.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Seconds left of the `429` cooldown; `0` means the retry is enabled.
///
/// It is the single source of the counter: the screen and the error view read
/// the value, and nobody else keeps a timer. The countdown never retries on its
/// own — reaching `0` only enables the action, the request leaves when the user
/// taps.

@ProviderFor(RateLimitCooldown)
final rateLimitCooldownProvider = RateLimitCooldownProvider._();

/// Seconds left of the `429` cooldown; `0` means the retry is enabled.
///
/// It is the single source of the counter: the screen and the error view read
/// the value, and nobody else keeps a timer. The countdown never retries on its
/// own — reaching `0` only enables the action, the request leaves when the user
/// taps.
final class RateLimitCooldownProvider
    extends $NotifierProvider<RateLimitCooldown, int> {
  /// Seconds left of the `429` cooldown; `0` means the retry is enabled.
  ///
  /// It is the single source of the counter: the screen and the error view read
  /// the value, and nobody else keeps a timer. The countdown never retries on its
  /// own — reaching `0` only enables the action, the request leaves when the user
  /// taps.
  RateLimitCooldownProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rateLimitCooldownProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rateLimitCooldownHash();

  @$internal
  @override
  RateLimitCooldown create() => RateLimitCooldown();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$rateLimitCooldownHash() => r'cdbdaff9c369040629f93ab365b89e28c2bb7601';

/// Seconds left of the `429` cooldown; `0` means the retry is enabled.
///
/// It is the single source of the counter: the screen and the error view read
/// the value, and nobody else keeps a timer. The countdown never retries on its
/// own — reaching `0` only enables the action, the request leaves when the user
/// taps.

abstract class _$RateLimitCooldown extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
