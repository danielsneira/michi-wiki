import 'dart:async';

import 'package:michi_wiki/shared/utils/app_durations.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'rate_limit_cooldown.g.dart';

/// The status the free plan's rate limit answers with (`plans/api_reference.md`
/// §6 sexies).
///
/// One name for the four reads that can hit it — the first page, the search,
/// the pagination and the detail — so a change of status or a second check never
/// has to hunt for a literal.
const int rateLimitStatusCode = 429;

/// Seconds left of the `429` cooldown; `0` means the retry is enabled.
///
/// It is the single source of the counter: the screen and the error view read
/// the value, and nobody else keeps a timer. The countdown never retries on its
/// own — reaching `0` only enables the action, the request leaves when the user
/// taps.
@Riverpod(keepAlive: true)
class RateLimitCooldown extends _$RateLimitCooldown {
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
