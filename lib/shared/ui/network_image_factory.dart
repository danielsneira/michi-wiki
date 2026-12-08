import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'network_image_factory.g.dart';

/// The CDN accepts no size parameters and a real breed photo is 3114 px wide: a
/// three column grid would decode three origin-sized bitmaps.
const int networkImageMaxCacheWidth = 1080;

/// Tests replace this with a `MemoryImage` factory so no widget test opens a socket.
typedef NetworkImageFactory =
    ImageProvider Function(String url, {int? memCacheWidth});

ImageProvider defaultNetworkImageFactory(String url, {int? memCacheWidth}) {
  final requested = memCacheWidth;
  return CachedNetworkImageProvider(
    url,
    maxWidth: requested == null
        ? null
        : math.min(math.max(requested, 1), networkImageMaxCacheWidth),
  );
}

@Riverpod(keepAlive: true)
NetworkImageFactory networkImageFactory(Ref ref) => defaultNetworkImageFactory;
