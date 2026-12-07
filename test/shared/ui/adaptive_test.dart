import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

import '../../helpers/ui_test_helpers.dart';

const Key _fieldKey = Key('search-field');
const Key _clearKey = Key('search-clear');
const Key _scrollKey = Key('refresh-scroll');

/// Records the haptic feedback the framework sends over the platform channel,
/// so a test asserts the exact feedback of an action, not just that something
/// happened.
final class HapticRecorder {
  HapticRecorder() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, _record);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  /// Arguments of every `HapticFeedback.vibrate` call, in order.
  final List<String> calls = <String>[];

  Future<Object?> _record(MethodCall call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      calls.add(call.arguments as String);
    }
    return null;
  }
}

/// Hosts [AppSearchField] the way the landing does: the screen owns the
/// controller, the focus node and the clear-visibility flag.
class _SearchHarness extends StatefulWidget {
  const _SearchHarness({required this.changes, required this.cleared});

  final List<String> changes;
  final List<int> cleared;

  @override
  State<_SearchHarness> createState() => _SearchHarnessState();
}

class _SearchHarnessState extends State<_SearchHarness> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    widget.changes.add(value);
    setState(() => _hasText = value.isNotEmpty);
  }

  void _clear() {
    _controller.clear();
    widget.cleared.add(1);
    setState(() => _hasText = false);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return AppSearchField(
      fieldKey: _fieldKey,
      clearButtonKey: _clearKey,
      controller: _controller,
      focusNode: _focusNode,
      onChanged: _handleChanged,
      onClear: _clear,
      showClearButton: _hasText,
    );
  }
}

/// Hosts the field over a page-sized tap target: an outside tap lands below
/// the field, which is what dismisses the keyboard.
class _TapOutsideHarness extends StatefulWidget {
  const _TapOutsideHarness({required this.focusNode});

  final FocusNode focusNode;

  @override
  State<_TapOutsideHarness> createState() => _TapOutsideHarnessState();
}

class _TapOutsideHarnessState extends State<_TapOutsideHarness> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppSearchField(
        fieldKey: _fieldKey,
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: (_) {},
        onClear: () {},
        showClearButton: false,
      ),
      const Expanded(child: SizedBox.expand()),
    ],
  );
}

/// A pull down slow enough that both refresh branches arm their threshold: a
/// single synthetic move is not always enough for the scroll view to accept the
/// drag.
Future<void> pullDown(WidgetTester tester, Finder finder) async {
  final rect = tester.getRect(finder);
  final gesture = await tester.startGesture(
    Offset(rect.center.dx, rect.top + 20),
  );
  await gesture.moveBy(const Offset(0, 250));
  await tester.pump();
  await gesture.moveBy(const Offset(0, 250));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

/// Enough rows that the sliver list overflows the 800 px test surface, so the
/// pull gesture really overscrolls.
List<Widget> _rows() => [
  SliverList.builder(
    itemCount: 40,
    itemBuilder: (context, index) =>
        SizedBox(height: 80, child: Text('item $index')),
  ),
];

/// A back action for the const [AppErrorDialog] below: a top level function is
/// the only callback a const expression can reference.
void _noop() {}

void main() {
  group('isCupertino', () {
    testWidgets('is true when the theme platform is iOS', (tester) async {
      await pumpSharedUi(
        tester,
        Builder(
          builder: (context) => Text('cupertino: ${isCupertino(context)}'),
        ),
        platform: TargetPlatform.iOS,
      );

      expect(find.text('cupertino: true'), findsOneWidget);
    });

    testWidgets('is false when the theme platform is Android', (tester) async {
      await pumpSharedUi(
        tester,
        Builder(
          builder: (context) => Text('cupertino: ${isCupertino(context)}'),
        ),
      );

      expect(find.text('cupertino: false'), findsOneWidget);
    });
  });

  group('top bar', () {
    testWidgets('renders the Cupertino bar with the component back on iOS', (
      tester,
    ) async {
      var backs = 0;
      await pumpSharedUi(
        tester,
        AppTopBar(title: 'Siamés', onBack: () => backs++),
        platform: TargetPlatform.iOS,
        center: false,
      );

      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(CupertinoNavigationBarBackButton), findsOneWidget);
      expect(find.text('Siamés'), findsOneWidget);

      await tester.tap(find.byType(CupertinoNavigationBarBackButton));
      await tester.pumpAndSettle();

      expect(backs, 1);
    });

    testWidgets('renders the Material bar with the automatic back on Android', (
      tester,
    ) async {
      var backs = 0;
      await pumpSharedUi(
        tester,
        AppTopBar(title: 'Siamés', onBack: () => backs++),
        center: false,
      );

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(CupertinoNavigationBar), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('Siamés'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(backs, 1);
    });

    testWidgets('applies the title text style on both platforms', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        await pumpSharedUi(
          tester,
          const AppTopBar(title: 'Siamés', titleStyle: TextStyle(fontSize: 42)),
          platform: platform,
          center: false,
        );

        final title = tester.widget<Text>(find.text('Siamés'));
        expect(title.style?.fontSize, 42, reason: 'title style on $platform');
      }
    });
  });

  group('search field', () {
    testWidgets('is the Cupertino field on iOS and clears its own text', (
      tester,
    ) async {
      final changes = <String>[];
      final cleared = <int>[];
      await pumpSharedUi(
        tester,
        _SearchHarness(changes: changes, cleared: cleared),
        platform: TargetPlatform.iOS,
      );

      expect(find.byType(CupertinoSearchTextField), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(AppStrings.searchHint), findsOneWidget);
      expect(find.byKey(_clearKey), findsNothing);

      await tester.enterText(find.byKey(_fieldKey), 'siam');
      await tester.pump();

      expect(changes, ['siam']);
      expect(find.byKey(_clearKey), findsOneWidget);

      await tester.tap(find.byKey(_clearKey));
      await tester.pumpAndSettle();

      expect(cleared, [1]);
      expect(find.text('siam'), findsNothing);
      expect(find.byKey(_clearKey), findsNothing);
    });

    testWidgets('is the Material field on Android and clears its own text', (
      tester,
    ) async {
      final changes = <String>[];
      final cleared = <int>[];
      await pumpSharedUi(
        tester,
        _SearchHarness(changes: changes, cleared: cleared),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(CupertinoSearchTextField), findsNothing);
      expect(find.text(AppStrings.searchHint), findsOneWidget);
      expect(find.byKey(_clearKey), findsNothing);

      await tester.enterText(find.byKey(_fieldKey), 'siam');
      await tester.pump();

      expect(changes, ['siam']);
      expect(find.byKey(_clearKey), findsOneWidget);

      await tester.tap(find.byKey(_clearKey));
      await tester.pumpAndSettle();

      expect(cleared, [1]);
      expect(find.text('siam'), findsNothing);
      expect(find.byKey(_clearKey), findsNothing);
    });

    testWidgets('clearing fires a selection click once on either platform', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        final haptics = HapticRecorder();
        final changes = <String>[];
        final cleared = <int>[];
        await pumpSharedUi(
          tester,
          _SearchHarness(changes: changes, cleared: cleared),
          platform: platform,
        );

        await tester.enterText(find.byKey(_fieldKey), 'siam');
        await tester.pump();

        await tester.tap(find.byKey(_clearKey));
        await tester.pumpAndSettle();

        // Design system §5: `selección al tocar el botón de limpiar`.
        expect(haptics.calls, <String>[
          'HapticFeedbackType.selectionClick',
        ], reason: 'feedback on $platform');
        expect(cleared, [
          1,
        ], reason: 'the action still fires once on $platform');
      }
    });

    testWidgets('tapping outside the field drops the focus on both platforms', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        await pumpSharedUi(
          tester,
          _TapOutsideHarness(focusNode: focusNode),
          platform: platform,
          center: false,
        );

        await tester.tap(find.byKey(_fieldKey));
        await tester.pump();
        expect(
          focusNode.hasFocus,
          isTrue,
          reason: 'focus after tapping the input on $platform',
        );

        // Inside the page and outside the input: the keyboard goes away.
        await tester.tapAt(const Offset(200, 700));
        await tester.pump();

        expect(
          focusNode.hasFocus,
          isFalse,
          reason: 'focus after tapping outside the input on $platform',
        );
      }
    });

    testWidgets('typing fires no feedback on either platform', (tester) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        final haptics = HapticRecorder();
        final changes = <String>[];
        final cleared = <int>[];
        await pumpSharedUi(
          tester,
          _SearchHarness(changes: changes, cleared: cleared),
          platform: platform,
        );

        await tester.enterText(find.byKey(_fieldKey), 'siam');
        await tester.pump();

        expect(haptics.calls, isEmpty, reason: 'typing on $platform');
      }
    });
  });

  group('loading indicator', () {
    testWidgets('is the Cupertino spinner on iOS', (tester) async {
      await pumpSharedUi(
        tester,
        const AppLoadingIndicator(),
        platform: TargetPlatform.iOS,
      );

      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('is the Material spinner on Android', (tester) async {
      await pumpSharedUi(tester, const AppLoadingIndicator());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
    });
  });

  group('refresh control', () {
    testWidgets('is the Cupertino sliver control on iOS and refreshes', (
      tester,
    ) async {
      var refreshes = 0;
      await pumpSharedUi(
        tester,
        AppRefreshControl(
          scrollKey: _scrollKey,
          onRefresh: () async => refreshes++,
          slivers: _rows(),
        ),
        platform: TargetPlatform.iOS,
        center: false,
      );

      final scroll = tester.widget<CustomScrollView>(find.byKey(_scrollKey));
      expect(scroll.slivers.first, isA<CupertinoSliverRefreshControl>());
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(find.text('item 0'), findsOneWidget);

      await pullDown(tester, find.byKey(_scrollKey));

      expect(refreshes, 1);
    });

    testWidgets('is the Material indicator on Android and refreshes', (
      tester,
    ) async {
      var refreshes = 0;
      await pumpSharedUi(
        tester,
        AppRefreshControl(
          scrollKey: _scrollKey,
          onRefresh: () async => refreshes++,
          slivers: _rows(),
        ),
        center: false,
      );

      expect(find.byType(RefreshIndicator), findsOneWidget);
      final scroll = tester.widget<CustomScrollView>(find.byKey(_scrollKey));
      expect(
        scroll.slivers.whereType<CupertinoSliverRefreshControl>(),
        isEmpty,
      );
      expect(find.text('item 0'), findsOneWidget);

      await pullDown(tester, find.byKey(_scrollKey));

      expect(refreshes, 1);
    });
  });

  group('error dialog', () {
    testWidgets('is the Cupertino alert on iOS and retries once', (
      tester,
    ) async {
      var retries = 0;
      await pumpSharedUi(
        tester,
        AppErrorDialog(
          message: AppStrings.errorNetworkMessage,
          onRetry: () => retries++,
        ),
        platform: TargetPlatform.iOS,
      );

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('is the Material alert on Android and retries once', (
      tester,
    ) async {
      var retries = 0;
      await pumpSharedUi(
        tester,
        AppErrorDialog(
          message: AppStrings.errorNetworkMessage,
          onRetry: () => retries++,
        ),
      );

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('a disabled action does nothing on either platform', (
      tester,
    ) async {
      var retries = 0;

      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        await pumpSharedUi(
          tester,
          AppErrorDialog(
            message: AppStrings.rateLimitMessage(42),
            onRetry: () => retries++,
            retryEnabled: false,
          ),
          platform: platform,
        );

        expect(find.text(AppStrings.retryActionLabel), findsOneWidget);

        await tester.tap(find.text(AppStrings.retryActionLabel));
        await tester.pumpAndSettle();

        expect(retries, 0, reason: 'the action is disabled on $platform');
      }
    });

    testWidgets('the dialog offers a back action when the caller passes one', (
      tester,
    ) async {
      var backs = 0;
      await pumpSharedUi(
        tester,
        AppErrorDialog(
          message: AppStrings.errorNetworkMessage,
          onRetry: () {},
          onBack: () => backs++,
        ),
      );

      expect(find.text(AppStrings.backActionLabel), findsOneWidget);

      await tester.tap(find.text(AppStrings.backActionLabel));
      await tester.pumpAndSettle();

      expect(backs, 1);
    });

    testWidgets('a null retry omits the action on both platforms', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        await pumpSharedUi(
          tester,
          const AppErrorDialog(
            message: AppStrings.errorAuthMessage,
            onRetry: null,
            onBack: _noop,
          ),
          platform: platform,
        );

        expect(
          find.text(AppStrings.errorAuthMessage),
          findsOneWidget,
          reason: 'the message is the whole state on $platform',
        );
        // Omitted, not disabled: there is no control to tap and no affordance
        // suggesting that tapping would help.
        expect(
          find.text(AppStrings.retryActionLabel),
          findsNothing,
          reason: 'the action is absent on $platform',
        );
        expect(find.byType(TextButton), findsNothing);
        expect(find.byType(CupertinoDialogAction), findsOneWidget);
        expect(find.text(AppStrings.backActionLabel), findsOneWidget);
      }
    });
  });
}
