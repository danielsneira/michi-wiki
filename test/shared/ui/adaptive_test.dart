import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

import '../../helpers/ui_test_helpers.dart';

void main() {
  testWidgets('isCupertino is true when the theme platform is iOS', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      Builder(builder: (context) => Text('cupertino: ${isCupertino(context)}')),
      platform: TargetPlatform.iOS,
    );

    expect(find.text('cupertino: true'), findsOneWidget);
  });

  testWidgets('isCupertino is false when the theme platform is Android', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      Builder(builder: (context) => Text('cupertino: ${isCupertino(context)}')),
    );

    expect(find.text('cupertino: false'), findsOneWidget);
  });

  testWidgets('the top bar renders the Cupertino bar on iOS', (tester) async {
    var backs = 0;
    await pumpSharedUi(
      tester,
      AppTopBar(title: 'Siamés', onBack: () => backs++),
      platform: TargetPlatform.iOS,
    );

    expect(find.byType(CupertinoNavigationBar), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Siamés'), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();

    expect(backs, 1);
  });

  testWidgets('the top bar renders the Material bar on Android', (
    tester,
  ) async {
    var backs = 0;
    await pumpSharedUi(
      tester,
      AppTopBar(title: 'Siamés', onBack: () => backs++),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(CupertinoNavigationBar), findsNothing);
    expect(find.text('Siamés'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(backs, 1);
  });
}
