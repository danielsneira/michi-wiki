import 'package:flutter/animation.dart';

abstract final class AppDurations {
  static const Duration splash = Duration(milliseconds: 1200);

  static const Duration motionFast = Duration(milliseconds: 120);

  static const Duration motionBase = Duration(milliseconds: 200);

  static const Duration motionSlow = Duration(milliseconds: 320);

  /// Inside [splash], so it never delays the hand-over.
  static const Duration splashEntrance = motionSlow;

  static const Duration splashIllustrationDelay = motionFast;

  static const Cubic decelerate = Cubic(0, 0, 0.2, 1);

  /// Every stabilized query costs one request: shorter feels instant but spends the
  /// free plan's ten per minute, longer feels frozen.
  static const Duration searchDebounce = Duration(milliseconds: 600);

  /// The free plan allows 10 requests per minute, so the retry stays disabled for
  /// the whole window instead of hammering the API.
  static const Duration rateLimitCooldown = Duration(seconds: 60);

  static const Duration rateLimitTick = Duration(seconds: 1);
}
