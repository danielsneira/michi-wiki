import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// Empty state: a title, the message explaining it and an optional action.
///
/// The landing uses it for a search with no matches, passing the message
/// built from `AppStrings.emptySearchMessage`.
///
/// The whole state is one live region: a screen reader announces the new
/// message each time the query changes, instead of leaving the user without
/// feedback. It offers no retry action — zero results is not a failure.
class EmptyView extends StatelessWidget {
  const EmptyView({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Short heading of the state.
  final String title;

  /// Detail line, such as the search message with the current query.
  final String message;

  /// Optional action copy; drawn only when both it and [onAction] exist.
  final String? actionLabel;

  /// Optional action callback.
  final VoidCallback? onAction;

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

    final action = onAction;
    final label = actionLabel;

    return Padding(
      padding: EdgeInsets.all(spacing.space24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title and message are one live region, so the announcement covers
          // the whole state in one go. The optional action stays outside it:
          // merging a button into a text node would make it unreadable.
          MergeSemantics(
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: typography.body.copyWith(color: colors.onSurface),
                  ),
                  SizedBox(height: spacing.space4),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: typography.bodySmall.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (action != null && label != null) ...[
            SizedBox(height: spacing.space20),
            TextButton(
              onPressed: action,
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                minimumSize: const Size(
                  AppSpacing.touchTargetMin,
                  AppSpacing.controlHeight,
                ),
                padding: EdgeInsets.symmetric(horizontal: spacing.space16),
                textStyle: typography.action,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(spacing.radiusSmall),
                ),
              ),
              child: Text(label),
            ),
          ],
        ],
      ),
    );
  }
}
