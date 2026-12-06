import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/molecules/empty_view.dart';

/// Zero results: no cards, the query quoted back and the hint line, which never
/// promises a country search because the filter only looks at the breed name.
///
/// The hint line belongs to a query that found no match. An empty payload with
/// an empty query is not a search result, so that branch shows the title alone.
class BreedsEmptyState extends StatelessWidget {
  const BreedsEmptyState({required this.query, super.key});

  /// Stabilised search text the list was filtered with.
  final String query;

  @override
  Widget build(BuildContext context) {
    // An empty payload with an empty query is not a search result; it can only
    // come from a fake or from an unexpectedly empty response. Suggesting a
    // different spelling would answer a search nobody made.
    if (query.isEmpty) return const _NoBreedsTitle();
    return Center(
      child: EmptyView(
        title: AppStrings.emptySearchMessage(query),
        message: AppStrings.emptySearchHint,
      ),
    );
  }
}

/// The `emptyTitle` line of an empty payload, with no message under it.
class _NoBreedsTitle extends StatelessWidget {
  const _NoBreedsTitle();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    // One live region, like `EmptyView`: the state is announced once.
    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.space24),
        child: Semantics(
          liveRegion: true,
          child: Text(
            AppStrings.emptyTitle,
            textAlign: TextAlign.center,
            style: typography.body.copyWith(color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}
