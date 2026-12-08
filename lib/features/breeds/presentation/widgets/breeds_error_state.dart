import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// The `429` cooldown belongs to `application/` and is only watched here: the read
/// opens it before this widget mounts, and a second writer would reset a running window.
class BreedsErrorState extends ConsumerStatefulWidget {
  const BreedsErrorState({
    required this.error,
    this.onBack,
    this.onRetry,
    super.key,
  });

  final Object error;

  final VoidCallback? onBack;

  final VoidCallback? onRetry;

  static const int _unexpectedStatus = 500;

  @override
  ConsumerState<BreedsErrorState> createState() => _BreedsErrorStateState();
}

class _BreedsErrorStateState extends ConsumerState<BreedsErrorState> {
  /// Before the counter has run its `0` means "never opened", after it `0` means
  /// "window over", and the two must not paint the same number.
  bool _counterSeen = false;

  @override
  void didUpdateWidget(BreedsErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) _counterSeen = false;
  }

  AppException get _exception => switch (widget.error) {
    final AppException exception => exception,
    _ => const ServerException(BreedsErrorState._unexpectedStatus),
  };

  @override
  Widget build(BuildContext context) {
    final cooldown = ref.watch(rateLimitCooldownProvider);
    // A write during build, which is legal only because it never schedules a rebuild.
    if (cooldown > 0) _counterSeen = true;
    final exception = _exception;

    return Center(
      child: ErrorView(
        exception: exception,
        retryCooldownSeconds: _secondsFor(exception, cooldown),
        onRetry: widget.onRetry ?? () => ref.invalidate(breedsNotifierProvider),
        onBack: widget.onBack,
      ),
    );
  }

  /// The full window until the counter has run, so the first frame never paints `0 s`.
  int _secondsFor(AppException exception, int cooldown) {
    if (!ErrorView.isRateLimited(exception)) return 0;
    return _counterSeen ? cooldown : AppDurations.rateLimitCooldown.inSeconds;
  }
}
