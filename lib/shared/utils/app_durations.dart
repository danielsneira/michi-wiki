/// Named durations; no delay is hardcoded inside a screen.
abstract final class AppDurations {
  /// How long the splash stays on screen before it hands over to the landing.
  static const Duration splash = Duration(milliseconds: 1200);

  /// Quiet window before a search keystroke becomes a query.
  static const Duration searchDebounce = Duration(milliseconds: 250);

  /// Penalty after a `429`: the free plan allows 10 requests per minute, so the
  /// retry stays disabled for the whole window instead of hammering the API.
  static const Duration rateLimitCooldown = Duration(seconds: 60);

  /// Resolution of the cooldown counter: one visible second per step.
  static const Duration rateLimitTick = Duration(seconds: 1);
}
