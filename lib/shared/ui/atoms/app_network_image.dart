import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The breed photo: reserves its box, draws the theme placeholder when there is
/// no url and asks the injected [NetworkImageFactory] for the [ImageProvider].
///
/// It never opens the network by itself, so a widget test mounts it with a
/// fake factory and no platform channel.
///
/// When [prefetchNext] is on it also warms [nextImageUrl] ahead of time — the
/// photo of the next breed, still off screen — so the scroll does not stop on a
/// cold download. The warmer never replaces the visible photo: both modes paint
/// the same [Image].
class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage({
    required this.imageUrl,
    required this.imageFactory,
    this.fit = BoxFit.cover,
    this.nextImageUrl,
    this.prefetchNext = false,
    super.key,
  });

  /// Remote url, or null when the payload carried no `image` object.
  final String? imageUrl;

  /// Injected provider factory; the widget never builds one on its own.
  final NetworkImageFactory imageFactory;

  /// How the photo fills its box.
  final BoxFit fit;

  /// Photo of the next breed in reading order, warmed ahead by this widget.
  ///
  /// Null when there is no next breed, and equal to [imageUrl] whenever the
  /// next card points at the same file.
  final String? nextImageUrl;

  /// Whether the next photo may be warmed ahead.
  ///
  /// Off by default: the grid is the one that knows the device power-save state
  /// and turns it on. A lone atom does no background work unless asked.
  final bool prefetchNext;

  /// Key of the placeholder drawn when there is no url or the load fails.
  static const Key placeholderKey = Key('app-network-image-placeholder');

  /// Illustration of the placeholder: the same asset the splash draws.
  ///
  /// 41 of the 107 breeds carry no `image` and no `reference_image_id`, so no
  /// url can be built for them. The product's own artwork sits in that box
  /// instead of a flat plane, which read as a broken photo.
  static const String placeholderIllustration = 'assets/images/gato-splash.png';

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  /// Urls this widget already warmed; a rebuild never warms them twice.
  final Set<String> _warmedUrls = <String>{};

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) {
      return const _NetworkImagePlaceholder();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final decodedWidth = _decodedWidth(
          context,
          constraints.hasBoundedWidth ? constraints.maxWidth : null,
        );
        final provider = widget.imageFactory(url, memCacheWidth: decodedWidth);
        _warmNextPhoto(context, url, decodedWidth);
        return Image(
          image: provider,
          fit: widget.fit,
          errorBuilder: (context, error, stackTrace) =>
              const _NetworkImagePlaceholder(),
        );
      },
    );
  }

  /// Starts the download of the next photo, at most once per url.
  ///
  /// A failure is swallowed on purpose: the warmer is an optimisation, and the
  /// photo it was warming still shows its own placeholder when it is built.
  void _warmNextPhoto(
    BuildContext context,
    String visibleUrl,
    int decodedWidth,
  ) {
    if (!widget.prefetchNext) return;
    final next = widget.nextImageUrl;
    if (next == null || next.isEmpty || next == visibleUrl) return;
    if (!_warmedUrls.add(next)) return;
    unawaited(
      precacheImage(
        widget.imageFactory(next, memCacheWidth: decodedWidth),
        context,
        onError: (error, stackTrace) {},
      ),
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

/// Static placeholder of the design system: a tinted plane carrying the
/// product illustration, no shimmer.
///
/// The illustration is painted as the box decoration, not as an [Image]
/// widget: the plane stays one box that fills whatever space the caller
/// reserves, and a photo that failed to load leaves no second image behind.
class _NetworkImagePlaceholder extends StatelessWidget {
  const _NetworkImagePlaceholder();

  /// Low emphasis: the illustration marks an empty photo, it never competes
  /// with a real one next to it.
  static const double _illustrationOpacity = 0.35;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    return DecoratedBox(
      key: AppNetworkImage.placeholderKey,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        image: const DecorationImage(
          image: AssetImage(AppNetworkImage.placeholderIllustration),
          // Centred at its natural size, never upscaled: the artwork is small
          // on purpose and the plane keeps the box the layout reserved.
          fit: BoxFit.scaleDown,
          opacity: _illustrationOpacity,
        ),
      ),
    );
  }
}
