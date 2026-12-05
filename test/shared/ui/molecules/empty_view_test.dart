import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/shared/ui/molecules/empty_view.dart';

import '../../../helpers/ui_test_helpers.dart';

void main() {
  testWidgets('renders the search message with the current query', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      EmptyView(
        title: AppStrings.emptyTitle,
        message: AppStrings.emptySearchMessage('zzz'),
      ),
    );

    expect(find.text('No se encontraron razas para "zzz"'), findsOneWidget);
    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
    expect(find.text(AppStrings.emptySearchHint), findsNothing);
  });

  testWidgets('renders an optional action and calls it once', (tester) async {
    var actions = 0;

    await pumpSharedUi(
      tester,
      EmptyView(
        title: AppStrings.emptyTitle,
        message: AppStrings.emptySearchMessage('zzz'),
        actionLabel: AppStrings.retryActionLabel,
        onAction: () => actions++,
      ),
    );

    await tester.tap(find.text(AppStrings.retryActionLabel));
    await tester.pumpAndSettle();

    expect(actions, 1);
  });

  testWidgets('omits the action when none is given', (tester) async {
    await pumpSharedUi(
      tester,
      EmptyView(
        title: AppStrings.emptyTitle,
        message: AppStrings.emptySearchMessage('zzz'),
      ),
    );

    expect(find.byType(TextButton), findsNothing);
  });
}
