import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';

/// Whether the active theme asks for the iOS look.
///
/// This file is the only place in `lib/shared/` that branches on the platform:
/// widgets consume the adapted pair instead of checking it themselves.
bool isCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// The platform's top app bar: [CupertinoNavigationBar] on iOS, [AppBar] on
/// Android. Both branches show the same title and the same back action.
class AppTopBar extends StatelessWidget {
  const AppTopBar({required this.title, this.onBack, super.key});

  /// Text shown in the bar; the caller passes user-facing copy.
  final String title;

  /// Back action. When null the bar draws no leading control.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final back = onBack;

    if (isCupertino(context)) {
      return CupertinoNavigationBar(
        backgroundColor: colors.surfaceContainer,
        middle: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        leading: back == null
            ? null
            : CupertinoButton(
                padding: EdgeInsets.all(spacing.space16),
                onPressed: back,
                child: const Icon(CupertinoIcons.back),
              ),
      );
    }

    return AppBar(
      backgroundColor: colors.surfaceContainer,
      title: Text(title),
      leading: back == null ? null : BackButton(onPressed: back),
    );
  }
}
