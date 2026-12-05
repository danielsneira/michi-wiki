import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/shared/ui/molecules/empty_view.dart';

/// Zero results: no cards, the query quoted back and the hint line, which never
/// promises a country search because the filter only looks at the breed name.
class BreedsEmptyState extends StatelessWidget {
  const BreedsEmptyState({required this.query, super.key});

  /// Stabilised search text the list was filtered with.
  final String query;

  @override
  Widget build(BuildContext context) {
    // An empty payload with an empty query is not a search result; it can only
    // come from a fake or from an unexpectedly empty response.
    if (query.isEmpty) {
      return const Center(
        child: EmptyView(
          title: AppStrings.emptyTitle,
          message: AppStrings.emptySearchHint,
        ),
      );
    }
    return Center(
      child: EmptyView(
        title: AppStrings.emptySearchMessage(query),
        message: AppStrings.emptySearchHint,
      ),
    );
  }
}
