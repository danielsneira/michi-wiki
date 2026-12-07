import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';

/// The product's own illustration: the cat the splash screen draws.
///
/// One path for every box that has no cat photo to paint — a breed without an
/// `image`, a photo still downloading and the card skeleton — so the artwork is
/// replaced in one place.
const String photoIllustrationAsset = 'assets/images/gato-splash.png';

/// Emphasis of the illustration when it marks an empty box.
///
/// Low on purpose: it tells the reader a photo goes there, and it must never
/// compete with a real photo of the card next to it.
const double photoIllustrationLowEmphasis = 0.35;

/// The plane a photo box paints while it has no photo: the design system
/// placeholder tone carrying [photoIllustrationAsset], centred at its natural
/// size and static (design system §5 forbids the shimmer).
///
/// The illustration is the box decoration and not an [Image] widget: the plane
/// stays one box filling whatever space the caller reserved, it is never
/// upscaled, and it adds nothing to the semantics tree.
class PhotoIllustration extends StatelessWidget {
  const PhotoIllustration({this.lowEmphasis = true, this.planeKey, super.key});

  /// Whether the artwork is dimmed to [photoIllustrationLowEmphasis].
  ///
  /// False only where the illustration stands in for a photo that exists and
  /// failed, which is full emphasis.
  final bool lowEmphasis;

  /// Key of the painted [DecoratedBox], so the box states stay findable in
  /// widget tests without depending on their position in the tree.
  final Key? planeKey;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    return DecoratedBox(
      key: planeKey,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        image: DecorationImage(
          image: const AssetImage(photoIllustrationAsset),
          fit: BoxFit.scaleDown,
          opacity: lowEmphasis ? photoIllustrationLowEmphasis : 1,
        ),
      ),
    );
  }
}
