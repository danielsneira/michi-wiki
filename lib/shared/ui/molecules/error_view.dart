import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// Failure state: the message that belongs to the [AppException] and a
/// `Reintentar` action. The caller decides what a retry means.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.exception, required this.onRetry, super.key});

  /// The domain failure to render.
  final AppException exception;

  /// Invoked once per tap on `Reintentar`.
  final VoidCallback onRetry;

  /// Copy for the failure. Exhaustive over the sealed [AppException].
  ///
  /// A 403 is the invalid or missing API key (the contract answers 403, not
  /// 401), so it reads as an authentication failure.
  static String messageFor(AppException exception) => switch (exception) {
    NetworkException() => AppStrings.errorNetworkMessage,
    ServerException(statusCode: 403) => AppStrings.errorAuthMessage,
    ServerException() => AppStrings.errorServerMessage,
    ParseException() => AppStrings.errorParseMessage,
  };

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    return Padding(
      padding: EdgeInsets.all(spacing.space24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            messageFor(exception),
            textAlign: TextAlign.center,
            style: typography.body.copyWith(color: colors.onSurface),
          ),
          SizedBox(height: spacing.space20),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              minimumSize: const Size(0, AppSpacing.controlHeight),
              padding: EdgeInsets.symmetric(horizontal: spacing.space24),
              textStyle: typography.bodySmall,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(spacing.radiusSmall),
              ),
            ),
            child: const Text(AppStrings.retryActionLabel),
          ),
        ],
      ),
    );
  }
}
