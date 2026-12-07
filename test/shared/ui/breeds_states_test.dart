import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/shared/ui/molecules/empty_view.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

import '../../fakes/fake_breeds_repository.dart';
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

/// Whether [exception] is the invalid or missing key answer: the one failure
/// that no amount of retrying can fix.
bool _isAuthFailure(AppException exception) =>
    exception is ServerException && exception.statusCode == 403;

/// Always fails with [failure], and counts the requests it spent.
final class _FailingRepository extends BreedsRepositoryStub {
  _FailingRepository(this.failure);

  final AppException failure;
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    throw failure;
  }
}

/// Mounts the real landing over the failing repository, without a router: the
/// failure states offer no navigation.
Future<void> _pumpLanding(
  WidgetTester tester,
  IBreedsRepository repository,
) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        breedsRepositoryProvider.overrideWithValue(repository),
        networkImageFactoryProvider.overrideWithValue(
          FakeNetworkImageFactory().call,
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const LandingScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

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

    testWidgets('each failure renders its own message', (tester) async {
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
      }
    });

    testWidgets('every failure that can improve keeps the retry action', (
      tester,
    ) async {
      for (final (exception, _) in _failureMessages) {
        // A 403 is the missing or invalid key: retrying spends another request
        // of the ten per minute and cannot change the answer.
        if (_isAuthFailure(exception)) continue;

        await pumpSharedUi(
          tester,
          ErrorView(exception: exception, onRetry: () {}),
        );

        expect(
          find.text(AppStrings.retryActionLabel),
          findsOneWidget,
          reason: 'missing action for ${exception.runtimeType}',
        );
        // The action is a real control, not a decorative label.
        expect(find.byType(TextButton), findsOneWidget);
      }
    });

    testWidgets('a 403 draws no retry action on either platform', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        var retries = 0;
        await pumpSharedUi(
          tester,
          ErrorView(
            exception: const ServerException(403),
            onRetry: () => retries++,
          ),
          platform: platform,
        );

        expect(
          find.text(AppStrings.errorAuthMessage),
          findsOneWidget,
          reason: 'the configuration message is the whole state on $platform',
        );
        // Not rendered and not merely disabled: there is nothing to tap.
        expect(
          find.text(AppStrings.retryActionLabel),
          findsNothing,
          reason: 'a 403 does not improve by retrying on $platform',
        );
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

  group('landing failures', () {
    testWidgets('a 403 shows the configuration message and no retry control', (
      tester,
    ) async {
      final repository = _FailingRepository(const ServerException(403));
      await _pumpLanding(tester, repository);

      expect(find.text(AppStrings.errorAuthMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsNothing);
      // Nothing on the screen can spend a second request of the ten per minute.
      expect(repository.pageCalls, 1);
    });

    testWidgets('a network failure keeps the retry and spends one request per '
        'tap', (tester) async {
      final repository = _FailingRepository(const NetworkException());
      await _pumpLanding(tester, repository);

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(repository.pageCalls, 2);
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
