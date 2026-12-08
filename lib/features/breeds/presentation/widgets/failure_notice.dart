import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/app_notice_bar.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';

/// The same copy and rules as [ErrorView], except that it is not a dialog: whatever
/// is on screen stays on screen behind it.
class FailureNotice extends ConsumerWidget {
  const FailureNotice({required this.error, this.onRetry, super.key});

  /// Anything that is not an [AppException] is reported as a server failure.
  final Object error;

  /// `null` draws no action: a failed page is retried with the pull gesture, never
  /// with a second request fired from the same scroll position.
  final VoidCallback? onRetry;

  static const int _unexpectedStatus = 500;

  static AppException exceptionFor(Object error) => switch (error) {
    final AppException exception => exception,
    _ => const ServerException(FailureNotice._unexpectedStatus),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exception = exceptionFor(error);
    final rateLimited = ErrorView.isRateLimited(exception);
    // The counter is the single source of the seconds, and the read that failed has
    // already opened it.
    final cooldown = ref.watch(rateLimitCooldownProvider);
    final onRetry = this.onRetry;
    final offersRetry = onRetry != null && ErrorView.offersRetry(exception);

    return AppNoticeBar(
      message: ErrorView.messageFor(
        exception,
        retryCooldownSeconds: rateLimited ? cooldown : 0,
      ),
      actionLabel: offersRetry ? AppStrings.retryActionLabel : null,
      onAction: offersRetry ? onRetry : null,
      actionEnabled: !rateLimited || cooldown <= 0,
    );
  }
}
