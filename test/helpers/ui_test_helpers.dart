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
///
/// [center] defaults to true for single widgets; pass false for pieces that
/// need the full body, such as a bar or a scroll view.
Future<void> pumpSharedUi(
  WidgetTester tester,
  Widget child, {
  TargetPlatform platform = TargetPlatform.android,
  Size surfaceSize = const Size(400, 800),
  double devicePixelRatio = 1,
  bool center = true,
  bool disableAnimations = false,
  double textScale = 1,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = surfaceSize * devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light.copyWith(platform: platform),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: center ? Center(child: child) : child),
        ),
      ),
    ),
  );
}
