/// Named durations; no delay is hardcoded inside a screen.
abstract final class AppDurations {
  /// How long the splash stays on screen before it hands over to the landing.
  static const Duration splash = Duration(milliseconds: 1200);

  /// Quiet window before a search keystroke becomes a query.
  static const Duration searchDebounce = Duration(milliseconds: 250);
}
