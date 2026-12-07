import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_detail_info.dart';

import '../../../helpers/ui_test_helpers.dart';

/// The real record, decoded exactly as the API sends it.
Breed _fixtureBreed(String name) {
  final rows =
      jsonDecode(File('test/fixtures/breeds.json').readAsStringSync())
          as List<dynamic>;
  final row = rows.firstWhere(
    (item) => (item as Map<String, dynamic>)['name'] == name,
  );
  return Breed.fromJson(row as Map<String, dynamic>);
}

/// The clean part of the Caracat row: the description up to the corrupted tail.
const String _caracatDescription =
    'Large hybrid between caracal and domestic cat. '
    'Extremely rare and controversial.';

void main() {
  testWidgets('the corrupted numeric tail of the description is not shown', (
    tester,
  ) async {
    final caracat = _fixtureBreed('Caracat');
    // The row is column-shifted: the description ends with the numbers of the
    // columns that follow it in the payload.
    expect(caracat.description, contains(',16-22,41-56'));

    await pumpSharedUi(tester, BreedDetailInfo(breed: caracat), center: false);

    expect(find.text(_caracatDescription), findsOneWidget);
    expect(find.textContaining('16-22'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a clean description is shown verbatim', (tester) async {
    final abyssinian = _fixtureBreed('Abyssinian');

    await pumpSharedUi(
      tester,
      BreedDetailInfo(breed: abyssinian),
      center: false,
    );

    expect(find.text(abyssinian.description), findsOneWidget);
  });
}
