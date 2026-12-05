import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// A valid 1x1 transparent PNG, used to build a [MemoryImage] without a socket.
final Uint8List onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

/// Hand-written [NetworkImageFactory]: records the request, never opens a socket.
final class FakeNetworkImageFactory {
  int callCount = 0;
  final List<String> requestedUrls = <String>[];
  final List<int?> requestedCacheWidths = <int?>[];

  ImageProvider call(String url, {int? memCacheWidth}) {
    callCount++;
    requestedUrls.add(url);
    requestedCacheWidths.add(memCacheWidth);
    return MemoryImage(onePixelPng);
  }
}

/// Mounts [child] in a [MaterialApp] with the real theme and **no**
/// `ProviderScope`: a widget that needs one fails here, which is the point.
Future<void> pumpSharedUi(
  WidgetTester tester,
  Widget child, {
  TargetPlatform platform = TargetPlatform.android,
  Size surfaceSize = const Size(400, 800),
  double devicePixelRatio = 1,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = surfaceSize * devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light.copyWith(platform: platform),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}
