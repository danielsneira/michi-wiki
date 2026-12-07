import 'package:flutter/animation.dart';

/// Named durations and motion tokens; no delay is hardcoded inside a screen.
abstract final class AppDurations {
  /// How long the splash stays on screen before it hands over to the landing.
  static const Duration splash = Duration(milliseconds: 1200);

  /// Motion token `motion_fast`: touch feedback and short delays.
  static const Duration motionFast = Duration(milliseconds: 120);

  /// Motion token `motion_base`: state and focus changes.
  static const Duration motionBase = Duration(milliseconds: 200);

  /// Motion token `motion_slow`: screen transitions.
  static const Duration motionSlow = Duration(milliseconds: 320);

  /// Wordmark entrance on the splash: `motion_slow`, well inside [splash], so
  /// the animation finishes before the hand-over and never delays it.
  static const Duration splashEntrance = motionSlow;

  /// Delay before the illustration joins the wordmark: `motion_fast`, a
  /// fraction of [splashEntrance].
  static const Duration splashIllustrationDelay = motionFast;

  /// Motion token `easing_decelerate`: quick start, gentle stop.
  static const Cubic decelerate = Cubic(0, 0, 0.2, 1);

  /// Quiet window before a search keystroke becomes a query.
  ///
  /// Every stabilized query costs one request, so the window lives inside the
  /// 500–1000 ms target and is a **tuning parameter** measured on device, not a
  /// constant: shorter feels instant but spends the free plan's ten requests
  /// per minute, longer is cheaper and starts to feel like a frozen field.
  /// 600 ms is the starting point; tuning it means editing this line only,
  /// because the tests read this token instead of a literal.
  static const Duration searchDebounce = Duration(milliseconds: 600);

  /// Penalty after a `429`: the free plan allows 10 requests per minute, so the
  /// retry stays disabled for the whole window instead of hammering the API.
  static const Duration rateLimitCooldown = Duration(seconds: 60);

  /// Resolution of the cooldown counter: one visible second per step.
  static const Duration rateLimitTick = Duration(seconds: 1);
}
