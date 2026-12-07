import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// The breed photo: reserves its box, draws the theme placeholder when there is
/// no url and asks the injected [NetworkImageFactory] for the [ImageProvider].
///
/// It never opens the network by itself, so a widget test mounts it with a
/// fake factory and no platform channel.
///
/// The three states are distinct on purpose (design system §6, PR-19):
///
/// - no url → the design system placeholder, a tinted plane carrying the
///   product illustration at low emphasis. A breed without `image` never tries
///   to download anything.
/// - downloading → a static skeleton block in `surface_container_high`, with no
///   spinner and no shimmer. The box keeps the proportion the layout reserved,
///   so the photo never reflows when it lands.
/// - the download failed → the splash logo on `surface_container_high`: the
///   user asked for a photo that exists and could not be fetched, which is not
///   the same as a breed that carries no photo at all.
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

  /// Key of the placeholder drawn when there is no url.
  static const Key placeholderKey = Key('app-network-image-placeholder');

  /// Key of the fallback drawn when the url exists and its download failed.
  static const Key failedImageKey = Key('app-network-image-failed');

  /// Key of the static skeleton drawn while the photo downloads.
  static const Key loadingKey = Key('app-network-image-loading');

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
    // Reduced motion: the photo appears instead of fading in.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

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
          // The skeleton, the fade and the cache-hit shortcut all live here:
          // `frame` is null until the first frame of the photo is ready, which
          // is the one signal every provider reports (a chunk event is not).
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
              _framedPhoto(
                child: child,
                frame: frame,
                wasSynchronouslyLoaded: wasSynchronouslyLoaded,
                reduceMotion: reduceMotion,
              ),
          errorBuilder: (context, error, stackTrace) =>
              const _FailedNetworkImage(),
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

/// What the photo paints before, during and after its first frame.
///
/// A provider that already carried the image (a cache hit) is painted at once:
/// there is nothing to wait for, so neither a skeleton nor a fade would be
/// honest. Otherwise the reserved box shows the static skeleton until the frame
/// arrives and the photo fades in over `motion_fast`; with reduced motion the
/// photo simply appears.
Widget _framedPhoto({
  required Widget child,
  required int? frame,
  required bool wasSynchronouslyLoaded,
  required bool reduceMotion,
}) {
  if (wasSynchronouslyLoaded) return child;
  final ready = frame != null;
  if (reduceMotion) return ready ? child : const _NetworkImageSkeleton();
  return Stack(
    fit: StackFit.expand,
    children: [
      if (!ready) const _NetworkImageSkeleton(),
      AnimatedOpacity(
        opacity: ready ? _visibleOpacity : _hiddenOpacity,
        duration: AppDurations.motionFast,
        curve: AppDurations.decelerate,
        child: child,
      ),
    ],
  );
}

/// Opacity of the photo before and after its first frame.
const double _hiddenOpacity = 0;
const double _visibleOpacity = 1;

/// Static skeleton of a photo downloading: the design system placeholder tone,
/// no spinner and no shimmer (design system §5).
class _NetworkImageSkeleton extends StatelessWidget {
  const _NetworkImageSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    return ColoredBox(
      key: AppNetworkImage.loadingKey,
      color: colors.surfaceContainerHigh,
    );
  }
}

/// Fallback of a photo whose download failed: the splash logo on the placeholder
/// tone, inside the box the layout already reserved.
///
/// It is deliberately not the design system placeholder: that one marks a breed
/// with no photo, while this one marks a photo the user asked for and the app
/// could not fetch. Both keep the reserved proportion, so neither leaves a hole.
class _FailedNetworkImage extends StatelessWidget {
  const _FailedNetworkImage();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    return DecoratedBox(
      key: AppNetworkImage.failedImageKey,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        image: const DecorationImage(
          image: AssetImage(AppNetworkImage.placeholderIllustration),
          // The logo stands in for the photo at full emphasis: the photo exists
          // and failed, so the box carries the product artwork, not an empty
          // plane.
          fit: BoxFit.scaleDown,
        ),
      ),
    );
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
