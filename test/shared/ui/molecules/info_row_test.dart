import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';

import '../../../helpers/ui_test_helpers.dart';

Widget _stacked({String? value}) => SizedBox(
  width: 160,
  child: InfoRow(label: AppStrings.originLabel, value: value),
);

Widget _inline({String? value}) => SizedBox(
  width: 320,
  child: InfoRow(
    label: AppStrings.intelligenceLabel,
    value: value,
    layout: InfoRowLayout.inline,
  ),
);

void main() {
  testWidgets('renders the label and the value', (tester) async {
    await pumpSharedUi(tester, _stacked(value: 'Egypt'));

    expect(find.text(AppStrings.originLabel), findsOneWidget);
    expect(find.text('Egypt'), findsOneWidget);
    expect(find.text(AppStrings.emptyValue), findsNothing);
  });

  testWidgets('a null value renders the em dash instead of null', (
    tester,
  ) async {
    await pumpSharedUi(tester, _stacked());

    expect(find.text(AppStrings.originLabel), findsOneWidget);
    expect(find.text(AppStrings.emptyValue), findsOneWidget);
    expect(find.text('null'), findsNothing);
  });

  testWidgets('an empty value renders the em dash', (tester) async {
    await pumpSharedUi(tester, _stacked(value: ''));

    expect(find.text(AppStrings.emptyValue), findsOneWidget);
  });

  testWidgets('the stacked row keeps the data row height without a value', (
    tester,
  ) async {
    await pumpSharedUi(tester, _stacked(value: 'Egypt'));
    final withValue = tester.getSize(find.byType(InfoRow));

    await pumpSharedUi(tester, _stacked());
    final withoutValue = tester.getSize(find.byType(InfoRow));

    expect(withValue.height, AppSpacing.dataRowHeight);
    expect(withoutValue.height, withValue.height);
  });

  testWidgets('the inline row puts the value on the right', (tester) async {
    await pumpSharedUi(tester, _inline(value: '5'));

    final label = tester.getTopLeft(find.text(AppStrings.intelligenceLabel));
    final value = tester.getTopLeft(find.text('5'));
    final size = tester.getSize(find.byType(InfoRow));

    expect(label.dx, lessThan(value.dx));
    expect(size.height, AppSpacing.dataRowHeight);
  });

  testWidgets('the inline row keeps its height when the value is missing', (
    tester,
  ) async {
    await pumpSharedUi(tester, _inline(value: '5'));
    final withValue = tester.getSize(find.byType(InfoRow));

    await pumpSharedUi(tester, _inline());
    final withoutValue = tester.getSize(find.byType(InfoRow));

    expect(withoutValue.height, withValue.height);
    expect(withoutValue.height, AppSpacing.dataRowHeight);
  });
}
