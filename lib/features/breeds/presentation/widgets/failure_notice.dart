import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/ui/molecules/app_notice_bar.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';

/// The copy of a failure, as a notice over data the user can still read.
///
/// It is the same copy and the same rules as [ErrorView] — an [AppException]
/// decides the message, a `403` offers no action, a `429` renders the seconds
/// left and keeps its action disabled — with one difference: it is not a
/// dialog, so whatever is on screen stays on screen behind it.
///
/// It owns no decision about *when* a failure is a notice: the caller decides
/// that by rendering it.
class FailureNotice extends ConsumerWidget {
  const FailureNotice({required this.error, this.onRetry, super.key});

  /// The value the failed read resolved to. Anything that is not an
  /// [AppException] is reported as a server failure instead of being swallowed,
  /// exactly as [ErrorView] would.
  final Object error;

  /// What retrying re-runs. `null` draws no action: the list's failed page, for
  /// example, is retried with the pull gesture, never with a second request
  /// fired from the same scroll position.
  final VoidCallback? onRetry;

  /// Status reported for an error that is not an [AppException].
  static const int _unexpectedStatus = 500;

  /// The failure that [error] carries, narrowed to the sealed domain type.
  static AppException exceptionFor(Object error) => switch (error) {
    final AppException exception => exception,
    _ => const ServerException(FailureNotice._unexpectedStatus),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exception = exceptionFor(error);
    final rateLimited = ErrorView.isRateLimited(exception);
    // The counter is the single source of the seconds, so the notice and the
    // disabled action never disagree. The read that failed already opened it.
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
