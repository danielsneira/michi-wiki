import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'network_image_factory.g.dart';

/// Hard cap for a decoded photo width, in physical pixels.
///
/// The CDN accepts no size parameters and a real breed photo is 3114 px wide:
/// without this cap a three column grid decodes three origin-sized bitmaps.
const int networkImageMaxCacheWidth = 1080;

/// Builds the [ImageProvider] for a remote photo.
///
/// [memCacheWidth] is the decoded width in physical pixels; the caller derives
/// it from the logical width it paints. Tests replace this with a
/// [MemoryImage] factory so no widget test opens a socket.
typedef NetworkImageFactory =
    ImageProvider Function(String url, {int? memCacheWidth});

/// Default factory: decodes through the disk cache at the requested width.
ImageProvider defaultNetworkImageFactory(String url, {int? memCacheWidth}) {
  final requested = memCacheWidth;
  return CachedNetworkImageProvider(
    url,
    maxWidth: requested == null
        ? null
        : math.min(math.max(requested, 1), networkImageMaxCacheWidth),
  );
}

/// The image loading injection point. Only screens read it; widgets receive
/// the factory by constructor.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the choice is a
/// constant, not a resource, and a screen rebuilt by a search must not rebuild
/// it.
@Riverpod(keepAlive: true)
NetworkImageFactory networkImageFactory(Ref ref) => defaultNetworkImageFactory;
