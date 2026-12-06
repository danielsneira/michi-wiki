import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

/// Failure state: the message that belongs to the [AppException] and a
/// `Reintentar` action where retrying can change the answer. The caller decides
/// what a retry means.
///
/// The surface is the platform's alert, taken from [adaptive.dart]: the same
/// message and the same action, with the Cupertino chrome on iOS and the
/// Material chrome on Android. This file never checks the platform itself and
/// reads no provider: the cooldown arrives as a value, so the molecule mounts
/// without a `ProviderScope`.
class ErrorView extends StatelessWidget {
  const ErrorView({
    required this.exception,
    required this.onRetry,
    this.retryCooldownSeconds = 0,
    this.onBack,
    super.key,
  });

  /// The domain failure to render.
  final AppException exception;

  /// Invoked once per tap on `Reintentar`, and only while it is enabled.
  ///
  /// Ignored for the failures that carry no action: see [offersRetry].
  final VoidCallback onRetry;

  /// Seconds left of the rate limit penalty. `0` leaves the action enabled.
  final int retryCooldownSeconds;

  /// Optional secondary action: the detail offers a way out of a failure.
  final VoidCallback? onBack;

  /// Status of the invalid or missing API key; the contract answers 403.
  static const int authStatus = 403;

  /// The rate limit status of the contract; treated apart from other servers.
  static const int rateLimitStatus = 429;

  /// Whether [exception] is the rate limit answer, whose retry is penalised.
  static bool isRateLimited(AppException exception) =>
      exception is ServerException && exception.statusCode == rateLimitStatus;

  /// Whether [exception] is the invalid or missing key answer.
  static bool isAuthFailure(AppException exception) =>
      exception is ServerException && exception.statusCode == authStatus;

  /// Whether the failure draws a retry action at all.
  ///
  /// A 403 means the key is absent or invalid: the same request answers the
  /// same 403, and every tap spends one of the ten requests per minute. The
  /// action is therefore not drawn, instead of drawn and disabled: nothing on
  /// the screen suggests that tapping would help.
  static bool offersRetry(AppException exception) => !isAuthFailure(exception);

  /// Copy for the failure. Exhaustive over the sealed [AppException].
  ///
  /// A 403 is the invalid or missing API key (the contract answers 403, not
  /// 401), so it reads as an authentication failure. A 429 carries the seconds
  /// left, so the user reads the same number the action is waiting on.
  static String messageFor(
    AppException exception, {
    int retryCooldownSeconds = 0,
  }) => switch (exception) {
    NetworkException() => AppStrings.errorNetworkMessage,
    ServerException(statusCode: 403) => AppStrings.errorAuthMessage,
    ServerException(statusCode: rateLimitStatus) => AppStrings.rateLimitMessage(
      retryCooldownSeconds,
    ),
    ServerException() => AppStrings.errorServerMessage,
    ParseException() => AppStrings.errorParseMessage,
  };

  /// The retry is disabled only while a rate limit penalty is still running.
  bool get retryEnabled =>
      !isRateLimited(exception) || retryCooldownSeconds <= 0;

  @override
  Widget build(BuildContext context) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;

    return Padding(
      padding: EdgeInsets.all(spacing.space24),
      child: Center(
        child: AppErrorDialog(
          message: messageFor(
            exception,
            retryCooldownSeconds: retryCooldownSeconds,
          ),
          // A 403 passes none: the platform alert drops the action entirely.
          onRetry: offersRetry(exception) ? onRetry : null,
          retryEnabled: retryEnabled,
          onBack: onBack,
        ),
      ),
    );
  }
}
