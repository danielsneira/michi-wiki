import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';

import '../../../helpers/ui_test_helpers.dart';

void main() {
  Future<void> pumpError(
    WidgetTester tester,
    AppException exception, {
    VoidCallback? onRetry,
  }) {
    return pumpSharedUi(
      tester,
      ErrorView(exception: exception, onRetry: onRetry ?? () {}),
    );
  }

  testWidgets('a network failure shows the network message', (tester) async {
    await pumpError(tester, const NetworkException());

    expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
    expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
  });

  testWidgets('a server failure shows the generic server message', (
    tester,
  ) async {
    await pumpError(tester, const ServerException(500));

    expect(find.text(AppStrings.errorServerMessage), findsOneWidget);
    expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
  });

  testWidgets('a 403 shows the authentication message', (tester) async {
    await pumpError(tester, const ServerException(403));

    expect(find.text(AppStrings.errorAuthMessage), findsOneWidget);
    expect(find.text(AppStrings.errorServerMessage), findsNothing);
  });

  testWidgets('a parse failure shows the parse message', (tester) async {
    await pumpError(tester, const ParseException());

    expect(find.text(AppStrings.errorParseMessage), findsOneWidget);
  });

  testWidgets('Retry invokes onRetry exactly once', (tester) async {
    var retries = 0;
    await pumpError(tester, const NetworkException(), onRetry: () => retries++);

    await tester.tap(find.text(AppStrings.retryActionLabel));
    await tester.pumpAndSettle();

    expect(retries, 1);
  });
}
