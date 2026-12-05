import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

/// Failure state: the message that belongs to the [AppException] and a
/// `Reintentar` action. The caller decides what a retry means.
///
/// The surface is the platform's alert, taken from [adaptive.dart]: the same
/// message and the same action, with the Cupertino chrome on iOS and the
/// Material chrome on Android. This file never checks the platform itself.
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
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;

    return Padding(
      padding: EdgeInsets.all(spacing.space24),
      child: Center(
        child: AppErrorDialog(message: messageFor(exception), onRetry: onRetry),
      ),
    );
  }
}
