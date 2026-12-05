import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';

/// Placeholder detail screen: PR-09 replaces it with the real breed detail.
///
/// Until then every id renders the not-found state with a way back, so the
/// route is never blank.
class BreedDetailScreen extends StatelessWidget {
  const BreedDetailScreen({super.key, required this.id});

  final String id;

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.breeds);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(AppStrings.notFoundMessage),
              const SizedBox(height: AppSpacing.space8),
              TextButton(
                onPressed: () => _goBack(context),
                child: const Text(AppStrings.backActionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
