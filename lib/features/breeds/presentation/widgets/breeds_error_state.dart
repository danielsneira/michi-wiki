import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';

/// Failure state of the list: the message of the [AppException] plus the
/// `Reintentar` action, which re-runs the single load.
///
/// This is also where a `429` opens the shared cooldown: the widget below stays
/// value-only, and the counter is started once per failure — on mount and on a
/// new error — never on every rebuild of the countdown it triggers.
class BreedsErrorState extends ConsumerStatefulWidget {
  const BreedsErrorState({required this.error, this.onBack, super.key});

  /// The error the list resolved with.
  final Object error;

  /// Optional way out of the failure, offered by the detail.
  final VoidCallback? onBack;

  /// The notifier only rethrows [AppException]; anything else is reported as a
  /// server failure instead of being swallowed.
  static const int _unexpectedStatus = 500;

  @override
  ConsumerState<BreedsErrorState> createState() => _BreedsErrorStateState();
}

class _BreedsErrorStateState extends ConsumerState<BreedsErrorState> {
  @override
  void initState() {
    super.initState();
    _startCooldownIfRateLimited();
  }

  @override
  void didUpdateWidget(BreedsErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) {
      _startCooldownIfRateLimited();
    }
  }

  /// Everything that is not an [AppException] is reported as a server failure.
  AppException get _exception => switch (widget.error) {
    final AppException exception => exception,
    _ => const ServerException(BreedsErrorState._unexpectedStatus),
  };

  /// A `429` opens the cooldown once.
  ///
  /// Writing the shared counter during the build that mounts this widget would
  /// rebuild a watching widget mid-frame, so the write waits for the frame to
  /// finish; the visible message starts at the full 60 seconds on that frame.
  void _startCooldownIfRateLimited() {
    if (!ErrorView.isRateLimited(_exception)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
        // Only the rate limit answer carries a penalty; the seconds of any
        // other failure are not the user's problem.
        retryCooldownSeconds: ErrorView.isRateLimited(exception) ? cooldown : 0,
        onRetry: () => ref.invalidate(breedsNotifierProvider),
        onBack: widget.onBack,
      ),
    );
  }
}
