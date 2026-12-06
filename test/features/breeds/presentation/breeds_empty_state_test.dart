import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';

import '../../../helpers/ui_test_helpers.dart';

void main() {
  group('empty payload', () {
    testWidgets('an empty query shows the title and no spelling hint', (
      tester,
    ) async {
      // Nothing was searched: the spelling hint belongs to a query that found
      // no match, so an empty payload must not suggest checking the spelling.
      await pumpSharedUi(tester, const BreedsEmptyState(query: ''));

      expect(find.text(AppStrings.emptyTitle), findsOneWidget);
      expect(find.text(AppStrings.emptySearchHint), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('zero results for a query', () {
    testWidgets('the query is quoted and the spelling hint follows', (
      tester,
    ) async {
      await pumpSharedUi(tester, const BreedsEmptyState(query: 'Persa'));

      expect(find.text(AppStrings.emptySearchMessage('Persa')), findsOneWidget);
      expect(find.text(AppStrings.emptySearchHint), findsOneWidget);
      expect(find.text(AppStrings.emptyTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
