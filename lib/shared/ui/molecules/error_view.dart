import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({
    required this.exception,
    required this.onRetry,
    this.retryCooldownSeconds = 0,
    this.onBack,
    super.key,
  });

  final AppException exception;

  final VoidCallback onRetry;

  final int retryCooldownSeconds;

  final VoidCallback? onBack;

  /// The contract answers a missing or invalid key with `403`, not `401`.
  static const int authStatus = 403;

  static bool isRateLimited(AppException exception) =>
      exception is ServerException &&
      exception.statusCode == ApiConstants.rateLimitStatus;

  static bool isAuthFailure(AppException exception) =>
      exception is ServerException && exception.statusCode == authStatus;

  /// Not drawn at all rather than drawn and disabled: every tap would spend one of
  /// the ten requests per minute on the same `403` answer.
  static bool offersRetry(AppException exception) => !isAuthFailure(exception);

  static String messageFor(
    AppException exception, {
    int retryCooldownSeconds = 0,
  }) => switch (exception) {
    NetworkException() => AppStrings.errorNetworkMessage,
    ServerException(statusCode: 403) => AppStrings.errorAuthMessage,
    ServerException(statusCode: ApiConstants.rateLimitStatus) =>
      AppStrings.rateLimitMessage(retryCooldownSeconds),
    ServerException() => AppStrings.errorServerMessage,
    ParseException() => AppStrings.errorParseMessage,
  };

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
          onRetry: offersRetry(exception) ? onRetry : null,
          retryEnabled: retryEnabled,
          onBack: onBack,
        ),
      ),
    );
  }
}
