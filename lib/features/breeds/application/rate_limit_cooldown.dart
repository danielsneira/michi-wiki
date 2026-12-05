import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// Seconds left of the `429` cooldown; `0` means the retry is enabled.
///
/// It is the single source of the counter: the screen and the error view read
/// the value, and nobody else keeps a timer. The countdown never retries on its
/// own — reaching `0` only enables the action, the request leaves when the user
/// taps.
class RateLimitCooldown extends Notifier<int> {
  Timer? _timer;

  @override
  int build() {
    ref.onDispose(_cancel);
    return 0;
  }

  /// Opens the full cooldown, or restarts it when one is already running.
  ///
  /// Restarting cancels the previous periodic timer, so the counter keeps a
  /// single tick per second.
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

final rateLimitCooldownProvider = NotifierProvider<RateLimitCooldown, int>(
  RateLimitCooldown.new,
);
