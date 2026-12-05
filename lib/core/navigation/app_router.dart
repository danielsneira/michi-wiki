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
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.breeds,
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.breedDetailPattern,
        builder: (context, state) =>
            BreedDetailScreen(id: state.pathParameters['id'] ?? ''),
      ),
    ],
    errorBuilder: (context, state) => const _RouteErrorView(),
  );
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
