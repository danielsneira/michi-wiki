import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// The breed photo: reserves its box, draws the placeholder when there is no url
/// and asks the injected [NetworkImageFactory] for the [ImageProvider], so a widget
/// test mounts it with a fake factory and never opens the network.
///
/// No url paints the placeholder, a download in progress paints the static cat, and a
/// failed download paints that same cat at full emphasis — a breed without a photo is
/// not a photo that failed. [prefetchNext] also warms [nextImageUrl].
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

  final BoxFit fit;

  /// Photo of the next breed in reading order, warmed ahead by this widget.
  final String? nextImageUrl;

  /// Whether the next photo may be warmed ahead: off by default, the grid turns it on.
  final bool prefetchNext;

  /// Key of the placeholder drawn when there is no url.
  static const Key placeholderKey = Key('app-network-image-placeholder');

  /// Key of the fallback drawn when the url exists and its download failed.
  static const Key failedImageKey = Key('app-network-image-failed');

  /// Key of the static skeleton drawn while the photo downloads.
  static const Key loadingKey = Key('app-network-image-loading');

  /// The splash artwork, drawn in the box when no url exists: 41 of the 107 breeds
  /// carry no `image`, and a flat plane read as a broken photo.
  static const String placeholderIllustration = photoIllustrationAsset;

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  final Set<String> _warmedUrls = <String>{};

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) {
      return const PhotoIllustration(planeKey: AppNetworkImage.placeholderKey);
    }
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
          // `frame` is null until the first frame is ready: the one signal every
          // provider reports, unlike a chunk event.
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

  /// Warms the next photo at most once per url. A failure is swallowed on purpose: the
  /// warmer is only an optimisation.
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

  /// Decodes at the painted size, not the origin size: 320 logical pixels on a
  /// 3x screen request 960 physical pixels (capped at 1080).
  static int _decodedWidth(BuildContext context, double? logicalWidth) {
    if (logicalWidth == null) return networkImageMaxCacheWidth;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final pixels = (logicalWidth * devicePixelRatio).round();
    return math.min(math.max(pixels, 1), networkImageMaxCacheWidth);
  }
}

/// What the photo paints around its first frame: a cache hit at once; otherwise the
/// static illustration until the frame arrives, then a fade over `motion_fast`.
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

/// A photo still downloading: the plane carrying the splash cat, no spinner and no
/// shimmer, so an empty box never reads as a loaded photo.
const Widget _loadingSkeleton = PhotoIllustration(
  planeKey: AppNetworkImage.loadingKey,
);
