import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/features/breeds/application/breed_detail_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_detail_info.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/failure_notice.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The breed detail: a fixed photo on top, only the data scrolls.
///
/// The breed comes from [breedDetailProvider], which asks `GET /breeds/{id}`; the record
/// the list already loaded is painted while that read is in flight and if it fails,
/// because it is the breed the user tapped. A failure that finds a seed becomes a
/// [FailureNotice] under the sheet instead of taking the data away.
class BreedDetailScreen extends ConsumerWidget {
  const BreedDetailScreen({super.key, required this.id});

  final String id;

  /// The detail endpoint answers an unknown id with `404 Breed not found`.
  static const int notFoundStatus = 404;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(breedDetailProvider(id));
    final imageFactory = ref.watch(networkImageFactoryProvider);
    final seeded = _seededBreed(ref, id);

    return detail.when(
      // A retry must show the indicator again instead of the stale error.
      skipLoadingOnRefresh: false,
      loading: () => seeded == null
          ? _stateShell(const AppLoadingIndicator())
          // Paint the breed already known in the layout the answer will use, so
          // nothing jumps when it lands.
          : _loaded(context, seeded, imageFactory),
      error: (error, stackTrace) {
        // A failed refresh keeps the record the list already had: an error screen would
        // take it away, and swallowing the failure would hide that the data is the
        // list's. A breed the server deleted cannot be fixed by a retry.
        if (seeded != null) {
          if (_isNotFound(error)) return _loaded(context, seeded, imageFactory);
          return _loaded(
            context,
            seeded,
            imageFactory,
            notice: FailureNotice(
              error: error,
              // The retry re-runs this read, never on its own: a `429` keeps it
              // disabled until its window ends.
              onRetry: () => ref.invalidate(breedDetailProvider(id)),
            ),
          );
        }
        if (_isNotFound(error)) {
          return _NotFoundView(onBack: () => _goBack(context));
        }
        return _stateShell(
          BreedsErrorState(
            error: error,
            onBack: () => _goBack(context),
            onRetry: () => ref.invalidate(breedDetailProvider(id)),
          ),
        );
      },
      data: (breed) => _loaded(context, breed, imageFactory),
    );
  }

  Widget _loaded(
    BuildContext context,
    Breed breed,
    NetworkImageFactory imageFactory, {
    Widget? notice,
  }) => _DetailLayout(
    breed: breed,
    imageFactory: imageFactory,
    notice: notice,
    onBack: () => _goBack(context),
  );

  /// The record the list already holds for [id], or `null` when it has none. Watched
  /// here and not in the provider: a deep link can mount before the list lands.
  static Breed? _seededBreed(WidgetRef ref, String id) {
    final state = ref.watch(breedsNotifierProvider).value;
    for (final breed in state?.items ?? const <Breed>[]) {
      if (breed.id == id) return breed;
    }
    return null;
  }

  static bool _isNotFound(Object error) =>
      error is ServerException && error.statusCode == notFoundStatus;

  /// `min(fraction, cap)` clipped so the info zone always keeps
  /// [AppSpacing.detailInfoMin]: the photo gives way, never the information.
  static double photoHeightFor(
    double availableHeight,
    Orientation orientation,
  ) {
    final landscape = orientation == Orientation.landscape;
    final fraction = landscape
        ? AppSpacing.detailImageFractionLandscape
        : AppSpacing.detailImageFraction;
    final cap = landscape
        ? AppSpacing.detailImageMaxLandscape
        : AppSpacing.detailImageMax;
    final available = math.max<double>(0, availableHeight);
    final wanted = math.min<double>(available * fraction, cap);
    final budget =
        available - AppSpacing.topBarHeight - AppSpacing.detailInfoMin;
    return math.max<double>(
      0,
      math.min<double>(wanted, math.max<double>(0, budget)),
    );
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.breeds);
  }
}

/// The loaded layout: bar, fixed photo, scrollable sheet and, under it, the
/// notice of a refresh that did not land.
///
/// The notice is a child **after** the sheet, never a replacement for it, so the
/// photo keeps its height and the rows keep their offsets.
class _DetailLayout extends StatelessWidget {
  const _DetailLayout({
    required this.breed,
    required this.imageFactory,
    required this.onBack,
    this.notice,
  });

  final Breed breed;
  final NetworkImageFactory imageFactory;
  final VoidCallback onBack;

  /// Notice of a failed refresh, or `null`.
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final photoHeight = BreedDetailScreen.photoHeightFor(
              constraints.maxHeight,
              MediaQuery.orientationOf(context),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTopBar(
                  title: breed.name,
                  titleStyle: typography.headline.copyWith(
                    color: colors.onSurface,
                  ),
                  onBack: onBack,
                ),
                SizedBox(
                  height: photoHeight,
                  width: double.infinity,
                  child: _DetailPhoto(breed: breed, imageFactory: imageFactory),
                ),
                Expanded(
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(
                      context,
                    ).copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      child: BreedDetailInfo(breed: breed),
                    ),
                  ),
                ),
                ?notice,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Surface, safe area and a centred child: the states that are not the sheet.
Widget _stateShell(Widget child) => Scaffold(
  body: SafeArea(child: Center(child: child)),
);

/// The fixed photo zone. With no url the placeholder leaves the semantics tree
/// instead of being described: a reader told "photo of breed X" would look for a
/// photo that does not exist.
class _DetailPhoto extends StatelessWidget {
  const _DetailPhoto({required this.breed, required this.imageFactory});

  final Breed breed;
  final NetworkImageFactory imageFactory;

  @override
  Widget build(BuildContext context) {
    final url = breed.imageUrl;
    final image = AppNetworkImage(imageUrl: url, imageFactory: imageFactory);
    if (url == null || url.isEmpty) return ExcludeSemantics(child: image);

    return Semantics(
      container: true,
      image: true,
      label: AppStrings.photoSemanticsLabel(breed.name),
      child: image,
    );
  }
}

/// The loaded list has no breed with the requested id.
class _NotFoundView extends StatelessWidget {
  const _NotFoundView({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    return _stateShell(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Announced when it appears; the action stays its own node.
          Semantics(
            liveRegion: true,
            child: const Text(
              AppStrings.notFoundMessage,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: spacing.space8),
          TextButton(
            onPressed: onBack,
            child: const Text(AppStrings.backActionLabel),
          ),
        ],
      ),
    );
  }
}
