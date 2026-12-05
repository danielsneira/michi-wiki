import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/shared/ui/molecules/empty_view.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

import '../../helpers/ui_test_helpers.dart';

/// One failure per [AppException] variant, with the copy the UI must render.
///
/// [AppException] is sealed, so a new variant is a compile error in the
/// production `switch`; this table is the expectation that switch is checked
/// against, one row per branch.
final List<(AppException, String)> _failureMessages = [
  (const NetworkException(), AppStrings.errorNetworkMessage),
  (const ServerException(403), AppStrings.errorAuthMessage),
  (const ServerException(500), AppStrings.errorServerMessage),
  (const ServerException(429), AppStrings.rateLimitMessage(0)),
  (const ParseException(), AppStrings.errorParseMessage),
];

const Breed _breed = Breed(
  id: 'emau',
  name: 'Egyptian Mau',
  description: 'A spotted cat.',
  temperament: 'Active',
  lifeSpan: '12-15',
  origin: 'Egypt',
  intelligence: 5,
  imageUrl: 'https://example.test/cat.jpg',
);

Widget _card() => SizedBox(
  width: 320,
  child: BreedCard(
    breed: _breed,
    imageFactory: FakeNetworkImageFactory().call,
    onOpen: (_) {},
    onMore: (_) {},
  ),
);

/// Widget files under `lib/`, the only place a state branch can be written.
Iterable<File> _libSources() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

void main() {
  group('error state', () {
    test('every failure gets its own message', () {
      final messages = <String>[];
      for (final (exception, expected) in _failureMessages) {
        expect(
          ErrorView.messageFor(exception),
          expected,
          reason: 'wrong copy for ${exception.runtimeType}',
        );
        messages.add(expected);
      }

      expect(
        messages.toSet(),
        hasLength(messages.length),
        reason: 'two failures share a message: the type is then not readable',
      );
    });

    testWidgets('each failure renders its own message and an action', (
      tester,
    ) async {
      for (final (exception, message) in _failureMessages) {
        await pumpSharedUi(
          tester,
          ErrorView(exception: exception, onRetry: () {}),
        );

        expect(
          find.text(message),
          findsOneWidget,
          reason: 'missing copy for ${exception.runtimeType}',
        );
        expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
        // Every failure offers an action: no state leaves the user stuck.
        expect(find.byType(TextButton), findsOneWidget);
      }
    });

    testWidgets('a 429 shows the countdown and disables Retry', (tester) async {
      var retries = 0;
      await pumpSharedUi(
        tester,
        ErrorView(
          exception: const ServerException(429),
          retryCooldownSeconds: 60,
          onRetry: () => retries++,
        ),
      );

      expect(find.text(AppStrings.rateLimitMessage(60)), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(retries, 0, reason: 'the action is disabled during the cooldown');
    });

    testWidgets('a 429 with no seconds left enables Retry', (tester) async {
      var retries = 0;
      await pumpSharedUi(
        tester,
        ErrorView(
          exception: const ServerException(429),
          retryCooldownSeconds: 0,
          onRetry: () => retries++,
        ),
      );

      expect(find.text(AppStrings.rateLimitMessage(0)), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('a failure that is not a 429 ignores the penalty', (
      tester,
    ) async {
      var retries = 0;
      await pumpSharedUi(
        tester,
        ErrorView(
          exception: const NetworkException(),
          retryCooldownSeconds: 42,
          onRetry: () => retries++,
        ),
      );

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('the detail failure offers a way back', (tester) async {
      var backs = 0;
      await pumpSharedUi(
        tester,
        ErrorView(
          exception: const NetworkException(),
          onRetry: () {},
          onBack: () => backs++,
        ),
      );

      expect(find.text(AppStrings.backActionLabel), findsOneWidget);

      await tester.tap(find.text(AppStrings.backActionLabel));
      await tester.pumpAndSettle();

      expect(backs, 1);
    });

    testWidgets('the failure is announced', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpSharedUi(
        tester,
        ErrorView(exception: const NetworkException(), onRetry: () {}),
      );

      expect(
        tester.getSemantics(find.text(AppStrings.errorNetworkMessage)),
        isSemantics(label: AppStrings.errorNetworkMessage, isLiveRegion: true),
      );

      semantics.dispose();
    });
  });

  group('empty state', () {
    testWidgets('a search without results has no retry action', (tester) async {
      await pumpSharedUi(
        tester,
        EmptyView(
          title: AppStrings.emptySearchMessage('zzz'),
          message: AppStrings.emptySearchHint,
        ),
      );

      expect(find.text(AppStrings.emptySearchMessage('zzz')), findsOneWidget);
      expect(find.text(AppStrings.emptySearchHint), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('the empty message is announced as it changes', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpSharedUi(
        tester,
        EmptyView(
          title: AppStrings.emptySearchMessage('zzz'),
          message: AppStrings.emptySearchHint,
        ),
      );

      final before = tester.getSemantics(find.text(AppStrings.emptySearchHint));
      expect(before, isSemantics(isLiveRegion: true));

      await pumpSharedUi(
        tester,
        EmptyView(
          title: AppStrings.emptySearchMessage('qqq'),
          message: AppStrings.emptySearchHint,
        ),
      );

      expect(
        tester.getSemantics(find.text(AppStrings.emptySearchHint)),
        isSemantics(isLiveRegion: true),
      );
      expect(find.text(AppStrings.emptySearchMessage('qqq')), findsOneWidget);

      semantics.dispose();
    });
  });

  group('accessibility', () {
    testWidgets('the breed name is a single header node', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpSharedUi(tester, _card());

      expect(find.bySemanticsLabel(_breed.name), findsOneWidget);
      expect(
        tester.getSemantics(find.text(_breed.name)),
        isSemantics(label: _breed.name, isHeader: true),
      );

      semantics.dispose();
    });

    testWidgets('Más... is a button with its own label', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpSharedUi(tester, _card());

      expect(
        tester.getSemantics(find.text(AppStrings.moreActionLabel)),
        isSemantics(label: AppStrings.moreActionLabel, isButton: true),
      );

      semantics.dispose();
    });
  });

  group('state rendering audit', () {
    test('no when( error branch is empty or throws', () {
      // An empty or throwing error branch is a state the user cannot read and
      // cannot act on: the branch must render a value.
      final branch = RegExp(r'error:\s*\([^)]*\)\s*=>\s*(.*)$');
      final offenders = <String>[];

      for (final file in _libSources()) {
        final lines = file.readAsLinesSync();
        for (var index = 0; index < lines.length; index++) {
          final match = branch.firstMatch(lines[index].trim());
          if (match == null) continue;
          final body = (match.group(1) ?? '').trim();
          final location = '${file.path}:${index + 1}';
          if (body.isEmpty) offenders.add('$location -> empty error branch');
          if (body.contains('throw')) {
            offenders.add('$location -> error branch throws');
          }
        }
      }

      expect(offenders, isEmpty);
    });

    test('no widget renders an empty Text', () {
      final offenders = [
        for (final file in _libSources())
          if (file.readAsStringSync().contains("Text('')") ||
              file.readAsStringSync().contains('Text("")'))
            file.path,
      ];

      expect(offenders, isEmpty);
    });
  });
}
