import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';

const String photoIllustrationAsset = 'assets/images/cat-splash.png';

const double photoIllustrationLowEmphasis = 0.35;

/// A box decoration, not an [Image]: the plane fills whatever space the caller
/// reserved, is never upscaled and adds nothing to the semantics tree.
class PhotoIllustration extends StatelessWidget {
  const PhotoIllustration({this.lowEmphasis = true, this.planeKey, super.key});

  /// False only where the illustration stands in for a photo that failed.
  final bool lowEmphasis;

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
