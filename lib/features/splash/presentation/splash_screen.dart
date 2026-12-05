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
///
/// The wordmark and the illustration fade and scale into place during
/// [AppDurations.splashEntrance], which is shorter than the wait, so the
/// entrance never delays the hand-over. When the platform asks for reduced
/// motion (`MediaQuery.disableAnimations`), the first frame is already the
/// final one and nothing ticks.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _logoAsset = 'assets/images/gato-splash.png';
  static const double _logoWidth = 120;
  static const double _entranceBeginScale = 0.92;
  static const double _entranceEndScale = 1;

  /// Progress the entrance ends at: the fade lands on full opacity and the
  /// reduced-motion path jumps straight to it.
  static const double _entranceComplete = 1;
  static const Key _logoKey = Key('splash-logo');
  static const Key _titleEntranceKey = Key('splash-title-entrance');
  static const Key _logoEntranceKey = Key('splash-logo-entrance');

  /// Where the illustration joins, as a fraction of the entrance: the delay
  /// token divided by the entrance token, so both come from `AppDurations`.
  static final double _illustrationStart =
      AppDurations.splashIllustrationDelay.inMicroseconds /
      AppDurations.splashEntrance.inMicroseconds;

  late final AnimationController _controller;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _titleScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  Timer? _timer;
  bool _entranceHandled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.splashEntrance,
      vsync: this,
    );
    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: AppDurations.decelerate,
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        _illustrationStart,
        _entranceComplete,
        curve: AppDurations.decelerate,
      ),
    );
    _titleScale = Tween<double>(
      begin: _entranceBeginScale,
      end: _entranceEndScale,
    ).animate(_titleOpacity);
    _logoScale = Tween<double>(
      begin: _entranceBeginScale,
      end: _entranceEndScale,
    ).animate(_logoOpacity);
    _timer = Timer(AppDurations.splash, _goToBreeds);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `MediaQuery` is only readable from here: the controller is started or
    // resolved once, on the first pass, and never again.
    if (_entranceHandled) return;
    _entranceHandled = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Reduced motion: the first frame is the final one, with no delay.
      _controller.value = _entranceComplete;
      return;
    }
    _controller.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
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
              _SplashEntrance(
                key: _titleEntranceKey,
                opacity: _titleOpacity,
                scale: _titleScale,
                child: Text(AppStrings.appTitle, style: typography.display),
              ),
              const SizedBox(height: AppSpacing.space8),
              _SplashEntrance(
                key: _logoEntranceKey,
                opacity: _logoOpacity,
                scale: _logoScale,
                child: Image.asset(
                  _logoAsset,
                  key: _logoKey,
                  width: _logoWidth,
                  fit: BoxFit.contain,
                  // Decorative: the screen reader reads the product name above,
                  // not an asset path.
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and scales one splash element into place.
class _SplashEntrance extends StatelessWidget {
  const _SplashEntrance({
    super.key,
    required this.opacity,
    required this.scale,
    required this.child,
  });

  final Animation<double> opacity;
  final Animation<double> scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: opacity,
      // Keep the product name in the accessibility tree from the first frame:
      // the screen reader announces it while it is still fading in.
      alwaysIncludeSemantics: true,
      child: ScaleTransition(scale: scale, child: child),
    );
  }
}
