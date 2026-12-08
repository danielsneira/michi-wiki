import 'dart:async';

import 'package:michi_wiki/shared/utils/app_durations.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'rate_limit_cooldown.g.dart';

/// The single source of the counter: the screen and the error view read the value and
/// nobody else keeps a timer. Reaching `0` only enables the action, the request leaves
/// when the user taps.
@Riverpod(keepAlive: true)
class RateLimitCooldown extends _$RateLimitCooldown {
  Timer? _timer;

  @override
  int build() {
    ref.onDispose(_cancel);
    return 0;
  }

  /// Restarts a running cooldown: the previous timer is cancelled, so the counter keeps
  /// one tick per second.
  void start() {
    _cancel();
    state = AppDurations.rateLimitCooldown.inSeconds;
    _timer = Timer.periodic(AppDurations.rateLimitTick, (_) {
      final next = state - 1;
      if (next <= 0) {
        _cancel();
        state = 0;
        return;
      }
      state = next;
    });
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
