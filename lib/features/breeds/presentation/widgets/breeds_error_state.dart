import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// Failure state of the list: the message of the [AppException] plus the `Reintentar`
/// action, which re-runs the single read that failed.
///
/// A `429` opens the shared cooldown here too: a detail failure that keeps a seeded
/// breed and never mounts this widget still pays it.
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

  /// What `Reintentar` re-runs. Defaults to the list's first load.
  final VoidCallback? onRetry;

  /// Anything else is reported as a server failure instead of being swallowed.
  static const int _unexpectedStatus = 500;

  @override
  ConsumerState<BreedsErrorState> createState() => _BreedsErrorStateState();
}

class _BreedsErrorStateState extends ConsumerState<BreedsErrorState> {
  /// Whether the countdown for the current failure already took over the number shown
  /// to the user: the counter starts idle and is written from a post-frame callback, so
  /// the first painted frame of a `429` would otherwise read `0 s`.
  bool _cooldownStarted = false;

  @override
  void initState() {
    super.initState();
    _startCooldownIfRateLimited();
  }

  @override
  void didUpdateWidget(BreedsErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) {
      // A new failure gets its own first frame, and a fresh window.
      _cooldownStarted = false;
      _startCooldownIfRateLimited();
    }
  }

  AppException get _exception => switch (widget.error) {
    final AppException exception => exception,
    _ => const ServerException(BreedsErrorState._unexpectedStatus),
  };

  /// A `429` opens the cooldown once. The write waits for the frame: doing it during
  /// the build that mounts this widget would rebuild a watching widget mid-frame.
  void _startCooldownIfRateLimited() {
    if (!ErrorView.isRateLimited(_exception)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The counter owns the number from the write on.
      _cooldownStarted = true;
      ref.read(rateLimitCooldownProvider.notifier).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cooldown = ref.watch(rateLimitCooldownProvider);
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

  /// The seconds the `429` state renders: the full window until the counter owns the
  /// number, so the visible value never starts at zero or jumps.
  int _secondsFor(AppException exception, int cooldown) {
    if (!ErrorView.isRateLimited(exception)) return 0;
    if (_cooldownStarted) return cooldown;
    return cooldown > 0 ? cooldown : AppDurations.rateLimitCooldown.inSeconds;
  }
}
