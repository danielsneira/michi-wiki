import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// No url paints the placeholder, a failed download paints the same illustration at
/// full emphasis: a breed without a photo is not a photo that failed.
class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage({
    required this.imageUrl,
    required this.imageFactory,
    this.fit = BoxFit.cover,
    this.nextImageUrl,
    this.prefetchNext = false,
    super.key,
  });

  final String? imageUrl;

  final NetworkImageFactory imageFactory;

  final BoxFit fit;

  final String? nextImageUrl;

  final bool prefetchNext;

  static const Key placeholderKey = Key('app-network-image-placeholder');

  static const Key failedImageKey = Key('app-network-image-failed');

  static const Key loadingKey = Key('app-network-image-loading');

  /// 41 of the 107 breeds carry no `image`, and a flat plane reads as a broken photo.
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

  /// Warms the next photo at most once per url. A failure is swallowed on purpose:
  /// the warmer is only an optimisation.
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

  /// A 320 logical pixel box on a 3x screen requests 960 physical pixels, never the
  /// 3114 pixel original.
  static int _decodedWidth(BuildContext context, double? logicalWidth) {
    if (logicalWidth == null) return networkImageMaxCacheWidth;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final pixels = (logicalWidth * devicePixelRatio).round();
    return math.min(math.max(pixels, 1), networkImageMaxCacheWidth);
  }
}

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

const double _hiddenOpacity = 0;
const double _visibleOpacity = 1;

const Widget _loadingSkeleton = PhotoIllustration(
  planeKey: AppNetworkImage.loadingKey,
);
