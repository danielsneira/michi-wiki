import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// First screen: the app name and the cat illustration over a white surface.
///
/// It waits [AppDurations.splash] and then replaces itself with the landing.
/// No providers and no network: the illustration is a bundled asset.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const String _logoAsset = 'assets/images/gato-splash.png';
  static const double _logoWidth = 120;
  static const Key _logoKey = Key('splash-logo');

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(AppDurations.splash, _goToBreeds);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goToBreeds() {
    if (!mounted) return;
    context.go(AppRoutes.breeds);
  }

  @override
  Widget build(BuildContext context) {
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppStrings.appTitle, style: typography.display),
              const SizedBox(height: AppSpacing.space8),
              Image.asset(
                _logoAsset,
                key: _logoKey,
                width: _logoWidth,
                fit: BoxFit.contain,
                // Decorative: the screen reader reads the product name above,
                // not an asset path.
                excludeFromSemantics: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
