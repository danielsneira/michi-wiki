import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/splash/presentation/splash_screen.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) =>
            _platformPage(context, state, const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.breeds,
        pageBuilder: (context, state) =>
            _platformPage(context, state, const LandingScreen()),
      ),
      GoRoute(
        path: AppRoutes.breedDetailPattern,
        pageBuilder: (context, state) => _platformPage(
          context,
          state,
          BreedDetailScreen(id: state.pathParameters['id'] ?? ''),
        ),
      ),
    ],
    errorBuilder: (context, state) => const _RouteErrorView(),
  );
}

/// The native page transition, so the iOS edge swipe that goes back works.
///
/// The platform is read from the theme, so a test can override it without touching
/// the host.
Page<void> _platformPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  if (Theme.of(context).platform == TargetPlatform.iOS) {
    return CupertinoPage<void>(key: state.pageKey, child: child);
  }
  return MaterialPage<void>(key: state.pageKey, child: child);
}

class _RouteErrorView extends StatelessWidget {
  const _RouteErrorView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: Center(child: Text(AppStrings.notFoundMessage))),
    );
  }
}
