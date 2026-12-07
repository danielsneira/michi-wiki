import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// The breed photo: reserves its box, draws the theme placeholder when there is
/// no url and asks the injected [NetworkImageFactory] for the [ImageProvider].
/// It never opens the network by itself, so a widget test mounts it with a fake
/// factory and no platform channel.
///
/// Three distinct states (design system §6): no url paints the placeholder, a
/// download in progress paints the static illustration of the splash with no
/// spinner, and a failed download paints that same illustration at full
/// emphasis — a breed without a photo is not the same as a photo that could not
/// be fetched.
///
/// With [prefetchNext] it also warms [nextImageUrl], still off screen, so the
/// scroll does not stop on a cold download.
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

  /// Whether the next photo may be warmed ahead. Off by default: the grid knows
  /// the device power-save state and turns it on.
  final bool prefetchNext;

  /// Key of the placeholder drawn when there is no url.
  static const Key placeholderKey = Key('app-network-image-placeholder');

  /// Key of the fallback drawn when the url exists and its download failed.
  static const Key failedImageKey = Key('app-network-image-failed');

  /// Key of the static skeleton drawn while the photo downloads.
  static const Key loadingKey = Key('app-network-image-loading');

  /// Illustration of the placeholder: the same asset the splash draws.
  ///
  /// 41 of the 107 breeds carry no `image`, so no url can be built for them; the
  /// product's own artwork sits in the box instead of a flat plane, which read as
  /// a broken photo. The box of a photo still downloading carries it too, so it
  /// is never an empty plane while the card is on screen.
  static const String placeholderIllustration = photoIllustrationAsset;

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
      return const PhotoIllustration(planeKey: AppNetworkImage.placeholderKey);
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
          errorBuilder: (context, error, stackTrace) => const PhotoIllustration(
            lowEmphasis: false,
            planeKey: AppNetworkImage.failedImageKey,
          ),
        );
      },
    );
  }

  /// Starts the download of the next photo, at most once per url.
  ///
  /// A failure is swallowed on purpose: the warmer is an optimisation, and the
  /// photo still shows its own placeholder when it is built.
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
/// A cache hit is painted at once: there is nothing to wait for, so neither a
/// placeholder nor a fade would be honest. Otherwise the reserved box shows the
/// static illustration until the frame arrives and the photo fades in over
/// `motion_fast`; with reduced motion it simply appears.
Widget _framedPhoto({
  required Widget child,
  required int? frame,
  required bool wasSynchronouslyLoaded,
  required bool reduceMotion,
}) {
  if (wasSynchronouslyLoaded) return child;
  final ready = frame != null;
  if (reduceMotion) return ready ? child : _loadingSkeleton;
  return Stack(
    fit: StackFit.expand,
    children: [
      if (!ready) _loadingSkeleton,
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

/// Static state of a photo downloading: the design system plane carrying the
/// splash cat, no spinner and no shimmer (design system §5).
///
/// The same illustration the placeholder uses, so the reserved box is never an
/// empty plane the reader could read as a loaded photo.
const Widget _loadingSkeleton = PhotoIllustration(
  planeKey: AppNetworkImage.loadingKey,
);
