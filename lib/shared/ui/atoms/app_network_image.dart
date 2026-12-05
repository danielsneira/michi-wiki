import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The breed photo: reserves its box, draws the theme placeholder when there is
/// no url and asks the injected [NetworkImageFactory] for the [ImageProvider].
///
/// It never opens the network by itself, so a widget test mounts it with a
/// fake factory and no platform channel.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    required this.imageUrl,
    required this.imageFactory,
    this.fit = BoxFit.cover,
    super.key,
  });

  /// Remote url, or null when the payload carried no `image` object.
  final String? imageUrl;

  /// Injected provider factory; the widget never builds one on its own.
  final NetworkImageFactory imageFactory;

  /// How the photo fills its box.
  final BoxFit fit;

  /// Key of the placeholder drawn when there is no url or the load fails.
  static const Key placeholderKey = Key('app-network-image-placeholder');

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return const _NetworkImagePlaceholder();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final decodedWidth = _decodedWidth(
          context,
          constraints.hasBoundedWidth ? constraints.maxWidth : null,
        );
        return Image(
          image: imageFactory(url, memCacheWidth: decodedWidth),
          fit: fit,
          errorBuilder: (context, error, stackTrace) =>
              const _NetworkImagePlaceholder(),
        );
      },
    );
  }

  /// Decodes at the painted size, not at the origin size (capped at 1080).
  ///
  /// 320 logical pixels on a 3x screen request 960 physical pixels.
  static int _decodedWidth(BuildContext context, double? logicalWidth) {
    if (logicalWidth == null) return networkImageMaxCacheWidth;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final pixels = (logicalWidth * devicePixelRatio).round();
    return math.min(math.max(pixels, 1), networkImageMaxCacheWidth);
  }
}

/// Static placeholder of the design system: a tinted plane, no shimmer.
class _NetworkImagePlaceholder extends StatelessWidget {
  const _NetworkImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    return ColoredBox(
      key: AppNetworkImage.placeholderKey,
      color: colors.surfaceContainerHigh,
    );
  }
}
