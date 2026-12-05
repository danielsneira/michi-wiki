import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/splash/presentation/splash_screen.dart';

/// Builds the app's route table.
///
/// This is the only place in the repo where a route is declared: adding a
/// destination touches this file and `app_routes.dart`, nothing else.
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

/// The platform's own page transition: [CupertinoPage] on iOS, so the edge
/// swipe that goes back is the native one, and [MaterialPage] otherwise.
///
/// This file is the one documented exception to the `adaptive.dart` rule: the
/// transition belongs to the page, which is built here and nowhere else. The
/// platform is read from the theme, so a test can override it without touching
/// the host, and the paths in `app_routes.dart` do not change.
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

/// Shown for any location that matches no route: never a blank screen.
class _RouteErrorView extends StatelessWidget {
  const _RouteErrorView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: Center(child: Text(AppStrings.notFoundMessage))),
    );
  }
}
