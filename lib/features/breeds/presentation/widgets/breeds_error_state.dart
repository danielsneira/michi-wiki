import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// Failure state of the list: the message of the [AppException] plus the `Retry`
/// action, which re-runs the single read that failed.
///
/// The `429` cooldown belongs to `application/` and is only watched here: the read
/// opens it before this widget mounts, and a second writer would reset a window
/// that is already running.
class BreedsErrorState extends ConsumerStatefulWidget {
  const BreedsErrorState({
    required this.error,
    this.onBack,
    this.onRetry,
    super.key,
  });

  final Object error;

  /// Optional way out of the failure, offered by the detail.
  final VoidCallback? onBack;

  /// What `Retry` re-runs. Defaults to the list's first load.
  final VoidCallback? onRetry;

  /// Anything else is reported as a server failure instead of being swallowed.
  static const int _unexpectedStatus = 500;

  @override
  ConsumerState<BreedsErrorState> createState() => _BreedsErrorStateState();
}

class _BreedsErrorStateState extends ConsumerState<BreedsErrorState> {
  /// Whether the shared counter has been seen running since this failure arrived.
  /// Before that its `0` means "never opened" and after it `0` means "window over",
  /// and the two must not paint the same number.
  bool _counterSeen = false;

  @override
  void didUpdateWidget(BreedsErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new failure gets its own first frame.
    if (!identical(oldWidget.error, widget.error)) _counterSeen = false;
  }

  AppException get _exception => switch (widget.error) {
    final AppException exception => exception,
    _ => const ServerException(BreedsErrorState._unexpectedStatus),
  };

  @override
  Widget build(BuildContext context) {
    final cooldown = ref.watch(rateLimitCooldownProvider);
    // Read only, and no rebuild of its own: it feeds this same frame.
    if (cooldown > 0) _counterSeen = true;
    final exception = _exception;

    return Center(
      child: ErrorView(
        exception: exception,
        // Only the rate limit answer carries a penalty.
        retryCooldownSeconds: _secondsFor(exception, cooldown),
        onRetry: widget.onRetry ?? () => ref.invalidate(breedsNotifierProvider),
        onBack: widget.onBack,
      ),
    );
  }

  /// The seconds the `429` state renders: the counter's value once it has run, and
  /// the full window until then, so the first frame never paints `0 s`.
  int _secondsFor(AppException exception, int cooldown) {
    if (!ErrorView.isRateLimited(exception)) return 0;
    return _counterSeen ? cooldown : AppDurations.rateLimitCooldown.inSeconds;
  }
}
