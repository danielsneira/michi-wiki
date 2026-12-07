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

  testWidgets('Retry invokes onRetry exactly once', (tester) async {
    var retries = 0;
    await pumpError(tester, const NetworkException(), onRetry: () => retries++);

    await tester.tap(find.text(AppStrings.retryActionLabel));
    await tester.pumpAndSettle();

    expect(retries, 1);
  });
}
