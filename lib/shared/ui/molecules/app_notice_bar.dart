import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// Non-blocking notice: one line of copy and an optional action, on its own tonal plane.
///
/// It exists for failures that arrive while there is still something worth reading on
/// screen, so the user learns what happened without losing the data they were looking at.
/// It reads no provider: the caller resolves the copy and decides whether the action is
/// enabled.
class AppNoticeBar extends StatelessWidget {
  const AppNoticeBar({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionEnabled = true,
    super.key,
  });

  /// Copy of the notice, already resolved by the caller.
  final String message;

  /// Action copy; drawn only when both it and [onAction] exist.
  final String? actionLabel;

  /// Action callback. `null` draws no control at all, which keeps a failure that
  /// cannot improve by retrying silent about it.
  final VoidCallback? onAction;

  /// Whether the action is tappable. `false` keeps the control visible and inert, which
  /// is what a rate limit penalty needs: the action exists, the penalty is still running.
  final bool actionEnabled;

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

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.space16,
        vertical: spacing.space8,
      ),
      color: colors.surfaceContainer,
      child: Row(
        children: [
          // Announced when it appears: the failure is the news of the frame.
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: typography.bodySmall.copyWith(color: colors.onSurface),
              ),
            ),
          ),
          if (action != null && label != null)
            TextButton(
              onPressed: actionEnabled ? action : null,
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
      ),
    );
  }
}
